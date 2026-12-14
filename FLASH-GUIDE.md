# Flashing OpenWrt on the Nokia G-2425G-A

This guide flashes an OpenWrt TRX image to **Bank 1 (`image1`, `/dev/mtd4`)** while leaving the stock
firmware on **Bank 0 (`tclinux`)** untouched as the recovery system.

## Files needed

Keep both files in the same directory on your PC:

| File | Purpose |
| :--- | :--- |
| `tclinux.trx` | OpenWrt firmware image |
| `flash_mtd4` | Static MIPS32r2 flasher for `/dev/mtd4` (Bank 1) |
| `serve-firmware.py` / `.bat` | Optional helper that serves the files over HTTP and prints the ONT commands |

`flash_mtd4` always reads the image from `/tmp/tclinux.trx` and writes `/dev/mtd4`. Run it as root.

## Network layout used below

- ONT (stock firmware): `192.168.1.1`
- PC: the script detects it automatically (for example `192.168.1.43`)
- HTTP port: `8000`

Connect the PC to a LAN port of the ONT and make sure the PC firewall allows TCP 8000.
The bundled `serve-firmware.py` prints your PC's address and the exact ONT commands.

---

## 1. Pre-flight checks on the PC

From the directory containing the two files:

```sh
file flash_mtd4          # should report: ELF 32-bit LSB, MIPS, MIPS32 rel2, statically linked
head -c4 tclinux.trx     # should print: HDR2
sha256sum tclinux.trx flash_mtd4
```

Keep the two checksums — you will compare them on the ONT after the transfer.

If `head` does not print `HDR2`, the image is not a valid Nokia TRX. Do not flash it.

## 2. Serve the files over HTTP

The bundled `serve-firmware.py` checks that both files are present, prints their
checksums, listens on all interfaces (`0.0.0.0`), and prints the exact commands to run
on the ONT:

```sh
cd /path/to/the/files
python3 serve-firmware.py
```

Leave the terminal open until the ONT has downloaded both files and the flash has
completed. Press `Ctrl+C` only after that.

On Windows, double-click `serve-firmware.bat` (or run it from `cmd`). It finds
Python 3, starts the same server, and keeps the window open when the server stops.
Arguments are passed through, for example:

```bat
serve-firmware.bat --ip 192.168.1.43
```

Manual alternative (plain `http.server`; it binds all interfaces by default):

```sh
cd /path/to/the/files
python3 -m http.server 8000
```

If the printed address is not the one on the ONT's LAN (for example because of a VPN
or a second NIC), rerun with an explicit address:

```sh
python3 serve-firmware.py --ip 192.168.1.43
```

## 3. Download the files onto the ONT

Open a root shell on the stock firmware (serial console or the stock telnet/SSH access).
`serve-firmware.py` prints these commands with your PC's address filled in; `<PC_IP>` below
is that address. Then:

```sh
cd /tmp
df -h /tmp
wget -O flash_mtd4 http://<PC_IP>:8000/flash_mtd4
wget -O tclinux.trx http://<PC_IP>:8000/tclinux.trx
ls -l flash_mtd4 tclinux.trx
sha256sum flash_mtd4 tclinux.trx
chmod +x flash_mtd4
```

The checksums must match the ones from step 1. If they differ, delete both files and download again.
The image **must** be at exactly `/tmp/tclinux.trx`; the flasher uses that path.

> If `/tmp` is too small, use a USB stick instead of `/tmp` and copy the image to `/tmp/tclinux.trx`
> only after checking free space. Never flash a truncated file.

## 4. Flash Bank 1

```sh
cd /tmp
./flash_mtd4 /tmp/tclinux.trx
```

Expected output ends with:

```
[+] Partition unlocked successfully.
...
[+] Flashing completed successfully!
[+] ALL DONE!
```

Rules:

- Do **not** interrupt the process and do **not** power off while it is writing.
- `/dev/mtd4` is Bank 1 only. Do not flash any other MTD.
- The TRX header declares the payload length; trailing `0xFF` padding in the file is normal for this
  build and is not corruption.
- After the flasher finishes:

```sh
sync
```

## 5. Commit Bank 1 and reboot

The flasher prints the command to commit the new bank (`Now run: ...`). On the stock firmware this is
typically:

```sh
/usr/exe/Imagetool switch
reboot
```

Once OpenWrt is running, the equivalent is:

```sh
en75_chboot openwrt
reboot
```

Use the command printed by the flasher. Bank 0 remains the stock system.

On the first boot, connect the serial console at `115200 8N1` (`ttyS0`) if available. A successful
boot ends with `OPENWRT BOOT COMPLETE !!`. The default LAN address is `192.168.1.1`.

## 6. Recovery

- From OpenWrt, return to the stock firmware:

  ```sh
  en75_chboot factory
  reboot
  ```

- If OpenWrt does not boot, switch the active bank back to Bank 0 from the stock bootloader/console.
- Never flash Bank 0 (`tclinux`) during normal OpenWrt updates; that is the recovery system.

## Troubleshooting

| Symptom | Cause / fix |
| :--- | :--- |
| `wget: not found` | Stock firmware lacks wget; use `nc`, TFTP, or a USB stick. |
| ONT cannot connect to the printed address | PC has a VPN/second NIC; rerun with `--ip <PC-LAN-IP>`. |
| Windows Firewall prompt | Allow Python on the private network; otherwise the ONT cannot connect. |
| `Cannot open /tmp/tclinux.trx` | Image is not at the exact path, or download failed. |
| `Cannot open /dev/mtd4` | Not running as root. |
| `[-] Error: Firmware file is empty!` | Truncated download; check free space and checksums. |
| `MEMERASE failed` / `Flash write failed` | NAND bad block or interrupted write. Do not reboot blindly; retry, and use the serial console. |
| Checksum mismatch | Re-download; do not flash. |
| No network after reboot | Check the serial console; revert to Bank 0 and re-flash. |

## Notes

- Keep the stock Bank 0 intact; it is the only recovery path without external flashing hardware.
- Use the LAN ports, not Wi-Fi, for the transfer.
- Stop the Python HTTP server when done.
- The bundled `tclinux.trx` includes the Stage 2 TCboot bootram required for cold boot.
- A source build reads `target/linux/airoha/image/nokia-g2425ga-bootram.bin`; the image build fails
  instead of producing a TRX that cannot cold-boot.
