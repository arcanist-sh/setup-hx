<a href="https://arcanist.sh/hx/">
  <img src=".github/assets/banner.png" alt="setup-hx, a GitHub Action: hx and GHC in CI, in one step.">
</a>

Install [hx](https://arcanist.sh/hx/), the Haskell toolchain, in a GitHub Actions workflow, and
optionally a GHC through it.

```yaml
- uses: arcanist-sh/setup-hx@v1
  with:
    ghc-version: "9.10.3"
- run: hx build
- run: hx test
```

## Inputs

| Input | Default | Meaning |
|---|---|---|
| `version` | `latest` | hx version, such as `0.11.0` |
| `ghc-version` | none | GHC to install with `hx toolchain install` and put on `PATH` |
| `cache` | `true` | Cache the GHC toolchain, hx's caches and downloaded packages, keyed by OS, hx and GHC versions and `hx.lock` |
| `github-token` | `github.token` | Token for resolving `latest` |

Outputs: `version` (the hx installed), `path` (its directory), `ghc-version`.

The release archive is checked against its published SHA-256 before it is unpacked. Runners:
Linux (x64, ARM64), macOS (ARM64, x64) and Windows (x64).

## Examples

Build against the lockfile, failing if it is out of date:

```yaml
- uses: arcanist-sh/setup-hx@v1
  with:
    ghc-version: "9.10.3"
- run: hx lock --check
- run: hx build --locked
```

A matrix over GHC versions:

```yaml
strategy:
  matrix:
    ghc: ["9.8.4", "9.10.3", "9.12.2"]
steps:
  - uses: actions/checkout@v4
  - uses: arcanist-sh/setup-hx@v1
    with:
      ghc-version: ${{ matrix.ghc }}
  - run: hx test
```

For bhc, the Basel Haskell Compiler, see
[arcanist-sh/setup-bhc](https://github.com/arcanist-sh/setup-bhc).

## License

MIT
