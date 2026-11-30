#!/bin/sh
set -e

# Navigate to repository root
cd "$CI_PRIMARY_REPOSITORY_PATH"

TARGET="lib/main.dart"

# Resolve version name and build number
PUBSPEC_LINE=$(grep -E '^version:' pubspec.yaml | head -n1)
PUBSPEC_NAME=$(echo "$PUBSPEC_LINE" | sed -n 's/^version:[[:space:]]*\([0-9][0-9.]*\).*/\1/p')
PUBSPEC_BUILD=$(echo "$PUBSPEC_LINE" | sed -n 's/.*+\([0-9][0-9]*\).*/\1/p')

BUILD_NAME="${PUBSPEC_NAME:-1.0.0}"
BASE_BUILD="${PUBSPEC_BUILD:-0}"
BUILD_NUMBER=$((BASE_BUILD + ${CI_BUILD_NUMBER:-1}))

if [ -n "${CI_TAG:-}" ]; then
  TAG_CORE="${CI_TAG%-prod}"
  VER_PART="${TAG_CORE#ios-v}"
  PARSED_NAME=$(echo "$VER_PART" | sed -n 's/^\([0-9][0-9.]*\).*/\1/p')
  PARSED_NUM=$(echo "$VER_PART" | sed -n 's/^[0-9][0-9.]*[+b-]*\([0-9][0-9]*\)$/\1/p')
  if [ -n "$PARSED_NAME" ]; then
    BUILD_NAME="$PARSED_NAME"
  fi
  if [ -n "$PARSED_NUM" ] && [ "$VER_PART" != "$PARSED_NAME" ]; then
    BUILD_NUMBER="$PARSED_NUM"
  fi
fi

echo "=== Xcode Cloud Flutter Setup ==="
echo "Target:       $TARGET"
echo "Version:      $BUILD_NAME ($BUILD_NUMBER)"

# Install Flutter SDK (pinned to match CI)
FLUTTER_VERSION="3.47.9"
if [ ! -d "$HOME/flutter" ]; then
  git clone https://github.com/flutter/flutter.git --depth 1 -b "$FLUTTER_VERSION" "$HOME/flutter"
fi
export PATH="$PATH:$HOME/flutter/bin"

flutter --version
flutter config --no-enable-swift-package-manager || true
flutter precache --ios

# Fetch Dart packages & generate ios/Flutter/Generated.xcconfig
flutter pub get
flutter build ios --release --config-only --no-codesign \
  -t "$TARGET" \
  --build-name="$BUILD_NAME" \
  --build-number="$BUILD_NUMBER"

# Install CocoaPods dependencies
if ! command -v pod >/dev/null 2>&1; then
  HOMEBREW_NO_AUTO_UPDATE=1 brew install cocoapods
fi

cd ios
pod install
exit 0
