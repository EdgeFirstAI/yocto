#!/bin/bash
# Stage, index, sign and optionally publish the apt feed for one release and BSP.
#
#   publish-apt-feed.sh [--upload] [--legacy-bridge] BUILD_DIR
#   publish-apt-feed.sh --announce [--upload] [--upgrade-from RELEASE/BSP]... BUILD_DIR
#
# BUILD_DIR is a build directory that has built edgefirst-apt-config. The
# release, BSP, machine and architecture directories come from the sources list
# inside that package, so the feed has exactly the layout the images were built
# to read:
#
#   nxp/<YYYY.MM>/<bsp>/<machine>/<arch>/Packages{,.gz}  Release  InRelease  Release.gpg  *.deb
#
# Every machine has its own feed. Machines of one SoC family build packages of
# the same name and version for the same architecture directory (armv8-2a-mx95,
# for one) with different contents, so no directory is shared between machines.
#
# Without --upload the signed feed is only staged under BUILD_DIR/apt-feed. A
# feed is the rolling channel of a quarterly release: publishing replaces the
# previous contents, and a board that runs apt update and apt full-upgrade
# follows its PATCH updates. -dbg, -src and -ptest packages are left out; set
# EDGEFIRST_FEED_EXCLUDE to change that.
#
# --announce adds the release and BSP of BUILD_DIR to the signed list of releases
# that edgefirst-release-upgrade reads (nxp/meta-release), and publishes
# edgefirst-adopt, the script that moves an existing NXP image onto the feed,
# once every machine's
# feed for it is published. Each --upgrade-from names a release and BSP, as
# 2026.10/imx-6.18.37-2.1.0, that boards may be moved to this one from.
#
# --legacy-bridge also publishes the machine's own package directory at the path
# earlier images read it from, nxp/<YYYY.MM>/<bsp>/<machine arch>/. Those images
# list the feed without a machine directory; the bridge lets them install the
# edgefirst-apt-config that moves them to the layout above. The other
# architecture directories at the old path are not touched.
#
# --upload needs a build that takes its package revisions from the PR server
# (EDGEFIRST_PRSERV_DIR in its local.conf). The revision database is copied to
# EDGEFIRST_PRSERV_BACKUP (default s3://edgefirst-repo/private/prserv) before
# the feed is published.
#
# Signing uses the key in ~/edgefirst-ca/nxp; see the README there.
set -euo pipefail

UPLOAD=0
BRIDGE=0
ANNOUNCE=0
UPGRADE_FROM=()
while [ $# -gt 1 ]; do
    case "$1" in
        --upload) UPLOAD=1 ;;
        --announce) ANNOUNCE=1 ;;
        --legacy-bridge) BRIDGE=1 ;;
        --upgrade-from) shift; UPGRADE_FROM+=("${1:?--upgrade-from needs RELEASE/BSP}") ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done
BUILD_DIR="${1:?usage: publish-apt-feed.sh [--announce] [--upload] BUILD_DIR}"

CA_DIR="${EDGEFIRST_CA_DIR:-$HOME/edgefirst-ca}/nxp"
GNUPGHOME="${EDGEFIRST_APT_GNUPGHOME:-$CA_DIR/private/gnupg}"
FPR="$(cat "$CA_DIR/private/apt-fingerprint.txt")"
EXCLUDE="${EDGEFIRST_FEED_EXCLUDE:--dbg -src -ptest}"
BUCKET="s3://edgefirst-repo/nxp"
DISTRIBUTION_ID="ENV44D23AY6RF"

DEB_DIR="$BUILD_DIR/tmp/deploy/deb"
CONFIG_DEB="$(ls -t "$DEB_DIR"/*/edgefirst-apt-config_*.deb 2>/dev/null | head -n1 || true)"
[ -n "$CONFIG_DEB" ] || { echo "edgefirst-apt-config has not been built in $BUILD_DIR" >&2; exit 1; }

SOURCES="$(dpkg-deb --fsys-tarfile "$CONFIG_DEB" | tar -xO ./etc/apt/sources.list.d/edgefirst.list)"
# deb [signed-by=...] https://repo.edgefirst.ai/nxp/<release>/<bsp>/<machine>/<arch> ./
mapfile -t TARGETS < <(awk '{print $3}' <<<"$SOURCES" | sed -E 's#^.*/nxp/##;t;s#^[a-z]+://[^/]+/##')
[ "${#TARGETS[@]}" -gt 0 ] || { echo "no feed entries in $CONFIG_DEB" >&2; exit 1; }
if [ "$UPLOAD" -eq 1 ] && awk '{print $3}' <<<"$SOURCES" | grep -qv "/nxp/"; then
    echo "--upload publishes to $BUCKET; the feed URIs in $CONFIG_DEB must contain /nxp/" >&2
    exit 1
fi
RELEASE="${TARGETS[0]%%/*}"
BSP="${TARGETS[0]#*/}"; BSP="${BSP%%/*}"
MACHINE="${TARGETS[0]#*/*/}"; MACHINE="${MACHINE%%/*}"
FEED_ROOT="$RELEASE/$BSP/$MACHINE"
for target in "${TARGETS[@]}"; do
    arch="${target#"$FEED_ROOT"/}"
    case "$target" in "$FEED_ROOT"/*) ;; *) arch="" ;; esac
    case "$arch" in
        ""|*/*) echo "feed entry $target is not an architecture directory of $FEED_ROOT; rebuild edgefirst-apt-config" >&2; exit 1 ;;
    esac
done
RELEASE_DEB="$(ls -t "$DEB_DIR"/*/edgefirst-release_*.deb 2>/dev/null | head -n1 || true)"
[ -n "$RELEASE_DEB" ] || { echo "edgefirst-release has not been built in $BUILD_DIR" >&2; exit 1; }
VERSION="$(dpkg-deb -f "$RELEASE_DEB" Version | sed 's/-r[0-9][^-]*$//')"

STAGE="$BUILD_DIR/apt-feed"
mkdir -p "$STAGE"
export GNUPGHOME

gpg_sign() {
    gpg --batch --yes --pinentry-mode loopback --passphrase '' --local-user "$FPR" "$@"
}

if [ "$ANNOUNCE" -eq 1 ]; then
    META="$STAGE/meta-release"
    # The published list is the record; this release replaces its own stanza.
    curl -fsS "https://repo.edgefirst.ai/nxp/meta-release" -o "$META.live" 2>/dev/null || : > "$META.live"
    awk -v rel="$RELEASE" -v bsp="$BSP" '
        BEGIN { RS = ""; ORS = "\n\n" }
        { if ($0 !~ ("(^|\n)Release: " rel "\n") || $0 !~ ("\nBSP: " bsp "(\n|$)")) print }
    ' "$META.live" > "$META"
    {
        echo "Release: $RELEASE"
        echo "BSP: $BSP"
        echo "Supported: yes"
        echo "Upgrade-From: ${UPGRADE_FROM[*]:-}"
        echo
    } >> "$META"
    rm -f "$META.live"
    gpg_sign --armor --detach-sign --output "$META.asc" "$META"
    cp "$(dirname "$0")/edgefirst-adopt.sh" "$STAGE/edgefirst-adopt"
    echo "==> release list staged in $STAGE"
    cat "$META"
    [ "$UPLOAD" -eq 1 ] || { echo "(not uploaded; pass --upload to publish)"; exit 0; }
    aws s3 cp "$META" "$BUCKET/meta-release" --cache-control "public, max-age=60" --only-show-errors
    aws s3 cp "$META.asc" "$BUCKET/meta-release.asc" --cache-control "public, max-age=60" --only-show-errors
    aws s3 cp "$STAGE/edgefirst-adopt" "$BUCKET/edgefirst-adopt" --content-type text/plain --cache-control "public, max-age=300" --only-show-errors
    aws cloudfront create-invalidation --distribution-id "$DISTRIBUTION_ID" --paths "/nxp/meta-release*" "/nxp/edgefirst-adopt" >/dev/null
    echo "==> published to https://repo.edgefirst.ai/nxp/meta-release and edgefirst-adopt"
    exit 0
fi

rm -rf "$STAGE/$RELEASE"

echo "==> EdgeFirst Yocto $VERSION, $BSP, $MACHINE: ${#TARGETS[@]} architecture directories"
for target in "${TARGETS[@]}"; do
    arch="${target##*/}"
    out="$STAGE/$target"
    mkdir -p "$out"

    if [ -d "$DEB_DIR/$arch" ]; then
        # The deploy directory keeps every version a build has produced; the feed
        # takes the newest build of each package.
        declare -A seen=()
        for deb in $(ls -t "$DEB_DIR/$arch"/*.deb); do
            name="$(basename "$deb")"; name="${name%%_*}"
            [ -z "${seen[$name]:-}" ] || continue
            seen[$name]=1
            skip=0
            for suffix in $EXCLUDE; do
                case "$deb" in *"$suffix"_*.deb) skip=1 ;; esac
            done
            [ "$skip" -eq 1 ] || ln "$deb" "$out/" 2>/dev/null || cp "$deb" "$out/"
        done
        unset seen
    fi

    (
        cd "$out"
        apt-ftparchive packages . > Packages
        gzip -9nk Packages
        apt-ftparchive \
            -o APT::FTPArchive::Release::Origin="EdgeFirst" \
            -o APT::FTPArchive::Release::Label="EdgeFirst Yocto for NXP" \
            -o APT::FTPArchive::Release::Suite="$BSP" \
            -o APT::FTPArchive::Release::Codename="$RELEASE" \
            -o APT::FTPArchive::Release::Version="$VERSION" \
            -o APT::FTPArchive::Release::Architectures="arm64 all" \
            release . > Release
        gpg_sign --clearsign --output InRelease Release
        gpg_sign --armor --detach-sign --output Release.gpg Release
    )
    printf '    %-34s %5s packages  %s\n' "$arch" "$(grep -c '^Package:' "$out/Packages")" "$(du -sh "$out" | cut -f1)"
done

echo "==> staged and signed in $STAGE"
[ "$UPLOAD" -eq 1 ] || { echo "(not uploaded; pass --upload to publish)"; exit 0; }

PRSERV_DIR="$(sed -n 's/^EDGEFIRST_PRSERV_DIR = "\(.*\)"$/\1/p' "$BUILD_DIR/conf/local.conf")"
[ -n "$PRSERV_DIR" ] || { echo "$BUILD_DIR does not use the PR server; see EDGEFIRST_PRSERV_DIR" >&2; exit 1; }
grep -qx "EDGEFIRST_PRSERV_ID = \"$(cat "$PRSERV_DIR/id")\"" "$BUILD_DIR/conf/local.conf" \
    || { echo "$BUILD_DIR was not set up with the database in $PRSERV_DIR" >&2; exit 1; }
PRSERV_BACKUP="${EDGEFIRST_PRSERV_BACKUP:-s3://edgefirst-repo/private/prserv}"
UNREVISED="$(find "$STAGE/$RELEASE" -name '*.deb' | grep -Evc -- '-r[0-9]+\.[0-9]+_[^_]+\.deb$' || true)"
[ "$UNREVISED" -eq 0 ] || { echo "$UNREVISED packages have no PR server revision" >&2; exit 1; }

SNAPSHOT="$(mktemp)"
trap 'rm -f "$SNAPSHOT"' EXIT
python3 -I - "$PRSERV_DIR/prserv.sqlite3" "$SNAPSHOT" <<'PY'
import sqlite3, sys
source = sqlite3.connect("file:%s?mode=ro" % sys.argv[1], uri=True)
target = sqlite3.connect(sys.argv[2])
source.backup(target)
target.close()
PY
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
for name in "prserv-$STAMP" prserv; do
    aws s3 cp "$SNAPSHOT" "${PRSERV_BACKUP%/}/$name.sqlite3" --only-show-errors
    aws s3 cp "$PRSERV_DIR/id" "${PRSERV_BACKUP%/}/$name.id" --only-show-errors
done
echo "==> revision database backed up to $PRSERV_BACKUP"

for target in "${TARGETS[@]}"; do
    # Packages first, then the index that makes them visible.
    aws s3 sync "$STAGE/$target/" "$BUCKET/$target/" --delete --exclude 'Packages*' --exclude Release \
        --exclude InRelease --exclude Release.gpg --cache-control "public, max-age=300" --only-show-errors
    aws s3 sync "$STAGE/$target/" "$BUCKET/$target/" --exclude '*' --include 'Packages*' --include Release \
        --include InRelease --include Release.gpg --cache-control "public, max-age=60" --only-show-errors
done
PATHS=("/nxp/$FEED_ROOT/*")
if [ "$BRIDGE" -eq 1 ]; then
    LEGACY="${MACHINE//-/_}"
    [ -d "$STAGE/$FEED_ROOT/$LEGACY" ] || { echo "no $LEGACY directory in the feed to bridge" >&2; exit 1; }
    aws s3 sync "$STAGE/$FEED_ROOT/$LEGACY/" "$BUCKET/$RELEASE/$BSP/$LEGACY/" --delete --exclude 'Packages*' --exclude Release \
        --exclude InRelease --exclude Release.gpg --cache-control "public, max-age=300" --only-show-errors
    aws s3 sync "$STAGE/$FEED_ROOT/$LEGACY/" "$BUCKET/$RELEASE/$BSP/$LEGACY/" --exclude '*' --include 'Packages*' --include Release \
        --include InRelease --include Release.gpg --cache-control "public, max-age=60" --only-show-errors
    PATHS+=("/nxp/$RELEASE/$BSP/$LEGACY/*")
fi
aws cloudfront create-invalidation --distribution-id "$DISTRIBUTION_ID" --paths "${PATHS[@]}" >/dev/null
echo "==> published to https://repo.edgefirst.ai/nxp/$FEED_ROOT/"
