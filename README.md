# EdgeFirst Yocto — PHYTEC i.MX 8M Plus (PD26.1)

EdgeFirst on PHYTEC i.MX 8M Plus boards, built from PHYTEC's `BSP-Yocto-NXP-i.MX8MP-PD26.1.y` release line (NXP 6.12.49-2.2.0, Yocto 5.2 walnascar) with [meta-edgefirst](https://github.com/EdgeFirstAI/meta-edgefirst) added.

This is the `edgefirst-phytec-imx8mp-PD26.1.y` branch of [EdgeFirstAI/yocto](https://github.com/EdgeFirstAI/yocto). PHYTEC i.MX 95 boards use `edgefirst-phytec-imx95-PD26.1.y`, and the `main` branch lists every supported branch.

This branch is **EdgeFirst Yocto for PHYTEC**, one of the EdgeFirst Yocto products. Releases are versioned `YYYY.MM.PATCH` (for example `2026.10.0`), and a published release is never changed; a fix is the next `PATCH`. All the branches share one set of NPU, GPU, camera and vision-pipeline enablement through [meta-edgefirst](https://github.com/EdgeFirstAI/meta-edgefirst), which is kept current by re-pinning every branch together, and the NXP boards are the reference platform where each new NXP BSP is adopted first.

## Supported Machines

| MACHINE | Board |
|---|---|
| `phyboard-pollux-imx8mp-3` | phyBOARD-Pollux with phyCORE-i.MX 8M Plus |
| `imx8mp-phyflex-libra-rdk-2` | phyBOARD-Libra with phyFLEX-i.MX 8M Plus FPSC |
| `imx8mp-phyflex-phyvip-1` | phyFLEX-i.MX 8M Plus on phyVIP (listed by PHYTEC; not yet built with EdgeFirst) |

## Release lines — one branch per SoC

PHYTEC publishes the PD26.1.y release against **two different Yocto releases**, and the SoC decides which one applies:

| SoC | Yocto | PHYTEC manifest | Branch |
|---|---|---|---|
| i.MX 8M Plus | walnascar (5.2.4) | `BSP-Yocto-NXP-i.MX8MP-PD26.1.y` | [`edgefirst-phytec-imx8mp-PD26.1.y`](https://github.com/EdgeFirstAI/yocto/tree/edgefirst-phytec-imx8mp-PD26.1.y) |
| i.MX 95 | wrynose (6.0) | `BSP-Yocto-NXP-i.MX95-PD26.1.y` | [`edgefirst-phytec-imx95-PD26.1.y`](https://github.com/EdgeFirstAI/yocto/tree/edgefirst-phytec-imx95-PD26.1.y) |

There is no single Yocto version that tracks PD26.1.y — use the branch for your SoC. Because the two lines differ in directory layout (walnascar has a combined `poky`, wrynose splits `oe-core` and `meta-yocto`), **build each line in its own workspace** rather than switching one tree between branches.

Both lines ship all of PHYTEC's i.MX 8M Plus and i.MX 95 machine configs, but **a machine config existing is not a support claim.** wrynose carries the i.MX 8M Plus machines while their kernel, U-Boot, and boot-image recipes are unported, so those builds fail late — `perf`, `u-boot-phytec-imx:do_deploy`, and `imx-boot-phytec`.

**The split is temporary, with a specific end condition:** it holds because PHYTEC has not ported the i.MX 8M Plus kernel, U-Boot, and boot-image recipes to its wrynose line and does not list those machines as supported there. When PHYTEC ships them, the i.MX 8M Plus branch can move to wrynose and the two branches may merge. Until a PHYTEC release note says otherwise, assume the split still applies.

## Quick Start

```bash
repo init -u https://github.com/EdgeFirstAI/yocto.git \
    -b edgefirst-phytec-imx8mp-PD26.1.y -m edgefirst-phytec-imx8mp-PD26.1.y.xml
repo sync
./tools/init                 # choose the machine; DISTRO ampliphy-vendor
source sources/poky/oe-init-build-env
bitbake phytec-headless-image
```

`tools/init` writes `build/conf/bblayers.conf` from the manifest, including the EdgeFirst layers (`meta-edgefirst/foundation`, `meta-edgefirst-imx/imx` and `/ara2`, `meta-edgefirst-phytec/imx`), so do not add layers to it by hand. Its scripts run `python`; on hosts without one, put a `python` → `python3` link on `PATH` first, or it fails without reporting it. Set `ACCEPT_FSL_EULA = "1"` in `build/conf/local.conf` before building, along with `INHERIT += "rm_work"`, which removes each recipe's work directory once it has built and keeps `tmp` small without affecting the shared sstate cache, and add EdgeFirst packages to the image there, for example:

```
ACCEPT_FSL_EULA = "1"
INHERIT += "rm_work"
IMAGE_INSTALL:append = " packagegroup-edgefirst"
```

In an existing build directory set up before the EdgeFirst layers were split, delete `build/conf/bblayers.conf` and run `./tools/init` again: it appends to that file rather than replacing the old layer entries, and it leaves `local.conf` as it is.

Walnascar's pseudo cannot handle host `tar` 1.35 (Ubuntu 24.04), which uses `openat2()`; meta-edgefirst moves pseudo to 1.9.8 on walnascar, so no extra host-fix layer is needed.

PD26.1.y is PHYTEC's rolling maintenance line for this release; the manifest follows it and pins meta-edgefirst to a `main` commit. Flashing, boot switches, and board details follow PHYTEC's documentation: <https://phytec.github.io/doc-bsp-yocto/>.
