#!/bin/zsh
set -e
cd "${0:a:h}"
out=$(mktemp -d)
swiftc -swift-version 5 Sources/WordMatcher.swift Tests/main.swift -o "$out/tests"
"$out/tests"
rm -r "$out"
