#!/usr/bin/env bash
# Make dist/atcoder-kit-<version>-macos-arm64.tar.gz, the archive that mise installs.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

name="atcoder-kit-$(cat VERSION)"
archive="dist/${name}-macos-arm64.tar.gz"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
root="${stage}/${name}"

mkdir -p dist "${root}/lib/ac-library" "${root}/lib/cpp-dump"
cp -R bin include template "$root/"
cp LICENSE README.md THIRD_PARTY_NOTICES.md VERSION "$root/"
# Only the headers and the license of each library
cp -R lib/ac-library/atcoder lib/ac-library/LICENSE "${root}/lib/ac-library/"
cp -R lib/cpp-dump/cpp-dump lib/cpp-dump/cpp-dump.hpp lib/cpp-dump/LICENSE "${root}/lib/cpp-dump/"
find "$root" -name .DS_Store -delete

# COPYFILE_DISABLE keeps macOS metadata (._ files) out of the archive
COPYFILE_DISABLE=1 tar -czf "$archive" -C "$stage" "$name"
printf '%s\n' "$archive"
