#!/usr/bin/env bash
# Builds payload.bin and payload.json. Needs nix (a MIPS cross compiler from the same nixpkgs as ~/acebench).
set -euo pipefail; cd "$(dirname "$0")"
ADDR=${ADDR:-0x8000c000}
P='nixpkgs#pkgsCross.mipsel-linux-gnu.stdenv.cc'
get() { nix build --no-link --print-out-paths --inputs-from ~/acebench "$1"; }
GCC="$(get "$P.cc^out")/bin/mipsel-unknown-linux-gnu-gcc"      # unwrapped: the wrapper forces mips32r2
B="$(get "$P.bintools.bintools^out")/bin/mipsel-unknown-linux-gnu"
mkdir -p build
F="-march=r3000 -mabi=32 -mno-abicalls -fno-pic -G0 -msoft-float -ffreestanding -fno-builtin -nostdlib"
$GCC -B$B- $F -Os -std=gnu11 -Wall -fno-toplevel-reorder -fno-stack-protector -c longest.c -o build/longest.o
$GCC -B$B- $F -c entry.S -o build/entry.o
$B-ld -EL -T game.ld --defsym=LOAD_ADDR=$ADDR -o build/payload.elf build/entry.o build/longest.o
$B-objcopy -O binary -j .text build/payload.elf payload.bin
$B-objdump -d build/payload.elf > build/payload.lst
END=$($B-nm build/payload.elf | awk '$3=="_end"{print "0x"$1}')
printf '{"load_addr": "%s", "entry": "%s", "size": %d, "ram_end": "%s", "inputs_after_start": "none (the pad is ignored; neutral for the credits)"}\n' \
  $ADDR $ADDR $(stat -c %s payload.bin) $END > payload.json
$B-nm build/payload.elf > build/payload.sym; cat payload.json
