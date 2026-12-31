# Changelog

This project does not yet have a versioned release process.
There are no Git tags or GitHub Releases at this time.

## Unreleased

- `scripts/check-image-metrics.sh` now compares the `--list-tools` name and
  category columns against `scripts/expected-tools.tsv` instead of only
  counting lines. The `AUDIT_TOOLCHAIN_EXPECTED_TOOL_COUNT` environment
  variable is replaced by `AUDIT_TOOLCHAIN_EXPECTED_TOOLS_FILE`.
- Renamed three `--list-tools` inventory entries so the name column
  matches the runnable command instead of the package identifier:
  `cargo-audit` -> `cargo audit`, `cargo-deny` -> `cargo deny`,
  `typescript` -> `tsc`. The tools themselves are unchanged; only the
  reported name changed, so automation matching on the old names must
  switch to the new ones.

## How to reference a specific version

Since there are no versioned releases, pin by commit SHA:

```sh
git clone https://github.com/kitsuyui/audit-toolchain.git
cd audit-toolchain
git checkout <commit-sha>
docker build \
  --build-arg AUDIT_TOOLCHAIN_VERSION="<commit-sha>" \
  -t audit-toolchain:<commit-sha> .
```

The `AUDIT_TOOLCHAIN_VERSION` build argument is embedded in the image via OCI labels
and in `/usr/local/share/audit-toolchain/metadata.txt`, so `docker run --rm audit-toolchain:<tag> --version`
identifies the exact source revision.

See [Determinism](./README.md#determinism) in README for the reproducibility guarantee.

## Historical summary

The project was established to provide a single Docker image with language-agnostic
audit tools (ruff, mypy, vulture, biome, knip, madge, shellcheck, staticcheck,
cargo audit, govulncheck, lychee, etc.). See the
[commit history](https://github.com/kitsuyui/audit-toolchain/commits/main) for a
complete record of all changes.
