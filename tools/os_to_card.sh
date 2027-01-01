#!/bin/sh
# PascalOS on the K2's card in this Mac:   sh tools/os_to_card.sh [CARD]        after make os
# PascalOS/pascalos.pgz starts it, and is in Forge's menu of applications; PascalOS/Steps has the tests; System/Forge is the Forge that it starts.
# Nothing else on the card is touched.
set -eu
card=${1:-/Volumes/F256K2}
here=$(cd "$(dirname "$0")/.." && pwd)
forge=$(dirname "$here")/f256k-workbench/build/forge.pgz
[ -d "$card/Applications" ] || { echo "No K2 card at $card" >&2; exit 1; }
[ -f "$here/build/os/step4.pgz" ] && [ -f "$forge" ] || { echo "Nothing is built yet: make os, and make in Forge's folder" >&2; exit 1; }
export COPYFILE_DISABLE=1
put() { cp -X "$1" "$2"; cmp "$1" "$2"; }
mkdir -p "$card/PascalOS/Steps" "$card/System/Forge"
for one in step0.pgz step1.pgz step2.pgz step3.pgz step5.pgz talk.pgz typing.pgz big hello; do
	put "$here/build/os/$one" "$card/PascalOS/Steps/$one"
	rm -f "$card/PascalOS/$one"             # where they were at first
done
put "$here/build/os/step4.pgz" "$card/PascalOS/pascalos.pgz"
put "$forge" "$card/System/Forge/forge.pgz"
find "$card/PascalOS" "$card/System/Forge" -name '._*' -exec rm -f {} +
sync
echo "On the card, and compared:"
ls "$card/PascalOS" "$card/PascalOS/Steps" "$card/System/Forge"
