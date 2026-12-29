#!/usr/bin/env bash
# Install the pinned Flutter SDK into the given directory, for CI on any OS.
set -euo pipefail

version=3.50.4
revision=fd84ba6db81a704a5cc59ea539c3ecc244c930b3
target=${1:?usage: tool/install_flutter.sh <directory>}

git clone --quiet --depth 1 --branch "$version" \
  https://github.com/flutter/flutter.git "$target"
actual=$(git -C "$target" rev-parse HEAD)
if [[ "$actual" != "$revision" ]]; then
  echo "Flutter $version resolved to $actual, expected $revision" >&2
  exit 1
fi
"$target/bin/flutter" --disable-analytics
"$target/bin/flutter" --version
