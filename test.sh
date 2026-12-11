#!/bin/zsh
set -eu
cd "$(dirname "$0")"
mkdir -p .build
swiftc -swift-version 5 Core.swift Tests.swift -o .build/pdfdesk-tests
.build/pdfdesk-tests
