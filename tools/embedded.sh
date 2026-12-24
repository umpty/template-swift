#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob
export LC_ALL=C

shipped=$1
records=.github/notices
texts=$(dirname "$shipped")/embedded
packages=$(cut -f 4 "$shipped")
grants='permission is (hereby )?granted|permission to (use|copy)|redistribution and use'
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
status=0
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

# A license that only sits in a source file is in no license file, so NOTICES would lack it.
cat > "$work/scan.awk" <<'AWK'
function plain(line) {
  line = tolower(line)
  gsub(/copyright|\(c\)|all rights reserved|<[^>]*>/, " ", line)
  gsub(/[^a-z]+/, " ", line)
  sub(/^ /, "", line)
  sub(/ $/, "", line)
  return line
}
function holds(key,   i) {
  if (!index(text[key] " ", " " grant " ")) {
    return 0
  }
  for (i = 1; i <= count; i++) {
    if (holder[i] != "" && !((key, holder[i]) in lines)) {
      return 0
    }
  }
  return 1
}
{
  sub(/\r$/, "")
  line = tolower($0)
  gsub(/\302\251/, "(c)", line)
}
kind != "source" {
  if (kind == "record" && FNR == 1) {
    record[++records] = FILENAME
  }
  key = kind == "record" ? FILENAME : kind
  if (plain(line) != "") {
    text[key] = text[key] " " plain(line)
    lines[key, plain(line)] = 1
  }
  next
}
FNR == 1 {
  count = 0
  open = 0
}
match(line, grants) {
  grant = plain(substr(line, RSTART, RLENGTH))
  open = 0
  if (holds("own")) {
    next
  }
  first = ""
  for (i = count; i >= 1; i--) {
    if (holder[i] != "") {
      first = shown[i]
    }
  }
  found = "-"
  # A record is matched by its copyright line, so a text without one has no record.
  for (r = records; r >= 1 && first != ""; r--) {
    if (holds(record[r])) {
      found = record[r]
    }
  }
  print FILENAME "\t" found "\t" first
  next
}
line ~ /^[^a-z0-9(]*(copyright|\(c\))|copyright[^a-z0-9]*(\(c\)|[0-9])/ && line !~ /copyright (holder|owner|notice)/ {
  if (!open) {
    count = 0
  }
  open = 1
  holder[++count] = plain(line)
  shown[count] = $0
  gsub(/[[:cntrl:]]/, " ", shown[count])
  sub(/^[ \/*#;-]*/, "", shown[count])
  next
}
plain(line) != "" {
  open = 0
}
AWK

while IFS=$'\t' read -r name version license package rest; do
  if [ ! -d "$package" ]; then
    continue
  fi
  # What notices.sh prints for the package is what NOTICES gets of it.
  printf '%s\t%s\t%s\t%s\t%s\n' "$name" "$version" "$license" "$package" "$rest" | .github/notices.sh "$work/own" 2> /dev/null || : > "$work/own"
  found=$({ grep -rIilE "$grants" --exclude-dir=.git "$package" || [ $? = 1 ]; } | sort | tr '\n' '\0' |
    xargs -0 awk -v grants="$grants" -f "$work/scan.awk" kind=own "$work/own" "$texts"/*.txt kind=record "$records"/*.txt kind=source | sort -u)
  if [ -z "$found" ]; then
    continue
  fi
  # Tests, tools and plugins of a dependency are not in the program. Without an answer every file counts.
  targets=$(swift package --package-path "$package" --scratch-path "$work/scratch" describe --type json < /dev/null 2> /dev/null |
    jq -r '.targets[] | select(.type | IN("executable", "macro", "plugin", "snippet", "test") | not) | .path') || targets=.
  while IFS=$'\t' read -r file record holder; do
    file=${file#"$package"/}
    while IFS= read -r target; do
      if [ "$target" = . ] || [[ $file == "$target"/* ]]; then
        if [ "$record" != - ]; then
          record=${record##*/}
          printf '%s\t-\tlicense below\t%s\t\n' "${record%.txt}" "$records/$record" >> "$work/rows"
        elif [ -n "$holder" ]; then
          echo "$name carries software of others in $file ($holder). Read its license there and put the text in $records/<name>.txt" >&2
          status=1
        else
          echo "$name carries a license without a copyright line in $file. Put the license of $name and that text in $records/${name//[^A-Za-z0-9._-]/-}.txt" >&2
          status=1
        fi
        break
      fi
    done <<< "$targets"
  done <<< "$found"
done < "$shipped"

if [ -f "$work/rows" ]; then
  sort -u "$work/rows" >> "$shipped"
fi
exit "$status"
