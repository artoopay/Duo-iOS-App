#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
app="Duo iOS App"
flags=(-swift-version 6 -default-isolation MainActor -parse-as-library)
xcrun --sdk macosx swiftc "${flags[@]}" "$app"/Models/*.swift "$app"/MockData/PortalDemo.swift \
    "$app"/App/Store.swift "$app"/Senyum/{SenyumModel,SenyumWallet}.swift \
    Tests/SenyumChecks.swift -o "$temp/SenyumChecks"
"$temp/SenyumChecks"
xcrun --sdk iphonesimulator swiftc "${flags[@]}" -D DEBUG -typecheck \
    -target "$(uname -m)-apple-ios18.0-simulator" -module-name Duo \
    "$app"/*.swift "$app"/*/*.swift
xcodebuild -project "$app.xcodeproj" -scheme "$app" -configuration Debug \
    -destination 'generic/platform=iOS Simulator' -derivedDataPath "$temp/Derived" \
    CODE_SIGNING_ALLOWED=NO build
