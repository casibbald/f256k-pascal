#!/bin/sh
# Fetch the compiler and the hardware library into third_party/, each at the version this was made with.
set -eu
cd "$(dirname "$0")/.."

get() {   # name, repository, commit
	path="third_party/$1"
	if [ -d "$path/.git" ] && [ "$(git -C "$path" rev-parse HEAD)" = "$3" ]; then
		return
	fi
	mkdir -p "$path"
	git init -q "$path"
	git -C "$path" fetch -q --depth 1 "https://github.com/$2.git" "$3"
	git -C "$path" checkout -q FETCH_HEAD
	echo "$path: $3"
}

get oscar64 sdwfrost/oscar64 9f73d351366b5b2001326e59cbfd3e8208d72d61
get f256lib-oscar64 sdwfrost/f256lib-oscar64 17429f491d6662a8b2bdbedcb9a412b011237e76

# A fault of the compiler's library: where it divides a negative number it looks at the sign of the wrong byte.
crt=third_party/oscar64/include/crt.c
perl -0pi -e 's/(__asm divmods16.*?jsr negaccu\n\t\tbit tmp) \+ 3/$1 + 1/s' "$crt"
perl -0ne 'exit !/__asm divmods16.*?jsr negaccu\n\t\tbit tmp \+ 1\n/s' "$crt" || { echo "$crt: the fault is not where it was" >&2; exit 1; }
