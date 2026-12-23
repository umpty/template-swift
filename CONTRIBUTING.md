# Contributing

This project follows the [umpty handbook](https://github.com/umpty/handbook). Read `process.md` there before the first change.

```sh
make check
```

runs everything CI runs: lint, tests with coverage, dependency audit. `make fmt` formats. A change is ready when `make check` passes.

## Requirements

- Swift 6.3 or newer, from Xcode or from [swift.org](https://www.swift.org/install)
- make, curl, jq
- `make setup` installs the remaining tools
