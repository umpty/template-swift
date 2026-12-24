#!/usr/bin/env bash
set -euo pipefail

shipped=$1
texts=$(dirname "$shipped")/embedded
packages=$(cut -f 4 "$shipped")
mkdir -p "$texts"

while read -r name license part file; do
  while IFS= read -r package; do
    if [ -n "$package" ] && [ -d "$package/Sources/$part" ]; then
      text="$texts/$name.txt"
      # Without a text the row makes notices.sh fail and ask for one.
      if [ -f "$package/Sources/$part/$file" ]; then
        tr -d '\r' < "$package/Sources/$part/$file" |
          awk '/Copyright/ { inside = 1 } inside { last = sub(/ *\*\/.*/, ""); sub(/^ \* ?/, ""); print } last { exit }' > "$text"
        test -s "$text" || rm "$text"
      fi
      printf '%s\t-\t%s\t%s\t\n' "$name" "${license//_/ }" "$text" >> "$shipped"
    fi
  done <<< "$packages"
done <<'PARTS'
xkcp CC0-1.0_AND_Brian-Gladman-3-Clause CXKCP FIPS202-opt64/brg_endian.h
freebsd-sha1 BSD-3-Clause CNIOSHA1 c_nio_sha1.c
PARTS
