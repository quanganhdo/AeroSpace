#!/usr/bin/env bash
set -e
set -u
set -o pipefail

if test $# -ne 3; then
    echo "Usage: $0 UPDATE_ARCHIVE GITHUB_REPO TAG" > /dev/stderr
    exit 1
fi

update_archive="$1"
github_repo="$2"
tag="$3"
sparkle_tools_dir="${SPARKLE_TOOLS_DIR:-.notarization-build/SourcePackages/artifacts/sparkle/Sparkle/bin}"
sparkle_key_account="do.anh.Aerospace.backup-2026-11-29"
generate_appcast="$sparkle_tools_dir/generate_appcast"
generate_keys="$sparkle_tools_dir/generate_keys"
input_dir=".release/sparkle-appcast-input"
output_path=".release/appcast.xml"

if ! test -f "$update_archive"; then
    echo "Update archive not found: $update_archive" > /dev/stderr
    exit 1
fi
if ! test -x "$generate_appcast"; then
    echo "Sparkle generate_appcast tool not found: $generate_appcast" > /dev/stderr
    exit 1
fi

if test "$("$generate_keys" --account "$sparkle_key_account" -p)" != "$(tr -d '\n' < script/sparkle-public-key.txt)"; then
    echo "Sparkle Keychain key does not match script/sparkle-public-key.txt" >&2
    exit 1
fi

rm -rf "$input_dir"
mkdir -p "$input_dir"
cp "$update_archive" "$input_dir"

"$generate_appcast" \
    --account "$sparkle_key_account" \
    --download-url-prefix "https://github.com/$github_repo/releases/download/$tag/" \
    "$input_dir"

if ! test -f "$input_dir/appcast.xml"; then
    echo "Sparkle did not generate appcast.xml" > /dev/stderr
    exit 1
fi
# Sparkle 2.9+ infers this requirement from the arm64-only app executable.
# Reject feeds that could offer an incompatible update to an Intel Mac.
arm64_feed_xpath='boolean(/rss/channel/item) and not(/rss/channel/item[not(*[local-name() = "hardwareRequirements" and normalize-space(.) = "arm64"])])'
if test "$(/usr/bin/xmllint --xpath "$arm64_feed_xpath" "$input_dir/appcast.xml")" != true; then
    echo "Sparkle appcast must require arm64 for every update" >&2
    exit 1
fi
cp "$input_dir/appcast.xml" "$output_path"
