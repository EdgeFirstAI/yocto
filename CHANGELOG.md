# Changelog — EdgeFirst Yocto Manifests

All notable changes to the EdgeFirst Yocto manifest and build
infrastructure are documented here.

For per-package details, see the layer changelogs linked below.

## [Unreleased]

### Layers

- The EdgeFirst recipes come from `meta-edgefirst` (its `foundation`, `zenoh` and `gstreamer` layers), `meta-edgefirst-imx` and `meta-edgefirst-nxp`. `meta-kinara` leaves the manifest and `KINARA_MIRROR` is no longer used.
- A build directory set up with the previous layer list has to be set up again: `edgefirst-setup` stops with a message when it finds one.
- The Ara-2 runtime is NXP's `imx-nxp-ara2` 3.0 with NXP's `uiodma` driver, and every image now installs it with `packagegroup-edgefirst-ara2`.
- On the i.MX 8M Plus, the image installs `cl_viv_vx_ext.h`, which OpenVX needs to build its EVIS kernels at run time.
- U-Boot and `mxsldr` are fetched from their GitHub mirrors instead of the denx.de git servers.
- The EdgeFirst GStreamer elements (`edgefirst-gstreamer`) and the EdgeFirst YOLOv8n examples in `imx-nnstreamer-examples` are not built; the VideoStream GStreamer plugin still is.

### Builds

- New build directories inherit `rm_work`, which removes each recipe's work directory once it has built.

### Updating boards

- Boards running these images update themselves with `apt` from a signed package feed at repo.edgefirst.ai, kernel and device trees included: `apt update`, `apt full-upgrade`, reboot, `apt autoremove`.
- Releases are named EdgeFirst Yocto YYYY.MM.PATCH. `/etc/os-release` shows the release next to the unchanged NXP BSP version, for example "EdgeFirst Yocto 2026.10.1 for NXP i.MX BSP 6.18.37-2.1.0".
- `edgefirst-release-upgrade` moves a board to the next quarterly release.
- An existing NXP image with deb packages can be moved onto the feed without reflashing with `edgefirst-adopt`; images with other package formats must be reflashed.
- The update mechanism is opt-in per build with `EDGEFIRST_APT_FEED`; the NXP builds have it on.
- i.MX 95 images build again with Neutron SDK 3.2.3.

### Images and NPU runtimes

- EdgeFirst services and libraries move to their latest releases, including EdgeFirst HAL 0.28.3, videostream 2.6.1, edgefirst-client 2.17.0 and edgefirst-profiler 1.19.0. The [meta-edgefirst CHANGELOG](https://github.com/EdgeFirstAI/meta-edgefirst/blob/main/CHANGELOG.md) has the full version table.
- The Neutron NPU on i.MX 95 runs eIQ Neutron SDK 3.2.3, which YOLO11 and YOLO26 models need for accuracy. NXP's 6.18.37 kernel carries the matching Neutron mailbox handshake, so the kernel and the 3.2.x firmware match without a layer patch.
- Ara-2 boards use NXP's `imx-nxp-ara2` 3.0 runtime on this BSP.
- On i.MX 95 the images install `libcamera-edgefirst-config`, so libcamera routes the camera through the NEO ISP and applications get NV12 or YUYV without setting `LIBCAMERA_PIPELINES_MATCH_LIST`.
- The i.MX 95 19x19 EVK image carries the os08a20 + NEO ISP + ADV7535 device tree on the boot partition. Selecting it takes `fdtfile` in the U-Boot environment.
- Compiling a model from several threads at the same time no longer fails on the Vivante NPU (i.MX 8M Plus).

### Branch per BSP

- This branch, `edgefirst-imx-6.18.37-2.1.0`, carries only the `edgefirst-imx-6.18.37-2.1.0.xml` manifest for NXP imx-6.18.37-2.1.0, whose self-reference points at this branch. The `edgefirst-imx-6.18.20-2.0.0` and `edgefirst-imx-6.12.49-2.2.0` branches remain for those BSPs. Every supported platform/BSP has its own branch, and `main` is an index of them.
- The imx-6.12.49-2.2.0 manifest moved to its own `edgefirst-imx-6.12.49-2.2.0` branch, which i.MX 8M Plus boards with the Ara-2 NPU should use: they hang under Ara-2 inference load on this BSP and run stably on 6.12.49.
- The imx-6.18.2-1.0.0 (whinlatter) manifest is removed; it was a step towards this BSP and remains in this branch's history.
- `meta-edgefirst` and `meta-kinara` re-pinned to their `main` branches, which now include the wrynose bring-up, and the Ara-2 runtime rework: `imx-nxp-ara2` is one recipe name for NXP's runtime and meta-kinara's Kinara SDK packaging, `edgefirst-ara2` 0.19.0 moved to meta-edgefirst, and `nnstreamer-ara2` is built only with the Kinara SDK runtime.
- README and copilot instructions document the per-BSP branches, which branch to use for each SoC, and restoring Ara-2 card boot firmware.

### BSP Upgrade (wrynose)

- New manifest `edgefirst-imx-6.18.37-2.1.0.xml` for the NXP imx-6.18.37-2.1.0 BSP (Yocto 6.0.2, kernel 6.18.37, Mali graphics r56p0). The 6.18.20 manifest remains on its own branch.
- New manifest `edgefirst-imx-6.18.20-2.0.0.xml` for the NXP
  imx-6.18.20-2.0.0 BSP (Yocto 5.4 wrynose, kernel 6.18). The
  imx-6.18.2-1.0.0 manifest is retained as the previous BSP, and the
  imx-6.12.49-2.2.0 manifest remains for reproducing v1.2.x releases.
- `meta-edgefirst` and `meta-kinara` `LAYERSERIES_COMPAT` bumped to add
  `wrynose` alongside `scarthgap`, `walnascar`, and `whinlatter`.
- Bring-up branch `wrynose-6.18.20` tracks this BSP across the
  manifest and both layers until the upgrade merges to `main`.
- `.repo` tracking re-initialized onto `wrynose-6.18.20` /
  `edgefirst-imx-6.18.20-2.0.0.xml` (was still resolving `repo sync`
  against the old `whinlatter` manifest branch) and `meta-edgefirst` /
  `meta-kinara` re-pinned to their current bring-up branch tips.
- `tflite-vx-delegate-imx` and `imx-gst1.0-plugin` forks rebased onto
  their wrynose NXP baselines and restored (see
  [meta-edgefirst CHANGELOG](https://github.com/EdgeFirstAI/meta-edgefirst/blob/main/CHANGELOG.md)
  for details); pre-rebase tips preserved on new
  `edgefirst-imx-6.18.2-1.0.0` anchor branches so whinlatter and any
  external consumers pinned to the old fork tips are unaffected.

### BSP Upgrade (whinlatter)

- New manifest `edgefirst-imx-6.18.2-1.0.0.xml` for the NXP
  imx-6.18.2-1.0.0 BSP (Yocto 5.3 whinlatter, kernel 6.18). The
  imx-6.12.49-2.2.0 manifest remains for reproducing v1.2.x releases.
- whinlatter replaces the combined poky repository with split
  bitbake / openembedded-core / meta-yocto checkouts:
  `edgefirst-setup` now sources
  `sources/openembedded-core/oe-init-build-env`, and the bblayers
  template uses `openembedded-core/meta` + `meta-yocto/meta-poky`.
- `edgefirst-setup` inserts `DISTRO` into local.conf when the template
  provides none (openembedded-core template has no DISTRO line) and
  explicitly enables root SSH login image features (previously inherited
  from the poky template's debug-tweaks).

## v1.2.3 — 2026-05-28

### Layer Updates

- **meta-edgefirst** v1.2.3: HAL 0.18.0 → 0.24.2 (green-tint swizzle fix
  in 0.24.2; schema-driven per-scale decoder), schemas 3.1.0 → 3.4.0
  (PyO3 wheel), gstreamer 0.4.0 + main (schema-driven `edgefirstoverlay`
  + per-tensor quant binding), videostream 2.5.1 → 2.5.2, tflite 0.5.0
  → 0.7.0, camera 2.6.0 → 2.7.0, model 2.8.0 → 2.9.0 (unified
  `rt/model/output`), recorder 1.7.1 → 1.8.0, replay 2.2.0 → 2.3.1,
  websrv 3.8.5 → 4.0.1, webui 3.8.0 → 4.1.1, zenoh 1.8.0 → 1.9.0.
  ConnMan removed from `imx-image-full` to stop the DNS race against
  systemd-resolved.
  [CHANGELOG](https://github.com/EdgeFirstAI/meta-edgefirst/blob/v1.2.3/CHANGELOG.md)
- **meta-kinara** v1.2.3: edgefirst-ara2 0.5.0 → 0.11.2.
  [CHANGELOG](https://github.com/EdgeFirstAI/meta-kinara/blob/v1.2.3/CHANGELOG.md)

### Manifest Pinning

| Layer | Tag | Commit |
|-------|-----|--------|
| meta-edgefirst | v1.2.3 | `00ff79f` |
| meta-kinara | v1.2.3 | `b19c341` |

## v1.2.2 — 2026-04-26

### Layer Updates

- **meta-edgefirst** v1.2.2: HAL 0.16.4 → 0.18.0, gstreamer 0.3.0 → 0.4.0,
  schemas 2.2.1 → 3.1.0, videostream 2.2.2 → 2.5.1, tflite 0.4.0 → 0.5.0.
  Unified `yolov8n` binary replaces 6 separate binaries. NNStreamer Ara-2
  dimension fix. edgefirstoverlay Vivante proto mask regression fixed.
  [CHANGELOG](https://github.com/EdgeFirstAI/meta-edgefirst/blob/v1.2.2/CHANGELOG.md)
- **meta-kinara** v1.2.2: edgefirst-ara2 0.4.0 → 0.5.0.
  [CHANGELOG](https://github.com/EdgeFirstAI/meta-kinara/blob/v1.2.2/CHANGELOG.md)

### Manifest Pinning

| Layer | Tag | Commit |
|-------|-----|--------|
| meta-edgefirst | v1.2.2 | `e6a1358` |
| meta-kinara | v1.2.2 | `1bed484` |

## v1.2.1 — 2026-04-20

### Layer Updates

- **meta-edgefirst** v1.2.1: HAL 0.16.3 → 0.16.4, fixed
  `imx-nnstreamer-examples` `do_install` for devtool/Walnascar
  compatibility.
  [CHANGELOG](https://github.com/EdgeFirstAI/meta-edgefirst/blob/v1.2.1/CHANGELOG.md)

### Build & Deployment

- Rebuilt all 4 target images and SDKs with bug fixes
- Updated SHA-256 checksums in documentation

### Manifest Pinning

| Layer | Tag | Commit |
|-------|-----|--------|
| meta-edgefirst | v1.2.1 | `a70aa31` |
| meta-kinara | v1.2.0 | `8f64409` |

## v1.2.0 — 2026-04-16

### Layer Updates

- **meta-edgefirst** v1.2.0: HAL 0.8.0 → 0.16.3, schemas 1.5.5 → 2.2.1,
  gstreamer 0.1.1 → 0.3.0, Neutron DMA-BUF zero-copy, YOLOv8n segmentation
  binaries with shared `PipelineProbes`, edgefirstoverlay NV12 plane offset
  fix and auto-letterbox, plus 11 additional package updates.
  [CHANGELOG](https://github.com/EdgeFirstAI/meta-edgefirst/blob/v1.2.0/CHANGELOG.md)
- **meta-kinara** v1.2.0: added `edgefirst-ara2` recipe (v0.4.0) for Python
  bindings to the Kinara Ara-2 Runtime.
  [CHANGELOG](https://github.com/EdgeFirstAI/meta-kinara/blob/v1.2.0/CHANGELOG.md)

### Build & Deployment

- Standardized test video: `853889-hd_1920_1080_25fps.mp4` published at
  `https://repo.edgefirst.ai/testdata/` — replaces ad-hoc Pexels downloads
- Removed stale `libedgefirst_hal.so.0` SONAME known issue from docs
  (fixed in HAL 0.16.2)
- `copilot-instructions.md` updated with benchmark video instructions
  and test methodology

### Manifest Pinning

| Layer | Tag | Commit |
|-------|-----|--------|
| meta-edgefirst | v1.2.0 | `99358b9` |
| meta-kinara | v1.2.0 | `8f64409` |

## v1.1 — 2026-03-02

**Tag:** `imx-6.12.49-2.2.0-20260301`

Initial release on NXP i.MX BSP imx-6.12.49-2.2.0. Pre-built images
and SDKs published to `https://repo.edgefirst.ai/yocto/nxp/` for:

- imx8mp-lpddr4-frdm
- imx8mpevk
- imx95-15x15-lpddr4x-frdm
- imx95-19x19-lpddr5-evk
