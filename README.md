# setup

This GitHub Action installs [aihc](https://aihc.app/), a Haskell compiler.
It downloads a release executable from
[ai-haskell-compiler/aihc](https://github.com/ai-haskell-compiler/aihc/releases).
It checks the SHA-256 sum of the file and adds `aihc` to the `PATH`.

## Usage

```yaml
steps:
  - uses: actions/checkout@v7
  - uses: ai-haskell-compiler/setup@v1
    with:
      aihc-version: latest
      cache: true
  - run: aihc build
  - run: aihc test
```

## Inputs

| Name | Default | Description |
| --- | --- | --- |
| `aihc-version` | `latest` | The aihc release to install, for example `1.0.0`. |
| `cache` | `false` | If `true`, keep the aihc cache directory between runs. |
| `cache-dependency-path` | `**/*.cabal`, `**/cabal.project`, `**/aihc.lock` | The glob patterns of the files that give the cache key. |

The aihc cache directory is `$XDG_CACHE_HOME/aihc`, or `~/.cache/aihc` if `XDG_CACHE_HOME` is not set.
It has the build store, the core libraries, and the Hackage sources.

## Outputs

| Name | Description |
| --- | --- |
| `aihc-version` | The version of the installed aihc, for example `1.0.0`. |
| `aihc-path` | The absolute path of the `aihc` executable. |
| `cache-hit` | `true` if the cache key matched exactly. |

## Runners

The aihc releases have executables for these runners only:

- Linux on x86-64, for example `ubuntu-24.04`.
- macOS on arm64, for example `macos-15`.

On other runners, the action stops with an error.

aihc uses `clang` to compile and link.
The GitHub-hosted runners above have `clang`.
On a self-hosted runner, install `clang` before you use aihc.

## License

This project is in the public domain. Refer to [LICENSE](LICENSE).
