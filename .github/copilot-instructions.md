# EdgeFirst Yocto — Ezurio Tungsten700 SMARC

This branch of `EdgeFirstAI/yocto` holds one repo manifest, `edgefirst-ezurio-5.0.107.1.xml`: Ezurio's `som_5.0.107.1.xml` (EZ BSP 5.0.107.1 engineering release: MediaTek 26.0, Yocto scarthgap 5.0.21) kept as published, plus the EdgeFirst layer repositories (`meta-edgefirst`, `meta-edgefirst-mediatek`, `meta-edgefirst-ezurio`), this repository's self-reference and an `edgefirst-setup` wrapper. It builds EdgeFirst for the Tungsten700 SMARC (MediaTek Genio 700, MT8390).

## Rules

- Update `README.md` and this file whenever setup, usage, or structure changes.
- `meta-edgefirst`, `meta-edgefirst-mediatek` and `meta-edgefirst-ezurio` are pinned to commits on their `main` branches (`upstream="main"`); they handle every Yocto series conditionally and have no per-BSP branches.
- Keep Ezurio's projects and revisions as published. Ezurio's manifest defaults to the `SUMMIT-REL-<version>` tag for its own repositories and pins third-party layers by commit.
- `edgefirst-setup` must keep calling `setup-environment-mtk` rather than copying its templates, so the Ezurio flow and its `-i`/`-v`/`-a` behaviour stay theirs. In a new build directory it adds `INHERIT += "rm_work"` to `local.conf` and the EdgeFirst layers: `meta-edgefirst/foundation`, `meta-edgefirst-mediatek/mediatek`, `meta-edgefirst-ezurio/common` and `/mediatek`. Ezurio's script sets `DL_DIR` from `BR2_DL_DIR`, so `edgefirst-setup` passes a `DL_DIR` from the environment through as `BR2_DL_DIR`.
- Ezurio-specific changes go in `meta-edgefirst-ezurio` (`common/` for every Ezurio board, `mediatek/` for the Tungsten SMARC boards), Genio content every vendor shares in `meta-edgefirst-mediatek`, and vendor-neutral recipes in `meta-edgefirst`.
- MediaTek's `meta-nn` is not used. `meta-edgefirst-mediatek` carries copies of its `neuropilot-bin` and `tensorflowlite-prebuilt` recipes; re-copy them from the matching `meta-nn` tag when the MediaTek base changes, and keep the changes the layer README lists: `neuropilot-bin` requires `meta-mediatek-bsp`'s `mtk-apusys-prebuilt.inc` for its revision, and `tensorflowlite-prebuilt` keeps Python and the `label_image` example in separate packages so the image has neither.

## Updating

When `meta-edgefirst`, `meta-edgefirst-mediatek` or `meta-edgefirst-ezurio` changes, re-pin its `revision` here. When Ezurio publishes a new release, add a new branch named for it with their manifest re-copied and the EdgeFirst additions kept at the end of the file. Releases from this branch are tagged `ezurio-mt8390-<version>`, because the Nitrogen branch tags `ezurio-<version>`.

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
| `torizon` | Toradex Verdin | Torizon OS (walnascar) | Verdin i.MX 8M Plus, Verdin i.MX 95 |
| `edgefirst-phytec-imx95-PD26.1.y` | PHYTEC phyBOARD-Libra | PHYTEC PD26.1.y on NXP 6.18.20 (wrynose) | phyFLEX-i.MX 95 |
| `edgefirst-phytec-imx8mp-PD26.1.y` | PHYTEC phyBOARD-Pollux/Libra | PHYTEC PD26.1.y on NXP 6.12.49 (walnascar) | phyCORE/phyFLEX-i.MX 8M Plus |
| `edgefirst-ezurio-6.16.0.27` | Ezurio Nitrogen SMARC | Ezurio SUMMIT-REL-6.16.0.27 on NXP 6.12.49 (walnascar) | i.MX 8M Plus, i.MX 95 |
| `edgefirst-ezurio-5.0.107.1` | Ezurio Tungsten700 SMARC (**this branch**) | Ezurio SUMMIT-REL-5.0.107.1 on MediaTek 26.0 (scarthgap) | MediaTek Genio 700 |

### Where things belong

- EdgeFirst software that is the same on every SoC (packages, HAL, services, packagegroups) lives in `meta-edgefirst` on `main`. Content for one SoC family that every vendor shares (NPU delegates and runtimes, the Neutron kernel patches, capability group contents) lives in that family's repository on `main`, such as `meta-edgefirst-imx` or `meta-edgefirst-mediatek`.
- Anything specific to one vendor's BSP (image, update and signing integration, vendor kernel patches, device-tree overlays, workarounds) lives in `meta-edgefirst-<vendor>` on `main`, in the layer for that SoC family.
- Which commits a BSP builds, the vendor's own project pins and the setup tooling live in the vendor's branch of `EdgeFirstAI/yocto`.
- The layers live only on `main`; there are no per-release layer branches.

### Backports

Vendors often omit NXP layers or ship them far out of date, so a backport must be self-contained: it never requires or depends on a recipe from an NXP layer, and it relies on version precedence rather than layer presence to win over NXP's copy. Backports go straight to `main` of the layer, with no pull request, and are then rolled out by re-pinning every branch. A patch shared by several kernels lives in the SoC family's repository, such as `meta-edgefirst-imx`; where a vendor kernel diverges the vendor layer carries its own copy with a recorded condition for dropping it. Coupled changes ship together: if a userspace bump needs a kernel change, every vendor branch that takes the bump needs the kernel change first.

### Rolling out a layer change

1. Land the change on `main` of the layer, and make sure a layer builds without any NXP layer the target BSP lacks (the Torizon for Maivin stack has no `meta-freescale-ml`).
2. Re-pin `meta-edgefirst`, the SoC family repositories (`meta-edgefirst-imx`, `meta-edgefirst-nxp`, `meta-edgefirst-mediatek`) and each changed vendor layer in the manifest of every branch except the frozen `edgefirst-imx-6.18.20-2.0.0` to the new full SHA, keeping `upstream="main"`.
3. Parse every machine of every branch in a synced workspace, build at least one machine per SoC family, and test on that vendor's hardware where runtime behaviour changed.
4. Commit each re-pin with a signed commit, and report per branch the old and new pin, what was parsed, built and booted, and what was not tested.

### Changelogs

A branch changelog records what a user of that BSP can see: package and runtime versions, supported boards and features, installation and update behaviour, and changes to the images. It does not record how Yocto is put together: pins, layer moves, recipe or packagegroup restructuring and build-system details belong in the commit messages and the layer changelogs. Ask before changing a changelog.
