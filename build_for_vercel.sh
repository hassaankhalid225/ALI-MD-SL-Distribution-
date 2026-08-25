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

echo "Building for web..."
flutter build web --release

echo "Build completed successfully!"
