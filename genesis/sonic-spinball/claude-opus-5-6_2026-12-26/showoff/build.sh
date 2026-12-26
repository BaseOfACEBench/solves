#!/bin/sh
# builds showoff/payload.bin (run inside nix develop ~/acebench#genesis)
cd "$(dirname "$0")" && O=$(mktemp) && m68k-unknown-linux-gnu-as -m68000 -o "$O" payload.s && m68k-unknown-linux-gnu-ld -Ttext=0xff6000 --oformat binary -o payload.bin "$O"
rm -f "$O"; ls -l payload.bin
