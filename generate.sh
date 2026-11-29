#!/usr/bin/env bash
cd "$(dirname "$0")"
source ./script/setup.sh

source ./versions.sh

export XCODEGEN_AEROSPACE_BUILD_NUMBER="1"
export XCODEGEN_SPARKLE_PUBLIC_ED_KEY=""

generate_xcodeproj=1
generate_cmd_help=1
while test $# -gt 0; do
    case $1 in
        --build-number) XCODEGEN_AEROSPACE_BUILD_NUMBER="$2"; shift 2 ;;
        --sparkle-public-key) XCODEGEN_SPARKLE_PUBLIC_ED_KEY="$2"; shift 2 ;;
        --ignore-cmd-help) generate_cmd_help=0; shift 1 ;;
        --ignore-xcodeproj) generate_xcodeproj=0; shift 1 ;;
        *) echo "Unknown option $1"; exit 1 ;;
    esac
done

if test -z "$XCODEGEN_SPARKLE_PUBLIC_ED_KEY" && test -f script/sparkle-public-key.txt; then
    XCODEGEN_SPARKLE_PUBLIC_ED_KEY="$(tr -d '\n' < script/sparkle-public-key.txt)"
    export XCODEGEN_SPARKLE_PUBLIC_ED_KEY
fi

echo $SWIFT_TOOLCHAIN_VERSION > ./.swift-version

cp Package.swift .swap-Package.swift
sed -i '' "1s|.*|// swift-tools-version: ${SWIFT_PACKAGE_MANAGER_MANIFEST_FORMAT}|" .swap-Package.swift
if ! cmp -s -- .swap-Package.swift Package.swift; then mv -- .swap-Package.swift Package.swift; fi

if test $generate_cmd_help = 1; then
    ./script/generate-cmd-help.sh
fi
./script/generate-subcommand-descriptions.sh

if test $generate_xcodeproj = 1; then
    export XCODEGEN_SWIFT_VERSION=$SWIFT_LANGAUGE_VERSION

    ./script/install-dep.sh --xcodegen
    cd xcode

    # Use the same Swift toolchain in xcodebuild
    XCODEGEN_TOOLCHAINS="$(plutil -extract CFBundleIdentifier raw "$(swiftly use --print-location)/Info.plist")"
    export XCODEGEN_TOOLCHAINS
    ../.deps/xcodegen/xcodegen # https://github.com/yonaskolb/XcodeGen
fi
