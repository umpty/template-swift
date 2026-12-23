<img src=".github/logo.svg" width="72" height="72" alt="">

# template-swift

Starting point for umpty Swift projects.

## Install

Every [release](https://github.com/umpty/template-swift/releases) carries an archive for macOS (universal) and for Linux (x86_64 and aarch64). To build from source:

```sh
git clone https://github.com/umpty/template-swift
cd template-swift
swift build --configuration release
```

`swift build --configuration release --show-bin-path` prints the directory that holds the executable.

To use the library, add the package to the dependencies in `Package.swift`:

```swift
.package(url: "https://github.com/umpty/template-swift", from: "0.1.0")
```

## Usage

```sh
template-swift
template-swift umpty
```

```swift
import TemplateSwift

print(greet("umpty"))
```

## Development

```sh
make check
```

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
