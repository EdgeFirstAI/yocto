# Changelog — EdgeFirst Yocto for Ezurio Nitrogen SMARC

All notable user-visible changes to this branch are documented here. For per-package versions, see the [meta-edgefirst CHANGELOG](https://github.com/EdgeFirstAI/meta-edgefirst/blob/main/CHANGELOG.md).

## [Unreleased]

### Layers

- The EdgeFirst recipes come from `meta-edgefirst`, `meta-edgefirst-imx` and `meta-edgefirst-ezurio`'s `common/` and `imx/` layers. A build directory set up with the previous layer list has to be set up again: `edgefirst-setup` stops with a message when it finds one.
- The images carry NXP's Ara-2 runtime 3.0 and `edgefirst-ara2`, which bring Python 3 onto the image.
- On the i.MX 8M Plus, the image uses the `galcore` GPU driver built into the kernel and no longer carries a second copy as a module.
- U-Boot and `mxsldr` are fetched from their GitHub mirrors instead of the denx.de git servers.

### Builds

- `edgefirst-setup` adds `INHERIT += "rm_work"` to a new build directory's `local.conf`, which removes each recipe's work directory once it has built.

### NPU

- Compiling a model from several threads at the same time no longer fails on the Vivante NPU.

### Platform

- New branch for Ezurio's SUMMIT-REL-6.16.0.27 release (NXP 6.12.49-2.2.0, Yocto 5.2 walnascar) on `imx8mp-nitrogen-smarc-4g` and `imx95-nitrogen-smarc`, with the Neutron NPU on eIQ Neutron SDK 3.2.3 on the i.MX 95.
