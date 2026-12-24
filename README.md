<img src=".github/logo.svg" width="72" height="72" alt="">

# template-swift

Starting point for umpty Swift projects.

The template itself is not published on Homebrew.

## Install and update

```sh
curl -fsSL https://raw.githubusercontent.com/umpty/install/main/install.sh | sh -s -- template-swift
```

Run the same command again to update. With Homebrew: `brew install umpty/tap/template-swift` and `brew upgrade`.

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
