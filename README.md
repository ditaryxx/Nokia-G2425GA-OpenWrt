# OpenWrt for Nokia G-2425G-A (EcoNet / Airoha EN7528DU)

This repository provides an open-source, upstream OpenWrt distribution with full DSA Ethernet switching, Dual-Band Wi-Fi calibration, and Dual-Bank SPI NAND support for the **Nokia G-2425G-A** router.

---

## 1. Hardware Specifications

| Component | Specification |
| :--- | :--- |
| **SoC** | EcoNet / Airoha EN7528DU (Dual-core MIPS 1004Kc, `mipsel_24kc` / little-endian) |
| **RAM** | 256 MB DDR3 |
| **Flash** | 256 MB SPI NAND |
| **Flash Layout** | Dual Bank: Bank 0 (`tclinux` / stock), Bank 1 (`image1` / OpenWrt) |
| **LAN Switch** | MediaTek MT7530 internal switch via DSA (`lan1`–`lan4` bridged into `br-lan`) |
| **Wi-Fi 2.4 GHz** | MediaTek MT7603E (802.11b/g/n, 2x2 MIMO, calibration loaded from UBI `config`) |
| **Wi-Fi 5 GHz** | MediaTek MT7615E (802.11a/n/ac, 4x4 MIMO, VHT80, calibration loaded from UBI `config`) |

---

## 2. Default Configuration

On boot after installation, the firmware automatically initializes with standard defaults:

* **LAN Network:**
  * IP: `192.168.1.1`
  * Netmask: `255.255.255.0`
  * Ports: `lan1`, `lan2`, `lan3`, `lan4` bridged to `br-lan`
  * DHCP Server: Active (`192.168.1.100` – `192.168.1.250`)
* **Wi-Fi:**
  * Regulatory Domain: Panama (`PA` - enables up to 36 dBm EIRP and full 5 GHz channel range)
  * **2.4 GHz:** `OpenWrt-2.4G` (automatic channel, 20 MHz, 35 dBm)
  * **5 GHz:** `OpenWrt-5G` (automatic channel, 80 MHz, 27 dBm / 501 mW)
  * Factory EEPROM calibrations are automatically extracted from the UBI `config` partition (`/dev/mtd9`, volume `configs`) into `/lib/firmware/mediatek/`.
* **Serial Console:**
  * Baud rate: `115200 8N1` (`ttyS0`)
  * Notification: `OPENWRT BOOT COMPLETE !!`

---

## 3. Installation / Flashing Instructions

The Nokia G-2425G-A utilizes a dual-bank NAND layout:
- **Bank 0 (`tclinux`):** Kept intact with factory Stock OS for safety and recovery.
- **Bank 1 (`image1`, `/dev/mtd4`):** Flashed with OpenWrt.

This repository ships a prebuilt `tclinux.trx` image and the standalone `flash_mtd4`
flasher in the root, so a first install does not require building. The bundled image
includes the Stage 2 TCboot bootram, so it survives a full power cycle (cold boot).
For the full walkthrough and troubleshooting, see [`FLASH-GUIDE.md`](FLASH-GUIDE.md).

### Flashing from Stock OS:

1. Connect the PC to a LAN port of the ONT, then start the bundled server from the
   repository root. It checks that both files are present, prints their checksums and
   the exact ONT commands, and listens on `0.0.0.0:8000`:

   ```sh
   python3 serve-firmware.py
   ```

   On Windows, run or double-click `serve-firmware.bat`. If auto-detection picks the
   wrong interface (for example with a VPN), pass the LAN address explicitly:

   ```sh
   python3 serve-firmware.py --ip 192.168.1.43
   ```

2. On the ONT's root shell, run the commands printed by the script. Replace `<PC_IP>`
   with the address it printed:

   ```sh
   cd /tmp
   wget -O flash_mtd4 http://<PC_IP>:8000/flash_mtd4
   wget -O tclinux.trx http://<PC_IP>:8000/tclinux.trx
   sha256sum flash_mtd4 tclinux.trx
   chmod +x flash_mtd4
   ./flash_mtd4 /tmp/tclinux.trx
   sync
   ```

   The checksums must match the ones printed on the PC. The flasher reads exactly
   `/tmp/tclinux.trx` and writes only Bank 1 (`/dev/mtd4`). Do not close the PC server
   or power off the ONT until the downloads and flash have completed.

3. When the flasher prints `ALL DONE!`, commit Bank 1 using the command it prints. On
   the stock firmware this is typically:

   ```sh
   /usr/exe/Imagetool switch
   reboot
   ```

   From OpenWrt the equivalent is:

   ```sh
   en75_chboot openwrt
   reboot
   ```

After reboot the default LAN address is `192.168.1.1`. Bank 0 remains the stock system;
from OpenWrt, `en75_chboot factory` switches back to it.

### Updating OpenWrt (sysupgrade)

The bundled `tclinux.trx` is only for the **first install from stock**. Once OpenWrt is
running, update by flashing the latest **`sysupgrade.bin`** from the GitHub Releases
page — do not flash the TRX again from stock for an update.

- Latest release: <https://github.com/ditaryxx/Nokia-G2425GA-OpenWrt/releases/latest>
- Download the asset ending in `-squashfs-sysupgrade.bin`.

Flash it from LuCI (**System → Backup / Flash Firmware → Flash image…**) or from the
OpenWrt shell:

```sh
cd /tmp
# Pick the latest asset from the release page, or fetch it with the GitHub API:
url=$(wget -qO- https://api.github.com/repos/ditaryxx/Nokia-G2425GA-OpenWrt/releases/latest \
  | grep -o 'https://[^"]*-squashfs-sysupgrade.bin')
wget -O sysupgrade.bin "$url"
sha256sum sysupgrade.bin
sysupgrade sysupgrade.bin
```

`sysupgrade` keeps your configuration by default; add `-n` for a clean install without
keeping settings. The update writes only Bank 1 and leaves the stock Bank 0 recovery
system untouched.

To update with a locally built image, use
`bin/targets/airoha/en7528/openwrt-airoha-en7528-nokia_g2425ga-squashfs-sysupgrade.bin`
with the same `sysupgrade` command. To make a fresh install from stock with a locally
built image, use the matching `...-squashfs-tclinux.trx` instead.

---

## 4. Building from Source

### Prerequisites (Ubuntu / Debian):
```sh
sudo apt-get update
sudo apt-get install -y build-essential clang flex bison g++ gawk gcc-multilib g++-multilib \
  gettext git libncurses-dev libssl-dev python3-distutils rsync unzip zlib1g-dev file libelf-dev
```

### Build Steps:
```sh
# 1. Update and install feeds
./scripts/feeds update -a
./scripts/feeds install -a

# 2. Load Nokia G-2425G-A default configuration
cp nokia_g2425ga.defconfig .config
make defconfig

# 3. Download package sources
make download -j8

# 4. Compile firmware image
make -j$(nproc)
```
The flashable image will be generated at:
`bin/targets/airoha/en7528/openwrt-airoha-en7528-nokia_g2425ga-squashfs-tclinux.trx`

---

## 5. Dual-Bank Switching (`en75_chboot`)

OpenWrt includes `/sbin/en75_chboot` to manage the active boot bank on SPI NAND:
- Boot OpenWrt (Bank 1):
  ```sh
  en75_chboot openwrt
  ```
- Revert to Stock OS (Bank 0):
  ```sh
  en75_chboot factory
  ```

---

## 6. Acknowledgments & Upstream Credits

This OpenWrt distribution for the Nokia G-2425G-A builds upon foundational EcoNet / Airoha EN7528DU SoC bring-up work from the open-source community:
* **Anand ([@Asjohn720](https://github.com/Asjohn720))** — For pioneering EN7528 SoC Device Tree architecture, kernel memory map definition, and dual-bank TCboot packaging.
* The **OpenWrt Project** and Linux MIPS kernel developers.
