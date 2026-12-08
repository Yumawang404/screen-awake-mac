#!/bin/sh
set -eu

cd "$(dirname "$0")"
build_dir="$PWD/build"
bundle="$build_dir/屏幕常亮.app"
executable="$bundle/Contents/MacOS/ScreenAwake"
version=$(/usr/bin/plutil -extract CFBundleShortVersionString raw Info.plist)

mkdir -p "$bundle/Contents/MacOS"
cp Info.plist "$bundle/Contents/Info.plist"

for arch in arm64 x86_64; do
    /usr/bin/xcrun swiftc -swift-version 6 -O -target "$arch-apple-macosx11.0" \
        -module-cache-path "$build_dir/cache-$arch" \
        ScreenAwake.swift -o "$build_dir/ScreenAwake-$arch"
done

/usr/bin/lipo -create "$build_dir/ScreenAwake-arm64" "$build_dir/ScreenAwake-x86_64" -output "$executable"
/usr/bin/codesign --force --sign - "$bundle"
/usr/bin/codesign --verify --strict --all-architectures "$bundle"
/usr/bin/ditto -c -k --keepParent "$bundle" "$build_dir/ScreenAwake-$version-macOS.zip"
