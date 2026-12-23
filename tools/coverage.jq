def fail: "\(.)\n" | halt_error(1);

$package[0] as $package
| ($package.targets | map({key: .name, value: (.target_dependencies // [])}) | from_entries) as $needs
| def reach: ., ($needs[.][] | reach);
  [$package.targets[] | select(.type == "library" or .type == "executable")] as $sources
| [$package.targets[] | select(.type == "test") | .name | reach] as $tested
| ([$sources[].name] - $tested) as $untested
| [.data[].files[] | select(.filename as $file | any($sources[]; "\($package.path)/\(.path)/" as $directory | $file | startswith($directory))) | .summary.lines] as $lines
| (100 * ($lines | map(.covered) | add // 0) / ([1, ($lines | map(.count) | add // 0)] | max) | floor) as $coverage
| if $untested != [] then "no test target depends on \($untested | join(", "))" | fail
  elif $coverage < $floor then "line coverage \($coverage) percent is below \($floor)" | fail
  else "line coverage \($coverage) percent" end
