#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""A kernel collection as a bare IM4P (type krnl, uncompressed payload), the
form of Preboot's kernelcache that Ambrosia reads (it checks no signature).

    mkim4p.py KC OUT [DESCRIPTION]
"""
import sys


def der(tag, body):
    n = len(body)
    if n < 0x80:
        head = bytes([n])
    else:
        b = n.to_bytes((n.bit_length() + 7) // 8, "big")
        head = bytes([0x80 | len(b)]) + b
    return bytes([tag]) + head + body


def main():
    kc, out = sys.argv[1:3]
    desc = (sys.argv[3] if len(sys.argv) > 3 else "osxpve kernelcache").encode()
    payload = open(kc, "rb").read()
    if payload[:4] != b"\xcf\xfa\xed\xfe":
        sys.exit(f"{kc}: not a 64-bit Mach-O")
    im4p = der(0x30, der(0x16, b"IM4P") + der(0x16, b"krnl") + der(0x16, desc) + der(0x04, payload))
    open(out, "wb").write(im4p)
    print(f"{out}: IM4P krnl, {len(payload)} bytes payload")


if __name__ == "__main__":
    main()
