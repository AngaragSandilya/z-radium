#!/usr/bin/env bash
# Generates the Android project files, then applies the app's name,
# network permission and launcher icon. Run once from the app/ folder.
set -euo pipefail

cd "$(dirname "$0")/.."

flutter create . --platforms=android --org app.zradium --project-name z_radium

manifest=android/app/src/main/AndroidManifest.xml
if ! grep -q 'android.permission.INTERNET' "$manifest"; then
  perl -0pi -e 's|(<manifest[^>]*>)|$1\n    <uses-permission android:name="android.permission.INTERNET"/>|' "$manifest"
fi
perl -pi -e 's|android:label="z_radium"|android:label="Z-Radium"|' "$manifest"

flutter pub get
dart run flutter_launcher_icons
