#!/bin/bash
set -e

# Install Flutter if not present
if ! command -v flutter &> /dev/null; then
  echo "Flutter not found. Installing..."
  git clone https://github.com/flutter/flutter.git -b stable /tmp/flutter
  export PATH="/tmp/flutter/bin:$PATH"
  flutter precache --web
fi

echo "Flutter version:"
flutter --version

echo "Getting dependencies..."
flutter pub get

# Id of this build: open browser tabs compare it with build_id.txt and offer
# to reload when a newer version has been published
BUILD_ID="${VERCEL_GIT_COMMIT_SHA:-$(date +%s)}"

echo "Building for web (disabling stale service worker cache)..."
flutter build web --release --pwa-strategy=none --dart-define=BUILD_ID="$BUILD_ID"
printf '%s' "$BUILD_ID" > build/web/build_id.txt

echo "Build completed successfully!"
