#!/bin/zsh
# Builds Christ Watches, installs it in Applications, and opens it.
# Without an Apple Development certificate, macOS asks for its permissions again after each rebuild.
set -e
cd "${0:a:h}"
app="Christ Watches.app"
installed="/Applications/$app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
cp Resources/* "$app/Contents/Resources/"
swiftc -Osize -Xlinker -dead_strip -Xlinker -x -swift-version 5 -target arm64-apple-macosx15.0 Sources/*.swift -o "$app/Contents/MacOS/ChristWatches"
if security find-identity -v -p codesigning | grep -q "Apple Development"; then
    codesign --force --sign "Apple Development" "$app"
else
    codesign --force --sign - "$app"
fi

pkill -x ChristWatches || true
rm -rf "$installed"
mv "$app" "$installed"
open "$installed"
