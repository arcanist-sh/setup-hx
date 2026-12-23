#!/usr/bin/env bash
# Install an hx release for this runner and put it on PATH.
#
# Environment: HX_VERSION ("latest" or a version, with or without "v"),
# GH_TOKEN (for the GitHub API). Writes the `version` and `path` outputs.
set -euo pipefail

repo=arcanist-sh/hx

api() {
  curl -fsSL --retry 3 \
    -H "Accept: application/vnd.github+json" \
    ${GH_TOKEN:+-H "Authorization: Bearer $GH_TOKEN"} \
    "https://api.github.com/repos/$repo/$1"
}

version="${HX_VERSION:-latest}"
if [ "$version" = latest ]; then
  version=$(api releases/latest | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -n 1)
  [ -n "$version" ] || { echo "::error::could not find the latest hx release"; exit 1; }
fi
version="${version#v}"

case "$RUNNER_OS/$RUNNER_ARCH" in
  Linux/X64) target=x86_64-unknown-linux-gnu; ext=tar.gz ;;
  Linux/ARM64) target=aarch64-unknown-linux-gnu; ext=tar.gz ;;
  macOS/ARM64) target=aarch64-apple-darwin; ext=tar.gz ;;
  macOS/X64) target=x86_64-apple-darwin; ext=tar.gz ;;
  Windows/X64) target=x86_64-pc-windows-msvc; ext=zip ;;
  *) echo "::error::hx has no release for $RUNNER_OS/$RUNNER_ARCH"; exit 1 ;;
esac

asset="hx-v$version-$target.$ext"
dest="${RUNNER_TOOL_CACHE:-$RUNNER_TEMP}/hx/$version/$target"
if [ ! -x "$dest/hx" ] && [ ! -f "$dest/hx.exe" ]; then
  work=$(mktemp -d)
  base="https://github.com/$repo/releases/download/v$version"
  echo "Downloading $asset"
  curl -fsSL --retry 3 -o "$work/$asset" "$base/$asset"
  curl -fsSL --retry 3 -o "$work/$asset.sha256" "$base/$asset.sha256"
  expected=$(awk '{print $1}' "$work/$asset.sha256")
  if command -v sha256sum >/dev/null; then
    actual=$(sha256sum "$work/$asset" | awk '{print $1}')
  else
    actual=$(shasum -a 256 "$work/$asset" | awk '{print $1}')
  fi
  if [ "$expected" != "$actual" ]; then
    echo "::error::checksum mismatch for $asset: expected $expected, got $actual"
    exit 1
  fi
  mkdir -p "$dest"
  if [ "$ext" = zip ]; then
    # The Git Bash on GitHub's Windows runners no longer ships unzip; Windows' own
    # tar.exe (bsdtar) reads zip archives, and PowerShell is the last resort.
    if command -v unzip >/dev/null; then
      unzip -q -o "$work/$asset" -d "$dest"
    elif [ -x /c/Windows/System32/tar.exe ]; then
      /c/Windows/System32/tar.exe -xf "$(cygpath -w "$work/$asset")" -C "$(cygpath -w "$dest")"
    else
      powershell.exe -NoProfile -Command \
        "Expand-Archive -Force -LiteralPath '$(cygpath -w "$work/$asset")' -DestinationPath '$(cygpath -w "$dest")'"
    fi
  else
    tar -xzf "$work/$asset" -C "$dest"
  fi
  rm -rf "$work"
fi

echo "$dest" >> "$GITHUB_PATH"
echo "version=$version" >> "$GITHUB_OUTPUT"
echo "path=$dest" >> "$GITHUB_OUTPUT"
echo "Installed hx $version ($target)"
