#!/usr/bin/env bash
set -euo pipefail

record=.github/licenses.json
shipped=$1
: > "$shipped"
components='[]'
seen='[]'
status=0

while IFS=$'\t' read -r url directory version; do
  name=${url#*://}
  name=${name%.git}
  sum=$(find "$directory" -maxdepth 2 -type f \
    \( -ipath "$directory/licen[cs]e*" -o -ipath "$directory/copying*" -o -ipath "$directory/copyright*" \) -print0 |
    LC_ALL=C sort -z | xargs -0 cat -- /dev/null | tr -d '\r' | openssl dgst -sha256 -r | cut -d ' ' -f 1)
  seen=$(jq -c --arg name "$name" '. + [$name]' <<< "$seen")
  license=$(jq -r --arg name "$name" --arg sum "$sum" '.[$name] | select(.sha256 == $sum) | .license' "$record" | tr -d '\r')
  if [ -z "$license" ]; then
    echo "the license of $name is new or has changed. Read it in $directory, then put this in $record:" >&2
    echo "  \"$name\": { \"license\": \"<SPDX expression>\", \"sha256\": \"$sum\" }" >&2
    status=1
  else
    components=$(jq -c --arg name "$name" --arg license "$license" \
      '. + [{name: $name, version: "", purl: $name, licenses: [{expression: $license}]}]' <<< "$components")
    printf '%s\t%s\t%s\t%s\t\n' "$name" "${version:--}" "$license" "$directory" >> "$shipped"
  fi
done

unused=$(jq -r --argjson seen "$seen" 'keys - $seen | join(", ")' "$record" | tr -d '\r')
if [ -n "$unused" ]; then
  echo "$record lists what is not a dependency: $unused" >&2
  status=1
fi
jq -n --argjson components "$components" '{$components}' | jq -f .github/licenses.jq || status=1
exit "$status"
