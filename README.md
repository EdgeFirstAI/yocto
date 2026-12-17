# EdgeFirst Yocto for Ezurio Tungsten

EdgeFirst on the Ezurio Tungsten700 SMARC (MediaTek Genio 700). The image is built from Ezurio's EZ BSP engineering release 5.0.107.1 (tag `SUMMIT-REL-5.0.107.1`, MediaTek 26.0, kernel 6.6.152, Yocto 5.0 scarthgap) with [meta-edgefirst](https://github.com/EdgeFirstAI/meta-edgefirst), [meta-edgefirst-mediatek](https://github.com/EdgeFirstAI/meta-edgefirst-mediatek) and [meta-edgefirst-ezurio](https://github.com/EdgeFirstAI/meta-edgefirst-ezurio), and it installs and updates the way Ezurio's own images do: a signed `.swu` for `fw_update`.

This is the `edgefirst-ezurio-5.0.107.1` branch of [EdgeFirstAI/yocto](https://github.com/EdgeFirstAI/yocto). The `main` branch lists every supported branch.

This branch is **EdgeFirst Yocto for Ezurio**, one of the EdgeFirst Yocto products. Releases are versioned `YYYY.MM.PATCH` (for example `2026.12.0`), and a published release is never changed; a fix is the next `PATCH`. All the branches share one set of NPU, GPU, camera and vision-pipeline enablement through [meta-edgefirst](https://github.com/EdgeFirstAI/meta-edgefirst), which is kept current by re-pinning every branch together.

EZ BSP 5.0.107.1 is an engineering release; Ezurio's production release for Tungsten is pending, and this branch will be followed by one for it.

## Supported Machines

| MACHINE | Board | NPU |
|---|---|---|
| `mt8390-tungsten-smarc` | Tungsten700 SMARC with MediaTek Genio 700 | MediaTek MDLA, through NeuroPilot and the TFLite Neuron delegate |

## What Is in the Image

- TensorFlow Lite 2.17 with the Neuron stable delegate and `benchmark_model`
- MediaTek's NeuroPilot runtime with the on-device compiler `ncc-tflite`, `neuronrt` and the `benchmark_dla` models
- The Mali-G57 GPU with OpenGL ES, EGL and OpenCL
- MediaTek's hardware video codecs and camera ISP driver
- `edgefirst-client` and `edgefirst-profiler`

There is no GStreamer, NNStreamer, ONNX or Python. The root filesystem is a read-only, dm-verity protected squashfs.

## Relationship to Ezurio's EZ BSP

EdgeFirst Yocto for Ezurio is built on Ezurio's board support package, [EZ BSP](https://www.ezurio.com/software/ez-bsp), the Linux stack Ezurio ships on its SOMs. This branch is based on EZ BSP 5.0.107.1, published in [Ezurio/EZ-BSP-Yocto-Release-Packages](https://github.com/Ezurio/EZ-BSP-Yocto-Release-Packages) as the tag `SUMMIT-REL-5.0.107.1`. Ezurio's tags, layers (`meta-summit-som`) and distributions (`summitsom-wayland`) keep the Summit names, so those appear where this page names them; EdgeFirst's own names use EZ BSP.

Au-Zone Technologies provides this release as open source in support of the [EdgeFirst Model Zoo](https://huggingface.co/spaces/EdgeFirst/Models). It is offered without support. Au-Zone offers commercial support through its Commercial Support and Professional Services.

| Area | EZ BSP | EdgeFirst Yocto for Ezurio |
|---|---|---|
| Base | MediaTek 26.0, Yocto 5.0 scarthgap, Ezurio kernel 6.6.152 | The same, built through Ezurio's `setup-environment-mtk` |
| Layout and updates | Read-only dm-verity root filesystem, A/B slots, a `/rw` overlay, SWUpdate with `fw_update` | The same |
| NPU userspace | The NPU firmware and kernel driver, without MediaTek's NeuroPilot userspace | Adds NeuroPilot and TensorFlow Lite with the Neuron delegate |
| Update trust | Ezurio's signing, with customer keys in the secure variants | Trusts only the EdgeFirst root. An EdgeFirst image does not accept an Ezurio `.swu`. |
| Contents | A general-purpose Linux | The EdgeFirst edge AI runtime, with no GStreamer, Python or ONNX, plus `bash` and `git` |
| Wi-Fi | Ezurio's connectivity stack | The same, except that the MT320 SDIO firmware, which Ezurio's connectivity release 14.56.0.3 does not publish, is left out |
| Ethernet MAC address | Read from the SoC e-fuse; a unit without one gets an address that systemd derives from the machine ID, which changes when the board is reinstalled | The e-fuse address where there is one; otherwise, for the SoC Ethernet port, a stable, locally administered address derived from the eMMC, which survives updates and reinstalls |
| Ethernet after a reboot | The PHY answers at a different MDIO address after a warm reset, so the port stays down until the board is power-cycled | The kernel finds the PHY at either address, so the port comes back after a reboot and after an update |
| NPU and video codecs | Device-tree overlays that are off until selected with `set-mode` | On by default. `set-mode` is installed for the other overlays, such as displays and cameras: `set-mode +hdmi` adds one. `set-mode default` or a full list replaces the selection and turns the NPU and codecs off. Updates keep the selection |
| Versioning | Ezurio's own releases | `YYYY.MM.PATCH`, with the Ezurio BSP version shown beside it in `/etc/os-release` |
| Delivery | From Ezurio | Published at `https://repo.edgefirst.ai/ezurio/` |

## Releases

Each release is published at `https://repo.edgefirst.ai/ezurio/mt8390-tungsten-smarc/<version>/`:

| File | Use |
|---|---|
| `edgefirst-yocto-ezurio-mt8390-tungsten-smarc-<version>.swu` | SWUpdate package for `fw_update`, holding the bootloader and the root filesystem |
| `SHA256SUMS` | Checksum of the file above |

`https://repo.edgefirst.ai/ezurio/mt8390-tungsten-smarc/latest.json` points at the newest release. It is the only file that changes after publication.

The `.swu` is signed through the EdgeFirst chain: EdgeFirst Root CA, then EdgeFirst EZURIO CA, then the signing certificate. An EdgeFirst release trusts the root (`https://repo.edgefirst.ai/ezurio/edgefirst-root.crt.pem`) and refuses a package that does not chain to it.

## Installing an Image

Tungsten has no SD card boot. A board is installed by booting Ezurio's rescue system over USB into RAM and running `fw_update` there, which erases the whole eMMC, partitions it for the A/B layout and writes the bootloader and both root filesystem slots.

1. On the host, install `fastboot` (Android SDK platform-tools) and MediaTek's `genio-bootrom` (`pip install genio-tools`). On Linux, Ezurio's `70-ezurio-usb.rules` gives a normal user access to the board's USB download mode.
2. Download Ezurio's rescue bundle for the board, `image-summitsom-rescue-initramfs-mt8390-tungsten-smarc-summit-5.0.107.1.tar.bz2`, from the [EZ BSP 5.0.107.1 release](https://github.com/Ezurio/EZ-BSP-Yocto-Release-Packages/releases/tag/SUMMIT-REL-5.0.107.1), and unpack it.
3. Power the board off and set the SW1 switch on the SoM to ON, which makes it start in USB download mode. Connect the host to the board's USB-C port (J25), run the bundle's `mtk-ram.sh`, and power the board on when it asks. The script loads the rescue system, which boots with a console on the serial header and a USB network link to the host.
4. Copy the `.swu` to the board and install it:

   ```bash
   scp <name>.swu root@<board>:/tmp/
   ssh root@<board> fw_update -v /tmp/<name>.swu
   ```

5. When it reports success, power the board off, set SW1 back to OFF and power it on. Check `/etc/os-release` to confirm the release you expect is running.

## Upgrading

A board that already runs an EdgeFirst release upgrades in place. `fw_update` writes the slot you are not running, makes it the boot slot and reboots:

```bash
# From a file copied to the device
scp <name>.swu root@<board>:/tmp/
ssh root@<board> fw_update -v /tmp/<name>.swu

# Or downloaded by the device
ssh root@<board> fw_update -v https://repo.edgefirst.ai/ezurio/mt8390-tungsten-smarc/<version>/<name>.swu
```

What an update keeps and what it resets:

- `/perm` is kept, and so are root's home directory `/root` and the SSH host key, which are stored there: `~/.ssh/authorized_keys` survives updates and SSH clients see the same host key. The first boot of a release that stores the host key in `/perm` creates a new one, so clients warn once.
- `/rw`, where the running system stores other changes to the root filesystem, is reset for the new slot, so edits to `/etc` are gone after an update.

The previous release stays in the other slot. An EdgeFirst release only accepts `.swu` packages signed by the EdgeFirst chain, so an unsigned development build is installed on a board running a release from the rescue system. A development image does not check signatures.

## Logging In

Ezurio's images ship with the `root` password `summit`:

```bash
ssh root@<board>
```

Change it with `passwd` on any board that is reachable from a network you do not control. A password changed this way lives in `/rw` and returns to the default when the board is updated.

## Building

Install [repo](https://gerrit.googlesource.com/git-repo) and the [Yocto host requirements](https://docs.yoctoproject.org/5.0/ref-manual/system-requirements.html), then:

```bash
repo init -u https://github.com/EdgeFirstAI/yocto.git \
    -b edgefirst-ezurio-5.0.107.1 -m edgefirst-ezurio-5.0.107.1.xml
repo sync
MACHINE=mt8390-tungsten-smarc . edgefirst-setup -b build-tungsten
bitbake image-edgefirst
```

`edgefirst-setup` runs Ezurio's own `setup-environment-mtk` and adds the EdgeFirst layers (`meta-edgefirst/foundation`, `meta-edgefirst-mediatek/mediatek`, `meta-edgefirst-ezurio/common` and `/mediatek`) to the `bblayers.conf` of a new build directory. It also adds `INHERIT += "rm_work"` to a new build directory's `local.conf`: each recipe's work directory is removed once the recipe has built, which keeps `tmp` small without affecting the shared sstate cache; add a recipe to `RM_WORK_EXCLUDE` to keep its work directory. Set `DL_DIR` and `SSTATE_DIR` each time you run it, including when re-entering a build directory, to use download and shared-state caches outside the build directory. Everything else in the generated `local.conf` and `bblayers.conf` is Ezurio's.

To build a release rather than the branch tip, use `-b refs/tags/ezurio-mt8390-<version>` with the same manifest file name. Tungsten releases are tagged `ezurio-mt8390-<version>`; the Nitrogen branch uses `ezurio-<version>`.

The output is in `tmp/deploy/images/mt8390-tungsten-smarc/`: `image-edgefirst-mt8390-tungsten-smarc-<version>.swu`, with the bootloader, kernel and root filesystem files it is made from.

### Release Builds

A build without a release version is a development build named by build time, with an unsigned `.swu`. A release is built with:

```bash
EDGEFIRST_VERSION=2026.12.0 EDGEFIRST_CERT_PATH=<EdgeFirst CA directory> \
    MACHINE=mt8390-tungsten-smarc . edgefirst-setup -b build-tungsten
bitbake image-edgefirst
```

`EDGEFIRST_VERSION` names the files and is recorded in `/etc/os-release` (`YYYY.MM.PATCH~rcN` is a release candidate, `-rcN` in file names). `EDGEFIRST_CERT_PATH` holds the CA material: the root certificate in `root/`, and in `ezurio/` the vendor CA certificate, the signing certificate and its private key. With it set the `.swu` is signed and the image trusts the EdgeFirst root. Both variables are read each time `edgefirst-setup` runs, so set them again when re-entering the build directory.

The Ezurio BSP a release is built on keeps its own version and is shown alongside:

```bash
$ grep -E '^(PRETTY_NAME|EDGEFIRST)' /etc/os-release
PRETTY_NAME="EdgeFirst Yocto 2026.12.0 for Ezurio EZ BSP 5.0.107.1"
EDGEFIRST_RELEASE="2026.12"
EDGEFIRST_VERSION="2026.12.0"
EDGEFIRST_BSP="ez-5.0.107.1"
```

[meta-edgefirst-ezurio](https://github.com/EdgeFirstAI/meta-edgefirst-ezurio) has `scripts/publish-release.sh` to upload a finished release to the repository.

## Other Notes

`edgefirst-profiler` is distributed under the EdgeFirst Profiler EULA, which the recipe records as its license. NeuroPilot and the TensorFlow Lite prebuilt are distributed under MediaTek's licences, which their recipes record.
