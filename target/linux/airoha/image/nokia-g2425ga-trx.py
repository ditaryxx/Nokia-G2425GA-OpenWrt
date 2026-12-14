#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""
Nokia G-2425G-A TRX Firmware Packaging Tool.
Constructs the vendor-accurate 280-byte (0x118) HDR2 TRX header,
embeds the Stage 2 TCboot bootram payload at offset 0x9c, and computes
the complemented CRC-32 checksum over the concatenated payload.
"""

import argparse
import struct
import sys
import zlib
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description="Nokia G-2425G-A TRX Packager")
    parser.add_argument("--kernel", required=True, type=Path, help="Path to kernel LZMA image")
    parser.add_argument("--bootram", type=Path, default=None, help="Path to Stage 2 TCboot LZMA image (defaults to the sidecar next to this script)")
    parser.add_argument("--rootfs", type=Path, default=None, help="Path to rootfs image (optional)")
    parser.add_argument("--version", default="3FE49362JJIJ50", help="Version string (max 31 chars)")
    parser.add_argument("--loadaddr", default=0x80002000, type=lambda x: int(x, 0), help="Kernel decompress load address")
    parser.add_argument("--output", required=True, type=Path, help="Output TRX file path")

    args = parser.parse_args()

    kernel_data = args.kernel.read_bytes()
    if args.bootram and args.bootram.is_file():
        bootram_data = args.bootram.read_bytes()
    else:
        default_bootram = Path(__file__).resolve().parent / "nokia-g2425ga-bootram.bin"
        if default_bootram.is_file():
            bootram_data = default_bootram.read_bytes()
        else:
            print("nokia-g2425ga-trx: error: Stage 2 TCboot bootram sidecar "
                  "nokia-g2425ga-bootram.bin not found; refusing to build an "
                  "image that cannot cold-boot", file=sys.stderr)
            return 1

    rootfs_data = args.rootfs.read_bytes() if args.rootfs and args.rootfs.is_file() else b""

    k_len = len(kernel_data)
    r_len = len(rootfs_data)
    b_len = len(bootram_data)
    tot_len = 280 + k_len + r_len + b_len
    content = kernel_data + rootfs_data + bootram_data
    crc = (~zlib.crc32(content)) & 0xFFFFFFFF

    hdr = bytearray(280)
    hdr[0:4] = b"HDR2"
    struct.pack_into("<I", hdr, 0x04, 280)
    struct.pack_into("<I", hdr, 0x08, tot_len)
    struct.pack_into("<I", hdr, 0x0C, crc)

    v_bytes = args.version.encode("ascii", errors="replace")[:31]
    hdr[0x10 : 0x10 + len(v_bytes)] = v_bytes

    struct.pack_into("<I", hdr, 0x50, k_len)
    struct.pack_into("<I", hdr, 0x54, r_len)
    struct.pack_into("<I", hdr, 0x58, 0)  # romfile_len = 0
    struct.pack_into("<I", hdr, 0x7C, args.loadaddr)
    struct.pack_into("<I", hdr, 0x9C, b_len)

    out_data = bytes(hdr) + content
    args.output.write_bytes(out_data)
    print(f"nokia-g2425ga-trx: wrote {len(out_data)} bytes (kernel={k_len}, rootfs={r_len}, bootram={b_len}, crc=0x{crc:08x}) to {args.output}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
