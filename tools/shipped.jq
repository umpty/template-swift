[$sbom[0].components[]."bom-ref"] as $shipped
| [.. | objects | select(has("identity") and (.url | test("^[a-z]+://")))]
| unique_by(.identity)[]
| select(.identity as $identity | $shipped | index([$identity]))
| [.url, .path, .version]
| @tsv
