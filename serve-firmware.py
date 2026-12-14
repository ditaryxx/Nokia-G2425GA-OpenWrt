#!/usr/bin/env python3
"""Serve the Nokia G-2425G-A flash files and print the exact ONT commands.

Runs an HTTP server on 0.0.0.0 so the ONT can download flash_mtd4 and
tclinux.trx, verifies that both files exist, prints checksums, and shows the
commands to run on the ONT's root shell. Keep the terminal open until the
downloads and flashing are finished.
"""

import argparse
import functools
import hashlib
import http.server
import os
import socket
import subprocess
import sys

REQUIRED_FILES = ("flash_mtd4", "tclinux.trx")
DEFAULT_PORT = 8000
ONT_ADDRESS = "192.168.1.1"


def sha256sum(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def run_quietly(command):
    try:
        result = subprocess.run(
            command,
            capture_output=True,
            text=True,
            timeout=5,
        )
    except (OSError, subprocess.SubprocessError):
        return ""
    return result.stdout.strip() if result.returncode == 0 else ""


def detect_lan_ip():
    """Return the local IPv4 address the PC uses to reach the ONT."""
    # Best: the source address of the route towards the ONT.
    output = run_quietly(["ip", "route", "get", ONT_ADDRESS])
    if output:
        words = output.split()
        if "src" in words:
            candidate = words[words.index("src") + 1]
            if is_usable_ipv4(candidate):
                return candidate

    # Fallback: UDP connect does not send packets but selects the interface.
    try:
        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        try:
            sock.connect((ONT_ADDRESS, 80))
            candidate = sock.getsockname()[0]
        finally:
            sock.close()
        if is_usable_ipv4(candidate):
            return candidate
    except OSError:
        pass

    # Last resort: first non-loopback IPv4 from hostname -I.
    for candidate in run_quietly(["hostname", "-I"]).split():
        if is_usable_ipv4(candidate):
            return candidate
    return None


def is_usable_ipv4(value):
    try:
        socket.inet_aton(value)
    except OSError:
        return False
    return not value.startswith("127.")


def list_local_ipv4():
    return [
        candidate
        for candidate in run_quietly(["hostname", "-I"]).split()
        if is_usable_ipv4(candidate)
    ]


def parse_args():
    parser = argparse.ArgumentParser(
        description="Serve the Nokia G-2425G-A flash files and print the ONT commands."
    )
    parser.add_argument(
        "--port",
        type=int,
        default=DEFAULT_PORT,
        help=f"HTTP port to listen on (default: {DEFAULT_PORT})",
    )
    parser.add_argument(
        "--ip",
        help="PC IPv4 address to put in the ONT commands (default: auto-detect)",
    )
    parser.add_argument(
        "--directory",
        default=os.path.dirname(os.path.abspath(__file__)),
        help="directory containing flash_mtd4 and tclinux.trx (default: script directory)",
    )
    return parser.parse_args()


def main():
    args = parse_args()

    if not 1 <= args.port <= 65535:
        print(f"ERROR: invalid port {args.port}", file=sys.stderr)
        return 1

    directory = os.path.abspath(args.directory)
    missing = [
        name for name in REQUIRED_FILES
        if not os.path.isfile(os.path.join(directory, name))
    ]
    if missing:
        print(f"ERROR: missing required file(s) in {directory}:", file=sys.stderr)
        for name in missing:
            print(f"  - {name}", file=sys.stderr)
        print(
            "\nPlace both files next to this script, or pass --directory.",
            file=sys.stderr,
        )
        return 1

    print("Nokia G-2425G-A firmware server")
    print("=" * 68)
    print(f"Directory : {directory}")
    for name in REQUIRED_FILES:
        path = os.path.join(directory, name)
        print(f"{name:12}: {os.path.getsize(path):,} bytes")
        print(f"{'':12}  sha256 {sha256sum(path)}")

    with open(os.path.join(directory, "tclinux.trx"), "rb") as handle:
        magic = handle.read(4)
    if magic != b"HDR2":
        print("\nWARNING: tclinux.trx does not start with HDR2.")
        print("It is probably not a valid Nokia TRX image. Do not flash it.")

    host_ip = args.ip or detect_lan_ip()
    if host_ip and not is_usable_ipv4(host_ip):
        print(f"\nWARNING: --ip {host_ip} is not a local IPv4 address.", file=sys.stderr)
        host_ip = None

    if not host_ip:
        candidates = list_local_ipv4()
        if candidates:
            host_ip = candidates[0]
            print(
                f"\nWARNING: could not detect the ONT-facing address; "
                f"using {host_ip}.",
                file=sys.stderr,
            )
        else:
            print(
                "\nERROR: could not detect the PC's IPv4 address. "
                "Use --ip <your-lan-ip>.",
                file=sys.stderr,
            )
            return 1

    print()
    print("ON THE ONT (root shell), run these exact commands:")
    print()
    print("  cd /tmp")
    print(f"  wget -O flash_mtd4 http://{host_ip}:{args.port}/flash_mtd4")
    print(f"  wget -O tclinux.trx http://{host_ip}:{args.port}/tclinux.trx")
    print("  sha256sum flash_mtd4 tclinux.trx")
    print("  chmod +x flash_mtd4")
    print("  ./flash_mtd4 /tmp/tclinux.trx")
    print("  sync")
    print()
    print("The checksums printed by sha256sum must match the values above.")
    print("If the ONT cannot reach this address, rerun with --ip <PC-LAN-IP>.")
    print()
    print("Listening on 0.0.0.0:%d (all interfaces)." % args.port)
    print("DO NOT close this window or stop the server until the ONT has")
    print("finished downloading both files and the flash has completed.")
    print("Press Ctrl+C only after that.")
    print("=" * 68, flush=True)

    handler = functools.partial(
        http.server.SimpleHTTPRequestHandler,
        directory=directory,
    )
    try:
        server = http.server.ThreadingHTTPServer(("0.0.0.0", args.port), handler)
    except OSError as error:
        print(
            f"\nERROR: cannot listen on 0.0.0.0:{args.port}: {error}",
            file=sys.stderr,
        )
        print("Another process may be using the port; try --port 8001.", file=sys.stderr)
        return 1

    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nServer stopped.")
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
