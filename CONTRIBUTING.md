# Contributing

This project follows the [umpty handbook](https://github.com/umpty/handbook). Read `process.md` there before the first change.

```sh
make check
```

runs everything CI runs: lint, tests with coverage, dependency audit. `make fmt` formats. A change is ready when `make check` passes.

## Requirements

- Swift, the version in `.swift-version` or newer: on macOS from Xcode, on Linux through [swiftly](https://www.swift.org/install) or `make toolchain`
- make, curl, jq
- `make setup` installs the remaining tools
