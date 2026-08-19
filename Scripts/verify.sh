#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "==> Building MyFinance and unit tests for generic iOS Simulator"
xcodebuild \
  -project MyFinance.xcodeproj \
  -scheme MyFinance \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build-for-testing

echo "==> App + test build OK"
echo "==> To execute tests: Product > Test in Xcode (Cmd-U)"
