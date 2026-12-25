#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
swiftc MessagesExtension/{Duel,Position}.swift MessagesExtension/WeeklyPrizes.swift Tests/main.swift -o build/gambit-tests
build/gambit-tests
