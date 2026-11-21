# OpenWrt for Nokia G-2425G-A (EcoNet / Airoha EN7528DU)

This repository provides an open-source, upstream OpenWrt distribution with full DSA Ethernet switching, Dual-Band Wi-Fi calibration, and Dual-Bank SPI NAND support for the **Nokia G-2425G-A** GPON optical network terminal.

---

## 1. Hardware Specifications

| Component | Specification |
| :--- | :--- |
| **SoC** | EcoNet / Airoha EN7528DU (Dual-core MIPS 1004Kc, `mipsel_24kc` / little-endian) |
| **RAM** | 256 MB DDR3 |
| **Flash** | 128 MB SPI NAND |
| **Flash Layout** | Dual Bank: Bank 0 (`tclinux` / stock), Bank 1 (`image1` / OpenWrt) |
| **LAN Switch** | MediaTek MT7530 internal switch via DSA (`lan1`–`lan4` bridged into `br-lan`) |
| **Wi-Fi 2.4 GHz** | MediaTek MT7603E (802.11b/g/n, 2x2 MIMO, calibration loaded from `extfs` / `mtd11`) |
| **Wi-Fi 5 GHz** | MediaTek MT7615E (802.11a/n/ac, 4x4 MIMO, VHT80, calibration loaded from `extfs` / `mtd11`) |
| **Optical WAN** | Integrated EcoNet GPON MAC, BOSA optical transceiver |

---

## 2. Default Configuration

On boot after installation, the firmware automatically initializes with standard, secure defaults:

* **LAN Network:**
  * IP: `192.168.1.1`
  * Netmask: `255.255.255.0`
  * Ports: `lan1`, `lan2`, `lan3`, `lan4` bridged to `br-lan`
  * DHCP Server: Active (`192.168.1.100` – `192.168.1.250`)
* **Wi-Fi:**
  * Regulatory Domain: Panama (`PA` - enables up to 36 dBm EIRP and full 5 GHz channel range)
  * **2.4 GHz:** `OpenWrt-2.4G` (Channel 1, 20 MHz)
  * **5 GHz:** `OpenWrt-5G` (Channel 36, 80 MHz)
  * Factory EEPROM calibrations are automatically extracted from `/dev/mtd11` (`extfs`) into `/lib/firmware/mediatek/`.
* **Serial Console:**
  * Baud rate: `115200 8N1` (`ttyS0`)
  * Notification: `OPENWRT BOOT COMPLETE !!`

---

## 3. Installation / Flashing Instructions

The Nokia G-2425G-A utilizes a dual-bank NAND layout:
- **Bank 0 (`tclinux`):** Kept intact with factory Stock OS for safety and recovery.
- **Bank 1 (`image1`):** Flashed with OpenWrt (`openwrt-nokia-g2425ga.trx`).

### Flashing from Stock OS:
1. Copy the compiled firmware image to `/tmp/tclinux.trx`:
   ```sh
   scp openwrt-nokia-g2425ga.trx admin@192.168.1.1:/tmp/tclinux.trx
   ```
2. Write to Bank 1 using the stock flashing utility:
   ```sh
   flash_mtd4 /tmp/tclinux.trx
   ```
3. Commit Bank 1 boot:
   ```sh
   en75_chboot openwrt
   reboot
   ```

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
* **[Uday Khare (@UdayKhare09)](https://github.com/UdayKhare09)** — For maintaining the initial EN7528 OpenWrt source tree ([`jcow414-openwrt`](https://github.com/UdayKhare09/jcow414-openwrt), commit [`dbf0125`](https://github.com/UdayKhare09/jcow414-openwrt/commit/dbf012512271d4e79fb096335226181c972b5701)).
* **Anand ([@Asjohn720](https://github.com/Asjohn720))** — For pioneering EN7528 SoC Device Tree architecture, kernel memory map definition, and dual-bank TCboot packaging.
* The **OpenWrt Project** and Linux MIPS kernel developers.
