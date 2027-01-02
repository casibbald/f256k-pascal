#!/bin/sh
# k2.sh PICTURE OUT.png KEYS...     the whole K2 with its real kernel in an emulator (wildbitsk2-emu), from switching on until the given picture;
# KEYS as for machines/f256k2/tests/keys.py.  K2EMU, K2FLASH and K2FONT say where the emulator, an image of the K2's flash and a font are.  K2CORE=--core2x: with that core, and 2 MB.
set -eu
at=$1; out=$2; shift 2
python3 "$(dirname "$0")/keys.py" build/k2.keys "$@"
exec ${K2EMU:?where is the emulator?} "${K2CORE:---core1x}" --flash ${K2FLASH:?where is an image of its flash?} --font ${K2FONT:?where is a font?} \
	--sd build/card.img --keys build/k2.keys --frames "$at" --png "$out" --text
