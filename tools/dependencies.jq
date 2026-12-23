def fail: "\(.)\n" | halt_error(1);

[.dependencies[][][0] | select([.traits[]?.name] - ["default"] == []) | .identity] as $declared
| [.targets[] | (.dependencies[] | .product[1]? // .product[0]?, .byName[0]?), .pluginUsages[]?.plugin[1]? | strings | ascii_downcase] as $used
| ($graph | [.. | .dependencies? // empty | .[].identity] | unique) as $resolved
| [$lock[].pins[].identity] as $locked
| if $declared - $used != [] then "no target uses \($declared - $used | join(", "))" | fail
  elif $resolved != ($locked | sort) then "Package.resolved does not match Package.swift, run make lock" | fail
  else empty end
