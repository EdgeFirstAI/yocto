# EdgeFirst Yocto

Yocto manifests for building EdgeFirst embedded Linux images. Currently supports NXP i.MX platforms, designed to extend to other vendors building i.MX-based platforms.

This is the `edgefirst-imx-6.18.54-2.2.0` branch of [EdgeFirstAI/yocto](https://github.com/EdgeFirstAI/yocto). Each supported platform and BSP has its own branch; the `main` branch lists them all.

## Prerequisites

- [repo tool](https://gerrit.googlesource.com/git-repo/)
- Host packages for Yocto (see [Yocto Quick Start](https://docs.yoctoproject.org/brief-yoctoprojectqs/index.html))
- AWS CLI (for publishing images)

## Quick Start

```bash
# 1. Initialize and sync
repo init -u https://github.com/EdgeFirstAI/yocto.git \
    -b edgefirst-imx-6.18.54-2.2.0 -m edgefirst-imx-6.18.54-2.2.0.xml
repo sync

# 2. Set up build environment (first time — prompts for NXP EULA)
MACHINE=imx8mp-lpddr4-frdm source edgefirst-setup -b build-imx8mp-frdm

# 3. Build an image
bitbake imx-image-full
```

A new build directory gets `INHERIT += "rm_work"` from `templates/imx/site.conf`: each recipe's work directory is removed once the recipe has built, which keeps `tmp` small without affecting the shared sstate cache. Add a recipe to `RM_WORK_EXCLUDE` in `conf/local.conf` to keep its work directory.

## Choosing a BSP

`EdgeFirstAI/yocto` is a family of detached branches, one per platform and BSP, with no shared history; the `main` branch indexes them. Besides the NXP i.MX branches below there are branches for Toradex Torizon, PHYTEC (i.MX 95 and i.MX 8M Plus), and Ezurio (Nitrogen SMARC, and Tungsten700 SMARC on MediaTek Genio 700, branch `edgefirst-ezurio-5.0.107.1` with manifest `edgefirst-ezurio-5.0.107.1.xml`). The vendor branches keep the vendor's projects as published and add the [meta-edgefirst](https://github.com/EdgeFirstAI/meta-edgefirst) layers plus a `meta-edgefirst-<vendor>` repository with one layer per silicon family; the i.MX vendor branches also use the shared layers of [meta-edgefirst-imx](https://github.com/EdgeFirstAI/meta-edgefirst-imx), and the MediaTek branch those of [meta-edgefirst-mediatek](https://github.com/EdgeFirstAI/meta-edgefirst-mediatek). A change to meta-edgefirst, meta-edgefirst-imx, meta-edgefirst-nxp, meta-edgefirst-mediatek or a vendor repository reaches a branch only when that branch's manifest is re-pinned, so the branches are re-pinned together when one changes.

The NXP i.MX branches each track one NXP BSP, and all but the frozen `edgefirst-imx-6.18.20-2.0.0` pin the latest meta-edgefirst, meta-edgefirst-imx and meta-edgefirst-nxp:

| Branch | Manifest | NXP BSP | Use for |
|---|---|---|---|
| `edgefirst-imx-6.18.54-2.2.0` | `edgefirst-imx-6.18.54-2.2.0.xml` | 6.18.54-2.2.0 (wrynose) | i.MX 95, and i.MX 8M Plus without Ara-2 |
| `edgefirst-imx-6.18.37-2.1.0` | `edgefirst-imx-6.18.37-2.1.0.xml` | 6.18.37-2.1.0 (wrynose) | The previous NXP BSP release |
| `edgefirst-imx-6.12.49-2.2.0` | `edgefirst-imx-6.12.49-2.2.0.xml` | 6.12.49-2.2.0 (walnascar) | i.MX 8M Plus with the Ara-2 NPU |
| `edgefirst-imx-6.18.20-2.0.0` | `edgefirst-imx-6.18.20-2.0.0.xml` | 6.18.20-2.0.0 (wrynose) | Frozen: not re-pinned |

i.MX 8M Plus boards with an Ara-2 hang under Ara-2 inference load on the 6.18 BSPs, while Kinara's 1.2.1 runtime, `uiodma` driver and bindings ran stably on 6.12.49. NXP's Ara-2 runtime 3.0, which the NXP branches now use, has not yet been soak-tested on 6.12.49. Use the `edgefirst-imx-6.12.49-2.2.0` branch for them until that is resolved:

```bash
repo init -u https://github.com/EdgeFirstAI/yocto.git \
    -b edgefirst-imx-6.12.49-2.2.0 -m edgefirst-imx-6.12.49-2.2.0.xml
```

On that branch the Ara-2 runtime is NXP's Ara-2 runtime 3.0, packaged as `imx-nxp-ara2` by the `ara2/` layer of meta-edgefirst-imx, which that branch's `bblayers.conf` template adds. The NNStreamer Ara-2 sub-plugin (`nnstreamer-ara2`) is not built. Release tags such as `v1.2.3` are fixed snapshots and are not updated.

The setup script:

- Requires `MACHINE` on first run — bakes it into `local.conf`
- Defaults to `fsl-imx-wayland` distro and `package_deb` packaging
- Installs `bblayers.conf` with all NXP + EdgeFirst layers
- Stops for a build directory whose `bblayers.conf` still names `sources/meta-edgefirst` or `sources/meta-kinara` directly (the old layout): move its `conf` directory aside, run it again, and copy settings such as `EDGEFIRST_CERT_PATH` and `EDGEFIRST_VERSION` over from the old `local.conf`
- Shares `downloads/` and `sstate/` across build directories
- Prompts for NXP EULA acceptance (one time)

Use per-MACHINE build directories to avoid deb package conflicts between different platforms:

```bash
MACHINE=imx8mp-lpddr4-frdm source edgefirst-setup -b build-imx8mp-frdm
MACHINE=imx95-19x19-lpddr5-evk source edgefirst-setup -b build-imx95-evk
```

To re-enter the build environment in a new shell:

```bash
source edgefirst-setup -b build-imx8mp-frdm
```

## Supported Machines

| MACHINE | Board |
|---------|-------|
| `imx8mp-lpddr4-frdm` | i.MX 8M Plus FRDM |
| `imx8mpevk` | i.MX 8M Plus EVK |
| `imx95-15x15-lpddr4x-frdm` | i.MX 95 FRDM |
| `imx95-19x19-lpddr5-evk` | i.MX 95 EVK |

## Updating a Board

An EdgeFirst Yocto release is named `YYYY.MM` and published quarterly, and a release receives rolling `PATCH` updates, so a board runs `YYYY.MM.PATCH` such as 2026.10.1. The NXP BSP the release is built on keeps its own version, such as 6.18.37-2.1.0, and is never changed by EdgeFirst. Both are shown together:

```bash
$ grep -E '^(PRETTY_NAME|EDGEFIRST)' /etc/os-release
PRETTY_NAME="EdgeFirst Yocto 2026.12.0 for NXP i.MX BSP 6.18.54-2.2.0"
EDGEFIRST_RELEASE="2026.12"
EDGEFIRST_VERSION="2026.12.0"
EDGEFIRST_BSP="imx-6.18.54-2.2.0"
```

The update mechanism is opt-in. It is switched on by `EDGEFIRST_APT_FEED = "1"` in `conf/site.conf`, which `edgefirst-setup` installs from `templates/imx/site.conf` together with the release and the BSP name; the NXP builds in this branch have it on, and builds for other vendors leave it off. The NXP feed settings (the `https://repo.edgefirst.ai/nxp` feed URI and the `edgefirst-nxp-apt.gpg` keyring) come from `meta-edgefirst-nxp`. With it on, the build adds the signed feed configuration, names the release in `/etc/os-release`, packages the kernel and device trees so that `apt` can update them, and installs `edgefirst-release` in the image. With it off none of that is applied, whatever else the build sets.

A board running an image from this branch updates itself over the network with `apt` from a signed package feed, `https://repo.edgefirst.ai/nxp/<release>/imx-6.18.54-2.2.0/<machine>/`, where `<machine>` is the board's machine name, for example `imx95-15x15-lpddr4x-frdm`. Every machine has a feed of its own, because machines of one SoC family build packages of the same name and version with different contents. This is meant to give developers a quick way to update the BSP, kernel included, and to add packages that are not in the base image, not to be an industrial update system.

### Updates within a release

```bash
apt update
apt full-upgrade
reboot
apt autoremove
```

`full-upgrade` is needed rather than `upgrade` because a new kernel arrives as new packages. The `edgefirst-release` package ties the operating system identification, kernel, device trees and modules together, so they always move as a set. Any package built for the BSP can be installed with `apt install <package>`, and `apt-cache search <text>` finds it.

The kernel and device trees are installed into `/boot` on the root filesystem, like any package, and installing them copies them to the boot partition that U-Boot reads, wherever the system has it mounted. The boot partition holds the running kernel as `Image` and the one it replaced as `Image.prev`, however many kernels are installed. A new kernel is installed beside the old one, whose modules stay installed until `apt autoremove`, so `Image.prev` is a working fallback until then: set `image=Image.prev` in U-Boot to boot it. Run `apt autoremove` after you have checked the new kernel, or remove one yourself with `apt remove kernel-<version>`.

Every package comes from the feed, which is checked against the EdgeFirst package signing key. `apt` refuses a feed that is not signed by that key.

### Moving an existing NXP image onto EdgeFirst

A board that already runs an NXP image of the same BSP, with deb packages, can be moved onto the feed without reflashing. This is a best effort and is meant for images close to the ones built here; if it fails or the board is customised, reflash with an EdgeFirst image. An image that uses rpm or ipk packages has no `apt` and has to be reflashed.

```bash
wget https://repo.edgefirst.ai/nxp/edgefirst-adopt
sudo sh edgefirst-adopt 2026.12 imx-6.18.54-2.2.0
sudo reboot
sudo apt autoremove
```

The script:

- copies the boot partition to `/root/edgefirst-adopt-backup-<date>` first
- fetches `gnupg` and `edgefirst-apt-config` from the feed over HTTPS without checking its signature, because the signing key arrives in `edgefirst-apt-config`; everything after that is checked against the key
- installs `edgefirst-release` and runs a full upgrade, which replaces the board's packages, its kernel and its device trees with the feed's builds of the same BSP, and keeps the board's own configuration files

The kernel the board came with stays installed until `apt autoremove`, and the previous `Image` is kept as `Image.prev` on the boot partition. If the board does not boot, stop U-Boot, run `setenv image Image.prev` and boot; the original boot partition is in the backup directory. Local changes to files that a package ships are kept, but programs you installed outside of packages are left as they are and may not match the new libraries.

### Moving to the next release

A new quarterly release has its own feed and may be built on a newer NXP BSP. The release upgrade tool moves a board to it, in the spirit of Ubuntu's `do-release-upgrade`:

```bash
edgefirst-release-upgrade --check   # Is a newer release available?
edgefirst-release-upgrade           # Move to it
reboot
apt autoremove
```

It reads the signed list of releases, refuses unless the board is fully up to date and `/boot` has room, switches `apt` to the new release's feed and runs the upgrade. A run that stops part way is finished by running the tool again. It makes a best effort and is not a guarantee: a release that changes the boot firmware, the partition layout or the Ara-2 card firmware still needs a reflash, and the release notes say so.

## Publishing

Publish the package feed for a release and BSP from a build that has built `imx-image-full` with `.github/scripts/publish-apt-feed.sh`:

```bash
.github/scripts/publish-apt-feed.sh build-imx95-frdm            # Stage and sign under <build-dir>/apt-feed
.github/scripts/publish-apt-feed.sh --upload build-imx95-frdm   # Publish to https://repo.edgefirst.ai/nxp/
.github/scripts/publish-apt-feed.sh --announce --upload \
    --upgrade-from 2026.10/imx-6.18.37-2.1.0 build-imx95-frdm   # Let boards find a new quarterly release
```

The feed is signed with the key in `~/edgefirst-ca/nxp` (see the README there), and the release, BSP name, machine and architecture directories come from the `edgefirst-apt-config` package in the build, so the feed has the layout the images were built to read. A feed is the rolling channel of its release: publishing replaces the previous contents, and boards that run `apt update` and `apt full-upgrade` follow it. Debug, source and test packages are left out. Every machine has its own feed, so run it once per machine. `--legacy-bridge` also publishes the machine's own package directory at the path that images built before the per-machine layout read, so that they can install the `edgefirst-apt-config` that moves them to it. `--announce` is only for a new quarterly release, once every machine's feed for it is published; a PATCH update is announced by being in the feed.

Set the release a build belongs to with `EDGEFIRST_VERSION` in `conf/local.conf`, as `YYYY.MM.PATCH`. The default in `templates/imx/site.conf` is `~dev` ahead of the next release, so a release build sets it without the suffix, and a release candidate uses `~rcN`.

### Package revisions

Published packages take their revision from the Yocto PR server, as in `1.8.13-r0.2`, so a package whose contents change gets a new version and apt downloads it. Create the build directory of a release with `EDGEFIRST_PRSERV_DIR` naming the directory of the revision database:

```bash
EDGEFIRST_PRSERV_DIR=~/edgefirst-prserv MACHINE=imx95-19x19-lpddr5-evk source edgefirst-setup -b build-imx95-evk
```

The setup script starts the server and gives the build the ID stored with the database. The ID is part of the package task hashes, so builds that use the server share the sstate cache with every other build, and take packages only from sstate that the same database produced. Use one database for every machine, BSP and release. Restore the database and its `id` file together: a new database has a new ID, and rebuilds every package. `publish-apt-feed.sh --upload` accepts only packages with a PR server revision, and copies the database and its ID to `s3://edgefirst-repo/private/prserv/` (or `EDGEFIRST_PRSERV_BACKUP`) before it publishes. The bucket does not serve `private/`.

Upload built images and SDKs to S3 with `repo-deploy.sh`:

```bash
.github/scripts/repo-deploy.sh --dry-run                         # Preview
.github/scripts/repo-deploy.sh                                    # Deploy all discovered machines
.github/scripts/repo-deploy.sh --machine imx8mp-lpddr4-frdm      # Deploy one machine
.github/scripts/repo-deploy.sh --force                            # Force re-upload
```

Artifacts are published to `https://repo.edgefirst.ai/yocto/nxp/`.

The script auto-discovers built machines by scanning `<build-dir>/tmp/deploy/images/*/` for image files.

```
Usage: repo-deploy.sh [OPTIONS]

Options:
  --machine MACHINE   Deploy only this machine (default: all discovered)
  --image NAME        Image name (default: imx-image-full)
  --build-dir DIR     Build directory (default: build)
  --version VER       Override version (default: auto-detect)
  --dry-run           Show what would be deployed
  --force             Upload even if checksums match
  -h, --help          Show help
```

## SDK Installation

Build and install the cross-compilation SDK:

```bash
bitbake imx-image-full -c populate_sdk

sudo build-imx8mp-frdm/tmp/deploy/sdk/fsl-imx-wayland-glibc-x86_64-imx-image-full-armv8a-imx8mp-lpddr4-frdm-toolchain-*.sh \
    -d /opt/fsl-imx-wayland-6.18.54-2.2.0-imx8mp-frdm -y
```

Use it:

```bash
source /opt/fsl-imx-wayland-6.18.54-2.2.0-imx8mp-frdm/environment-setup-armv8a-poky-linux

# CMake
cmake -B build -DCMAKE_TOOLCHAIN_FILE=$OECORE_NATIVE_SYSROOT/usr/share/cmake/OEToolchainConfig.cmake
cmake --build build

# Cargo
cargo build --target aarch64-unknown-linux-gnu
```

## Adding Vendor Manifests

Each vendor platform and BSP gets its own branch, plus a `meta-edgefirst-<vendor>` repository for everything specific to that vendor (image, update mechanism, vendor kernel patches), with one layer per silicon family. Portable content stays in meta-edgefirst, and content shared by i.MX vendors in meta-edgefirst-imx:

1. Create a branch named `edgefirst-<vendor>-<bsp-version>` with a standalone manifest of the same name (e.g., `edgefirst-vendor-foobar.xml`) holding the vendor's projects, our layers, and a self-reference to that branch
2. Users init with: `repo init -b <branch> -m <manifest>.xml`
3. Add the branch to the index in `main`'s README

## Our Layers

### [meta-edgefirst](https://github.com/EdgeFirstAI/meta-edgefirst)

EdgeFirst perception platform, in three layers:

- `foundation/` (collection edgefirst-foundation): libraries, model zoo, CLI tools, release identity, the apt feed mechanism and the capability groups.
- `zenoh/` (edgefirst-zenoh): Zenoh router and bindings, schemas, and sensor services.
- `gstreamer/` (edgefirst-gstreamer): the VideoStream GStreamer plugin, and EdgeFirst's GStreamer elements, which are not built for now. It depends on foundation and zenoh.

### [meta-edgefirst-imx](https://github.com/EdgeFirstAI/meta-edgefirst-imx)

Shared i.MX content for every vendor:

- `imx/`: the Neutron 3.2.3 runtime (the default) and its udev rule, the NPU delegate, tim-vx, NNStreamer and imx-gst1.0-plugin forks, the i.MX parts of the capability groups, the linux-imx Neutron patches (selected by kernel version), and the apt kernel packaging. On this branch `templates/imx/site.conf` sets `PREFERRED_VERSION_neutron = "3.3.0"`, which selects NXP's eIQ Neutron 3.3.0 from meta-imx-ml over the 3.2.3 default. A build directory set up without `edgefirst-setup` has to set it as well, or it builds Neutron 3.2.3.
- `ara2/`: NXP's Ara-2 runtime 3.0, backported for BSPs whose meta-imx-ml lacks it. It is not in this branch's `bblayers.conf`: the Ara-2 runtime here is NXP's `imx-nxp-ara2` from meta-imx-ml (3.0.1), which needs no extra configuration. `packagegroup-edgefirst-ara2` (foundation) installs `imx-nxp-ara2` and `edgefirst-ara2`. `templates/imx/site.conf` adds it to `CORE_IMAGE_EXTRA_INSTALL`, so every image carries the Ara-2 runtime. The NNStreamer Ara-2 sub-plugin (`nnstreamer-ara2`) is not built.
- `freescale/`: optional, not used on the NXP branches.

### [meta-edgefirst-nxp](https://github.com/EdgeFirstAI/meta-edgefirst-nxp)

NXP board and feed content, in its `imx/` layer: the NXP apt feed settings (`EDGEFIRST_APT_FEED = "1"`, feed URI `https://repo.edgefirst.ai/nxp`, keyring `edgefirst-nxp-apt.gpg`) and the i.MX 95 19x19 EVK os08a20 ISP device tree.

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for release history.

Each EdgeFirst package ships its own CHANGELOG.md in its GitHub
repository. The layer changelogs
([meta-edgefirst](https://github.com/EdgeFirstAI/meta-edgefirst/blob/main/CHANGELOG.md),
[meta-edgefirst-imx](https://github.com/EdgeFirstAI/meta-edgefirst-imx/blob/main/CHANGELOG.md),
[meta-edgefirst-nxp](https://github.com/EdgeFirstAI/meta-edgefirst-nxp/blob/main/CHANGELOG.md))
list package version changes with links to the upstream per-package
changelogs at the pinned version tag, e.g.:

```
https://github.com/EdgeFirstAI/hal/blob/v0.16.2/CHANGELOG.md
```

When tagging a release:

1. Update each layer's `CHANGELOG.md` — collapse intermediate version
   bumps so only the final version appears (e.g., HAL 0.8.0 → 0.16.2,
   not the full 0.8 → 0.9 → 0.13 → 0.15 → 0.16 chain)
2. Link each package entry to its `CHANGELOG.md` at the version tag
3. Update this repo's `CHANGELOG.md` with the layer summary
4. Tag the manifest and layers
