# EdgeFirst Yocto — Torizon (agent instructions)

This is the `torizon` branch of `EdgeFirstAI/yocto`.
It is an orphan branch that holds the repo manifests for building Torizon OS (Toradex's OSTree-based, container-first distro) on Toradex Verdin SoMs with the EdgeFirst layers from `meta-edgefirst`, `meta-edgefirst-imx` and `meta-edgefirst-toradex`.
The other branches of the repository (NXP, Phytec, Ezurio) are independent of this one and share no files, images or tooling with it.

## Rules

- Always update `README.md` and `.github/copilot-instructions.md` when making changes that affect the project setup, usage instructions, or structure. Documentation must **ALWAYS** be kept up-to-date.
- **We own everything.** "Bug exists in another repository" is **NEVER** an acceptable conclusion. Yocto gives us access to every repository in the build — meta-edgefirst, meta-edgefirst-imx, meta-edgefirst-toradex, the Torizon kernel, the NPU delegates — and we are totally responsible for addressing **ANY** and **ALL** performance limitations or bugs in any of them.
- Markdown files in this repo use no manual line wrapping — write each paragraph and list item as one continuous line and let the renderer soft-wrap it.
- Sign commits with `-s`.

## Repository Structure

```
EdgeFirstAI/yocto/ (torizon branch)
  .github/copilot-instructions.md   # This file
  edgefirst-torizon-walnascar.xml   # Standalone manifest (Torizon walnascar + EdgeFirst)
  scripts/
    setup-edgefirst                 # Sourced instead of setup-environment
    publish-repo.sh                 # Publishes an OSTree repo to S3
  README.md
  CHANGELOG.md
```

## How the Manifest Works

Users init with `repo init -u https://github.com/EdgeFirstAI/yocto.git -b torizon -m edgefirst-torizon-walnascar.xml`.
The manifest is standalone and defines every project directly:

1. **Torizon walnascar projects** — every project Toradex's `torizon-manifest` (walnascar branch) pins, at `path="layers/<name>"`. The layout is deliberate: `meta-toradex-torizon`'s `setup-environment` has a `bblayers.conf` template with `${OEROOT}/layers/...` hardcoded. Never move these off their walnascar revisions without re-validating the whole stack; walnascar is the only release train Toradex has released Torizon against, and NXP's newer trains (whinlatter, wrynose) are not compatible with the Toradex layers.
2. **`meta-edgefirst`** — pinned to a commit on its `main` branch. Its `LAYERSERIES_COMPAT` covers walnascar, and it selects walnascar-specific sources and patches itself. `setup-edgefirst` adds its `foundation` layer.
3. **`meta-edgefirst-imx`** — pinned to a commit on `main` of [EdgeFirstAI/meta-edgefirst-imx](https://github.com/EdgeFirstAI/meta-edgefirst-imx). `setup-edgefirst` adds its `imx`, `freescale` (the recipes `meta-imx-bsp` and `meta-imx-sdk` would provide) and `ara2` (NXP's Ara-2 runtime 3.0) layers.
4. **`meta-edgefirst-toradex`** — pinned to a commit on `main` of [EdgeFirstAI/meta-edgefirst-toradex](https://github.com/EdgeFirstAI/meta-edgefirst-toradex). `setup-edgefirst` adds its `imx` layer.
5. **`yocto`** — self-reference that checks out this branch at `layers/edgefirst-yocto/` and links `.github`, `README.md`, `setup-edgefirst` and `publish-repo.sh` into the top level.

To update the EdgeFirst layers, fetch the latest `main` of the three repositories, build and verify both machines, then bump their `revision` attributes in the manifest. Push layer commits before pinning them, since the manifest must only reference commits that exist on GitHub.

Ara-2 uses NXP's runtime 3.0 from `meta-edgefirst-imx/ara2`; the EdgeFirst NNStreamer fork is built without its Ara-2 sub-plugin, and `meta-edgefirst-toradex/imx/conf/layer.conf` removes `nnstreamer-ara2` from NXP's ML packagegroup.

## Working Tree (after `repo sync`)

```
.github → layers/edgefirst-yocto/.github
README.md → layers/edgefirst-yocto/README.md
setup-environment → layers/meta-toradex-torizon/scripts/setup-environment
setup-edgefirst → layers/edgefirst-yocto/scripts/setup-edgefirst
layers/
  edgefirst-yocto/          # This branch of EdgeFirstAI/yocto
  meta-edgefirst/           # Generic EdgeFirst layers
  meta-edgefirst-imx/       # Shared i.MX layers
  meta-edgefirst-toradex/   # Toradex vendor layers
  meta-toradex-torizon/     # Torizon distro layer
  openembedded-core/        # includes bitbake/
  ...                       # Other Toradex/OE walnascar layers
build-verdin-imx8mp/        # Per-MACHINE build directory
build-verdin-imx95/
```

## Build Configuration

- **Distro:** `torizon`
- **Image:** `torizon-edgefirst`, which requires Toradex's `torizon-docker` (set `EDGEFIRST_TORIZON_BASE = "minimal"` in `local.conf` for `torizon-minimal`). The stock images build unmodified.
- **Machines:** `verdin-imx8mp`, `verdin-imx95`
- **Setup script:** `setup-edgefirst`, which wraps Toradex's `setup-environment`.

```bash
repo init -u https://github.com/EdgeFirstAI/yocto.git -b torizon -m edgefirst-torizon-walnascar.xml
repo sync
MACHINE=verdin-imx8mp source setup-edgefirst build-verdin-imx8mp
bitbake torizon-edgefirst
```

Toradex's `bblayers.conf` template has an `EXTRALAYERS ?= ""` hook that cannot be set from outside, and its checksum logic regenerates the file whenever `MACHINE`, `DISTRO`, `EULA` or its own scripts change. `setup-edgefirst` therefore defaults `DISTRO=torizon` and `EULA=1`, runs `setup-environment`, and re-adds the EdgeFirst layers (`meta-edgefirst/foundation`, `meta-edgefirst-imx/imx`, `/freescale` and `/ara2`, `meta-edgefirst-toradex/imx`) with `bitbake-layers add-layer` on every run. It drops the `meta-edgefirst` and `meta-edgefirst-torizon` lines a build directory from before the layer split still names. Everything else the build needs lives in `meta-edgefirst-toradex/imx/conf/layer.conf`, so a build directory needs no hand-edited configuration.

Point `DL_DIR` and `SSTATE_DIR` at shared locations in `conf/site.conf` to avoid refetching and rebuilding across build directories.

Avoid committing to a layer repository while a build is running. A change in git state invalidates the parse cache and can trip the basehash error described below.

## Working with OSTree

Torizon OS is OSTree-based: the built image is committed into a local OSTree repository, not just packaged as a flashable disk image. This is central to how Torizon updates (atomic, image-based, remotely deployable) and it changes how you inspect and validate a build.

### Repo layout

- BitBake commits the build into `build-<machine>/deploy/images/<machine>/ostree_repo`.
- Refs are named `refs/heads/0/<machine>/<distro>/<image>/<branch>`, e.g. `refs/heads/0/verdin-imx8mp/torizon/edgefirst/testing`. `torizon-edgefirst` overrides the `<image>` segment to `edgefirst` and maps the Development purpose to `develop`, so the branches are `develop`, `testing` and `release`.
- The `ostree` binary to use is the one BitBake builds, not any host-installed one: `build-<machine>/tmp/sysroots-components/x86_64/ostree-native/usr/bin/ostree`.

### Inspecting a commit without flashing anything

You can validate a build's actual content directly from the OSTree repo, before ever touching hardware:

```bash
REPO=build-verdin-imx8mp/deploy/images/verdin-imx8mp/ostree_repo
OSTREE=build-verdin-imx8mp/tmp/sysroots-components/x86_64/ostree-native/usr/bin/ostree
COMMIT=$(cat "$REPO/refs/heads/0/verdin-imx8mp/torizon/edgefirst/testing")
"$OSTREE" --repo="$REPO" ls -R "$COMMIT" /usr/lib/modules
"$OSTREE" --repo="$REPO" cat "$COMMIT" /usr/lib/passwd
```

### MANDATORY: pre-publish checklist for every OSTree commit

Run all of these against the committed ref before running `publish-repo.sh` or flashing, for both machines. A green build does not prove any of them, and the failures below recur on Torizon builds.

```bash
R=build-<machine>/deploy/images/<machine>/ostree_repo
OSTREE=build-<machine>/tmp/sysroots-components/x86_64/ostree-native/usr/bin/ostree
C=$(cat "$R/refs/heads/0/<machine>/torizon/edgefirst/testing")
"$OSTREE" --repo="$R" ls -R "$C" /usr/lib/modules | grep initramfs.img      # tens of MB, not ~1 KB
"$OSTREE" --repo="$R" cat "$C" /usr/lib/passwd | cut -d: -f1 | tr '\n' ' '   # full account list, including messagebus
"$OSTREE" --repo="$R" ls "$C" /usr/bin | grep -E 'docker$|edgefirst'         # docker, edgefirst-client, edgefirst-profiler
```

- `/usr/lib/passwd` must list the system accounts (`messagebus`, `systemd-resolve`, `sshd`, `avahi` and the rest), not just `torizon`. A reduced file breaks D-Bus, NetworkManager and networking on the target.
- Also confirm the delegate for the machine is in the image manifest and that the kernel tree carries the Neutron dma-buf commits on `verdin-imx95`.
- **Never retry a failed build in place.** A `do_image_ostreecommit` basehash or taskhash error leaves the rootfs already reduced, and the retry runs `do_image` a second time, which silently drops every account but `torizon`. After any failure at or after `do_image`, run `bitbake <image> -c cleansstate` and then a single `bitbake <image>`, and repeat the checklist.
- Avoid committing to layer repositories while a build runs, and clear `build-<machine>/tmp/cache/bb_cache.dat*` when layer git state has changed since the last parse.
- A stale `pseudo-rootfs/` directory in the image work dir makes `do_rootfs` fail with `chown: invalid user: 'root:root'`. `cleansstate` on the image removes it.
- Use absolute paths in build scripts. `setup-environment` changes into the build directory, so relative log paths fail silently.

### MANDATORY: verify the initramfs before every push or flash

A green build is not sufficient proof the image is bootable. Confirm the initramfs baked into the commit is full size (tens of MB), not ~1KB:

```bash
"$OSTREE" --repo="$REPO" ls -R "$COMMIT" /usr/lib/modules | grep initramfs.img
```

If it reports ~1084 bytes, do not push or flash it — the target kernel will panic early and U-Boot will silently roll back (`bootcount > bootlimit`, `rollback=1`), leaving the device on its old image with no obvious error on your end.

**Root cause of the empty-initramfs failure mode:** `ostree-kernel-initramfs`'s `do_install` copies the deploy-dir initramfs image into the committed `/usr/lib/modules/<kver>/initramfs.img`, and its task hash does not depend on that file's content. If the initramfs image recipe (`initramfs-ostree-torizon-image`) is rebuilt and ends up with a different (or momentarily tiny) output, `ostree-kernel-initramfs` can keep its cached copy, so the commit carries a stub of about 1 KB even though `deploy/` holds the full 25 MB cpio. When the committed `initramfs.img` is tiny, run `bitbake torizon-edgefirst initramfs-ostree-torizon-image ostree-kernel-initramfs -c cleansstate`, then a single `bitbake torizon-docker`, and repeat the verification.

### MANDATORY: do not run do_image twice against the same rootfs

Torizon's `nss_altfiles_set_users_groups` (triggered by the `stateless-system` distro feature) snapshots the full account database from `/etc/passwd`/`group`/`shadow` into `/usr/lib/{passwd,group,shadow}` at `do_image` time, then reduces `/etc/*` to just the `torizon` user. **This is not idempotent.** If `do_image` runs a second time against a rootfs whose `/etc/passwd` has already been reduced, the second run re-snapshots the already-reduced (torizon-only) files, permanently losing every other account (`messagebus`, `systemd-resolve`, `avahi`, `sshd`, etc.) from the committed image. This has previously caused `dbus.service` to fail with `status=217/USER` on target (can't resolve the `messagebus` user), cascading to a broken `NetworkManager`/D-Bus stack and no networking. If you suspect this happened (e.g. after a basehash-recovery rebuild sequence that re-ran tasks unexpectedly), do a single clean `bitbake -c cleansstate torizon-minimal && bitbake torizon-minimal` pass and re-verify the account list directly from the OSTree commit (`ostree cat $COMMIT /usr/lib/passwd`) before trusting the build.

### Basehash "not deterministic" on do_image_ostreecommit

Changing git state (e.g. committing to a layer) under a stale parse cache can trip this — the build exits non-zero even though all individual tasks report success. Fix: `rm -f build-<machine>/tmp/cache/bb_cache.dat*`, then `bitbake <image> -c cleansstate` and a single `bitbake <image>`. Rebuilding in place after the failure runs `do_image` twice and drops the system accounts, as described above.

### Deploying to Torizon Cloud OTA

Pushing a built commit to OTA (via `torizoncore-builder`) does **not** target it to a device — that only makes the commit available; targeting/rollout to a specific device is a separate step in Torizon Cloud. On-device, the SOTA client is `aktualizr-torizon`, configured under `/var/sota/`, with its gateway URL at `/var/sota/import/gateway.url` (normally `https://dgw.torizon.io`).

## Scope: EdgeFirst Perception Foundation

Three tiers make up the EdgeFirst-on-i.MX stack:

- **NPU drivers and firmware** — kernel-level, unavoidably part of the OS.
- **EdgeFirst Perception Foundation** — `packagegroup-edgefirst` (HAL, VideoStream), `packagegroup-edgefirst-npu` (TensorFlow Lite and the VX or Neutron delegate) and `packagegroup-edgefirst-studio` (`edgefirst-client`, `edgefirst-profiler`), all from `meta-edgefirst` and composed by `packagegroup-edgefirst-torizon`. They are tightly coupled to the kernel driver, so they belong in the OS image. **This branch installs the driver and firmware plus this tier, and nothing above it.**
- **Everything above Foundation** — GStreamer and NNStreamer pipelines, Zenoh perception services and ROS 2 integration. These run as Docker containers under Torizon's normal deployment model, not in this image.

If you are asked to add a perception service, a GStreamer pipeline package or ROS 2 integration to the image, stop and check this section first. That almost certainly belongs in a container. Ask before adding anything beyond `packagegroup-edgefirst-torizon`.

## Our Layers

### [meta-edgefirst](https://github.com/EdgeFirstAI/meta-edgefirst)

Generic and shared by every EdgeFirst platform. Anything that is not specific to a SoC family or to Toradex belongs there.

### [meta-edgefirst-imx](https://github.com/EdgeFirstAI/meta-edgefirst-imx)

Shared by every vendor's i.MX BSP: the Neutron runtime and kernel patches, the NPU delegate and NNStreamer forks, the i.MX blocks of the capability groups, the `tim-vx` unpack fix, the Neutron udev rule, and in `freescale/` the Vivante 6.4.11.p4.2, `libcamera` 0.5.2 i.MX and NEO IPA recipes this build takes from `meta-imx-bsp` and `meta-imx-sdk` releases.

### [meta-edgefirst-toradex](https://github.com/EdgeFirstAI/meta-edgefirst-toradex)

Everything specific to Torizon on Verdin, in its `imx` layer:

- `packagegroup-edgefirst-torizon`, installed into `torizon-edgefirst`.
- `linux-toradex-imx_%.bbappend`, which takes the Neutron patches from `meta-edgefirst-imx` with `require recipes-kernel/linux/linux-edgefirst-neutron.inc` and interleaves them with Toradex's own Neutron driver patches on `verdin-imx95`.
- `device-tree-overlays-imx_%.bbappend`, which builds `verdin-imx95_efpi-npu-dma-512m_overlay.dtbo` (the `/reserved-memory/npu-dma` Neutron pool, 128 MiB to 512 MiB) and appends it to `TEZI_EXTERNAL_KERNEL_DEVICETREE_BOOT` for `verdin-imx95`. After a reboot `/proc/device-tree/reserved-memory/npu-dma/size` reads `00 00 00 00 20 00 00 00`. The i.MX 8M Plus has no dedicated NPU pool; its VX NPU allocates from the shared `linux,cma` region.
- `meta-edgefirst-imx` builds the VX and Neutron TensorFlow Lite delegates from the rolling `edgefirst` branches of their forks on every Yocto series, so this layer carries no delegate overrides. Bump the pin on `meta-edgefirst-imx` when those branches advance.
- Kernel revision pins that carry the Verdin device trees, the `aktualizr-torizon` build fix, the p4.2 GPU stack selection, and the settings that remove dependencies on layers this build does not carry.

A `meta-edgefirst-imx` kernel patch reaches `linux-toradex-imx` through `EDGEFIRST_NEUTRON_PATCHES`; other `linux-imx` patches need retargeting. The NPU delegate recipes keep their upstream names on Torizon, so `meta-edgefirst-imx`'s bbappends on them apply unchanged.

## Yocto Release Compatibility

`meta-edgefirst` declares `LAYERSERIES_COMPAT` for scarthgap, walnascar, whinlatter and wrynose, and `meta-edgefirst-imx` for scarthgap, walnascar and wrynose. Do not bump the manifest to a commit of either that drops walnascar, and do not move the Torizon projects off their pinned revisions without re-validating the whole stack.

## The EdgeFirst Yocto Family

This branch is one of a family of detached branches of `EdgeFirstAI/yocto`, one per platform and BSP, with no shared history. `main` is an index. The NXP branches are the reference integration; the full rollout procedure, the NXP BSP upgrade procedure and the table of owned patches live in `.github/copilot-instructions.md` on the `edgefirst-imx-6.18.54-2.2.0` branch, and apply to every branch.

The family exists so that every vendor platform gets the latest NPU, GPU, camera and vision-pipeline enablement the EdgeFirst stack needs, even when the vendor's BSP lags NXP, and so that every vendor platform gets the latest EdgeFirst stack integrated and tested on it. NXP publishes a BSP quarterly; we adopt it on the NXP FRDM/EVK branches first and then backport what each vendor BSP still needs.

Every release of every product is versioned `YYYY.MM.PATCH` (for example `2026.10.0`). A published release is never changed; a fix is the next `PATCH`. Product names follow "EdgeFirst Yocto for VENDOR"; Toradex is the exception because Torizon is the product users see ("Torizon with EdgeFirst", "Torizon for Maivin", "Torizon for ADIS").

| Branch | Platform | BSP | Use for |
|---|---|---|---|
| `edgefirst-imx-6.18.54-2.2.0` | NXP i.MX EVK/FRDM | NXP 6.18.54-2.2.0 (wrynose) | i.MX 95, and i.MX 8M Plus without Ara-2 |
| `edgefirst-imx-6.18.37-2.1.0` | NXP i.MX EVK/FRDM | NXP 6.18.37-2.1.0 (wrynose) | The previous NXP BSP release |
| `edgefirst-imx-6.12.49-2.2.0` | NXP i.MX EVK/FRDM | NXP 6.12.49-2.2.0 (walnascar) | i.MX 8M Plus with the Ara-2 NPU |
| `edgefirst-imx-6.18.20-2.0.0` | NXP i.MX EVK/FRDM | NXP 6.18.20-2.0.0 (wrynose) | Frozen: not re-pinned |
| `torizon` | Toradex Verdin (**this branch**) | Torizon OS (walnascar) | Verdin i.MX 8M Plus, Verdin i.MX 95 |
| `edgefirst-phytec-imx95-PD26.1.y` | PHYTEC phyBOARD-Libra | PHYTEC PD26.1.y on NXP 6.18.20 (wrynose) | phyFLEX-i.MX 95 |
| `edgefirst-phytec-imx8mp-PD26.1.y` | PHYTEC phyBOARD-Pollux/Libra | PHYTEC PD26.1.y on NXP 6.12.49 (walnascar) | phyCORE/phyFLEX-i.MX 8M Plus |
| `edgefirst-ezurio-6.16.0.27` | Ezurio Nitrogen SMARC | Ezurio SUMMIT-REL-6.16.0.27 on NXP 6.12.49 (walnascar) | i.MX 8M Plus, i.MX 95 |

### Where things belong

- EdgeFirst software that is the same on every SoC (packages, HAL, services, packagegroups) lives in `meta-edgefirst` on `main`. Content for one SoC family that every vendor shares (NPU delegates and runtimes, the Neutron kernel patches, capability group contents) lives in that family's repository on `main`, such as `meta-edgefirst-imx` or `meta-edgefirst-mediatek`.
- Anything specific to one vendor's BSP (image, update and signing integration, vendor kernel patches, device-tree overlays, workarounds) lives in `meta-edgefirst-<vendor>` on `main`, in the layer for that SoC family.
- Which commits a BSP builds, the vendor's own project pins and the setup tooling live in the vendor's branch of `EdgeFirstAI/yocto`.
- The layers live only on `main`; there are no per-release layer branches.

### Backports

Vendors often omit NXP layers or ship them far out of date, so a backport must be self-contained: it never requires or depends on a recipe from an NXP layer, and it relies on version precedence rather than layer presence to win over NXP's copy. Backports go straight to `main` of the layer, with no pull request, and are then rolled out by re-pinning every branch. A patch shared by several kernels lives in the SoC family's repository, such as `meta-edgefirst-imx`; where a vendor kernel diverges the vendor layer carries its own copy with a recorded condition for dropping it. Coupled changes ship together: if a userspace bump needs a kernel change, every vendor branch that takes the bump needs the kernel change first.

### Rolling out a layer change

1. Land the change on `main` of the layer, and make sure a layer builds without any NXP layer the target BSP lacks (the Torizon for Maivin stack has no `meta-freescale-ml`).
2. Re-pin `meta-edgefirst`, the SoC family repositories (`meta-edgefirst-imx`, `meta-edgefirst-nxp`) and each changed vendor layer in the manifest of every branch except the frozen `edgefirst-imx-6.18.20-2.0.0` to the new full SHA, keeping `upstream="main"`.
3. Parse every machine of every branch in a synced workspace, build at least one machine per SoC family, and test on that vendor's hardware where runtime behaviour changed.
4. Commit each re-pin with a signed commit, and report per branch the old and new pin, what was parsed, built and booted, and what was not tested.

### Changelogs

A branch changelog records what a user of that BSP can see: package and runtime versions, supported boards and features, installation and update behaviour, and changes to the images. It does not record how Yocto is put together: pins, layer moves, recipe or packagegroup restructuring and build-system details belong in the commit messages and the layer changelogs. Ask before changing a changelog.

## Changelog Management

`CHANGELOG.md` records what a user of this BSP can see: release versions, runtime and package versions, supported boards, installation and update behaviour, and image changes (see The EdgeFirst Yocto Family). It links to `meta-edgefirst/CHANGELOG.md` for per-package version tables, which in turn link to each package's own changelog.

## Signing the OSTree repository

Published commits and the repository summary are signed with the dedicated GPG key `EdgeFirst Torizon OSTree Signing 1` (RSA-4096, fingerprint `F84E000B6A60E73210BC588812662353529A4EFC`). The key and its GPG home live in `~/edgefirst-ca/torizon/private/gnupg`, and the public key is `~/edgefirst-ca/torizon/edgefirst-torizon-ostree.gpg`; neither is ever copied into a Yocto tree or committed.

Publish with `OSTREE_GPG_KEY` set to the fingerprint, `OSTREE_GPG_HOMEDIR` to that GPG home and `OSTREE_SIGN_BIN=/usr/bin/ostree`, because Yocto's `ostree-native` has no gpgme. Always pass `--ostree-only`: the TEZI step publishes to `s3://<bucket>/tezi/` and rewrites the shared `image_list.json`, which is outside the allowed `ostree/torizon` prefix.

After a publish, verify as a client would: add the public key with `ostree remote add --gpg-import=<key>` to a scratch repository and `ostree pull --depth=-1` each ref from `https://repo.edgefirst.ai/ostree/torizon`, then repeat with an unrelated key and expect "public key not found".
