(.dependencies | map({key: .ref, value: .dependsOn}) | from_entries) as $needs
| .metadata.component["bom-ref"] as $root
| def reach($seen): if . - $seen == [] then $seen else (. - $seen) as $new | [$new[] | $needs[.] // [] | .[]] | unique | reach($seen + $new) end;
[.components[] | select(.scope != "excluded" and (."bom-ref" | startswith("\($root):"))) | ."bom-ref"] as $products
| ($products | reach([])) as $used
| ([$root] + $used + [$used[] | split(":")[0]] | unique) as $keep
| .components |= map(select(."bom-ref" as $ref | $keep | index($ref)))
| .dependencies |= map(select(.ref as $ref | $keep | index($ref)) | .dependsOn |= map(select(. as $ref | $keep | index($ref))))
