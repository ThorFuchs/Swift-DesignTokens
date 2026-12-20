#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Copies the unchanged DocumentStyles sources and tests (Apache-2.0) from the public
# Swift-DocStudio repository at a fixed revision into the probe's Styles package.
# They are fetched rather than committed; document-styles.sha256 pins their content.
set -euo pipefail
cd "$(dirname "$0")"
REVISION=4b0fbc684caaa9899e619c392fe3d445bcd8335d
URL=https://github.com/ThorFuchs/Swift-DocStudio.git
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
git -C "$work" init -q
git -C "$work" fetch -q --depth 1 "$URL" "$REVISION"
git -C "$work" checkout -q FETCH_HEAD
rm -rf Styles/Sources/DocumentStyles Styles/Tests/DocumentStylesTests
mkdir -p Styles/Sources Styles/Tests
cp -R "$work/Sources/DocumentStyles" Styles/Sources/DocumentStyles
cp -R "$work/Tests/DocumentStylesTests" Styles/Tests/DocumentStylesTests
if command -v sha256sum > /dev/null; then sum() { sha256sum "$@"; }; else sum() { shasum -a 256 "$@"; }; fi
(cd Styles && find Sources/DocumentStyles Tests/DocumentStylesTests -type f | LC_ALL=C sort | while read -r f; do sum "$f"; done) > "$work/actual.sha256"
if [ -f document-styles.sha256 ]; then
    diff document-styles.sha256 "$work/actual.sha256" || { echo "DocumentStyles content differs from the pinned digests"; exit 1; }
else
    cp "$work/actual.sha256" document-styles.sha256
fi
echo "DocumentStyles at $REVISION: $(grep -c Sources/ document-styles.sha256) sources, $(grep -c Tests/ document-styles.sha256) test files"
