# EdgeFirst Yocto

Yocto manifests for building EdgeFirst embedded Linux images on NXP i.MX and MediaTek Genio platforms. Each supported platform and BSP lives on its own branch, with its own manifest, setup script, and documentation. This `main` branch only lists them.

## Supported Branches

| Branch | Platform | BSP | SoCs and notes |
|---|---|---|---|
| [`edgefirst-imx-6.18.54-2.2.0`](https://github.com/EdgeFirstAI/yocto/tree/edgefirst-imx-6.18.54-2.2.0) | NXP i.MX EVK and FRDM boards | NXP 6.18.54-2.2.0 (Yocto 6.0.4 wrynose) | i.MX 95; i.MX 8M Plus without the Ara-2 NPU |
| [`edgefirst-imx-6.18.37-2.1.0`](https://github.com/EdgeFirstAI/yocto/tree/edgefirst-imx-6.18.37-2.1.0) | NXP i.MX EVK and FRDM boards | NXP 6.18.37-2.1.0 (Yocto 6.0.2 wrynose) | The previous NXP BSP release |
| [`edgefirst-imx-6.12.49-2.2.0`](https://github.com/EdgeFirstAI/yocto/tree/edgefirst-imx-6.12.49-2.2.0) | NXP i.MX EVK and FRDM boards | NXP 6.12.49-2.2.0 (Yocto 5.2 walnascar) | i.MX 8M Plus with the Ara-2 NPU |
| [`edgefirst-imx-6.18.20-2.0.0`](https://github.com/EdgeFirstAI/yocto/tree/edgefirst-imx-6.18.20-2.0.0) | NXP i.MX EVK and FRDM boards | NXP 6.18.20-2.0.0 (wrynose) | Frozen: no longer re-pinned |
| [`torizon`](https://github.com/EdgeFirstAI/yocto/tree/torizon) | Toradex Verdin SoMs | Torizon OS (walnascar) | Verdin i.MX 8M Plus, Verdin i.MX 95 |
| [`edgefirst-phytec-imx95-PD26.1.y`](https://github.com/EdgeFirstAI/yocto/tree/edgefirst-phytec-imx95-PD26.1.y) | PHYTEC phyBOARD-Libra | PHYTEC PD26.1.y on NXP 6.18.20-2.0.0 (wrynose) | phyFLEX-i.MX 95 FPSC |
| [`edgefirst-phytec-imx8mp-PD26.1.y`](https://github.com/EdgeFirstAI/yocto/tree/edgefirst-phytec-imx8mp-PD26.1.y) | PHYTEC phyBOARD-Pollux, phyBOARD-Libra | PHYTEC PD26.1.y on NXP 6.12.49-2.2.0 (walnascar) | phyCORE-i.MX 8M Plus, phyFLEX-i.MX 8M Plus FPSC |
| [`edgefirst-ezurio-6.16.0.27`](https://github.com/EdgeFirstAI/yocto/tree/edgefirst-ezurio-6.16.0.27) | Ezurio Nitrogen SMARC | Ezurio SUMMIT-REL-6.16.0.27 on NXP 6.12.49-2.2.0 (Yocto 5.2 walnascar) | i.MX 8M Plus, i.MX 95 |
| [`edgefirst-ezurio-5.0.107.1`](https://github.com/EdgeFirstAI/yocto/tree/edgefirst-ezurio-5.0.107.1) | Ezurio Tungsten700 SMARC | Ezurio SUMMIT-REL-5.0.107.1 on MediaTek 26.0 (Yocto 5.0 scarthgap) | MediaTek Genio 700 (MT8390) |

i.MX 8M Plus boards with the Ara-2 NPU hang under Ara-2 inference load on the 6.18 BSPs, so they stay on the 6.12.49 branch for now. Every branch except the frozen `edgefirst-imx-6.18.20-2.0.0` pins [meta-edgefirst](https://github.com/EdgeFirstAI/meta-edgefirst), and the i.MX branches pin [meta-edgefirst-imx](https://github.com/EdgeFirstAI/meta-edgefirst-imx) from their `main` branches; the NXP branches also pin [meta-edgefirst-nxp](https://github.com/EdgeFirstAI/meta-edgefirst-nxp), and each vendor branch pins its `meta-edgefirst-<vendor>` repository; the MediaTek branch also pins [meta-edgefirst-mediatek](https://github.com/EdgeFirstAI/meta-edgefirst-mediatek). PHYTEC's i.MX 8M Plus boards stay on PHYTEC's walnascar release line, since its wrynose line does not yet support them.

## Products and Releases

Every branch is an EdgeFirst Yocto product, named "EdgeFirst Yocto for VENDOR" (NXP, PHYTEC, Ezurio); Toradex is the exception because Torizon is the product users see ("Torizon with EdgeFirst"). The EdgeFirst Maivin platform has its own Torizon-based BSP, and ADIS has a customer-specific version of it. Every release of every product is versioned `YYYY.MM.PATCH` (for example `2026.10.0`); a published release is never changed, and a fix is the next `PATCH`.

The NXP boards are the reference platform. NXP publishes a Yocto BSP quarterly, and each one is adopted first on the NXP branches. The vendor branches then receive the NPU, GPU, camera and vision-pipeline enablement their BSPs still lack, backported into `meta-edgefirst`, `meta-edgefirst-imx` and the vendor layers on `main`, so that vendors that omit NXP layers or ship them out of date get the same capabilities. Every platform is validated with the EdgeFirst Model Zoo on Hugging Face and the EFPI tests.

## Getting Started

Initialize with the branch and the manifest it names, then follow that branch's README:

```bash
repo init -u https://github.com/EdgeFirstAI/yocto.git \
    -b edgefirst-imx-6.18.54-2.2.0 -m edgefirst-imx-6.18.54-2.2.0.xml
repo sync
```

`repo init` without `-b` uses this branch, which has no manifest.

## Branches and Tags

- New platforms and BSPs get a branch named `edgefirst-<vendor>-<bsp-version>` holding a manifest of the same name, and are added to the table above.
- Branches are maintained: they are re-pinned together as meta-edgefirst, meta-edgefirst-imx, meta-edgefirst-nxp and the vendor layers change, until the BSP is retired. A frozen branch keeps its pins.
- Release tags (`v1.2.3`, ...) are fixed snapshots and are never updated.

## License

See the individual layers for licensing: [meta-edgefirst](https://github.com/EdgeFirstAI/meta-edgefirst), [meta-edgefirst-imx](https://github.com/EdgeFirstAI/meta-edgefirst-imx), [meta-edgefirst-nxp](https://github.com/EdgeFirstAI/meta-edgefirst-nxp).
