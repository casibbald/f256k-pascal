#!/bin/sh
# PascalOS on the K2's card in this Mac:   sh tools/os_to_card.sh [CARD]        after make os
# PascalOS/pascalos.pgz starts it, with a shell, and is in Forge's menu of applications; PascalOS/desk.pgz is the same with Forge at once; PascalOS/Steps has the tests, PascalOS/Examples scripts;
# System/Forge is the Forge that it starts; bin and etc belong to the shell.  What is in etc already stays as it is.  Nothing else on the card is touched.
set -eu
card=${1:-/Volumes/F256K2}
here=$(cd "$(dirname "$0")/.." && pwd)
forge=$(dirname "$here")/f256k-workbench/build/forge.pgz
[ -d "$card/Applications" ] || { echo "No K2 card at $card" >&2; exit 1; }
[ -f "$here/build/os/card/bin/sh" ] && [ -f "$forge" ] || { echo "Nothing is built yet: make os, and make in Forge's folder" >&2; exit 1; }
export COPYFILE_DISABLE=1
put() { cp -X "$1" "$2"; cmp "$1" "$2"; }
mkdir -p "$card/PascalOS/Steps" "$card/System/Forge" "$card/bin" "$card/etc/units" "$card/tmp" "$card/PascalOS/Examples/units"
for one in step0.pgz step1.pgz step2.pgz step3.pgz step5.pgz talk.pgz typing.pgz big hello; do
	put "$here/build/os/$one" "$card/PascalOS/Steps/$one"
	rm -f "$card/PascalOS/$one"             # where they were at first
done
put "$here/build/os/pascalos.pgz" "$card/PascalOS/pascalos.pgz"
(cd "$here/pascalos/examples" && find . -type f ! -name README.md) | while read -r one; do put "$here/pascalos/examples/$one" "$card/PascalOS/Examples/$one"; done
put "$here/build/os/step4.pgz" "$card/PascalOS/desk.pgz"
for one in "$here"/build/os/card/bin/*; do put "$one" "$card/bin/$(basename "$one")"; done
(cd "$here/build/os/card" && find etc -type f) | while read -r one; do [ -f "$card/$one" ] || put "$here/build/os/card/$one" "$card/$one"; done
put "$forge" "$card/System/Forge/forge.pgz"
find "$card/PascalOS" "$card/System/Forge" "$card/bin" "$card/etc" -name '._*' -exec rm -f {} +
sync
echo "On the card, and compared:"
ls "$card/PascalOS" "$card/PascalOS/Steps" "$card/System/Forge" "$card/bin" "$card/etc/units"
