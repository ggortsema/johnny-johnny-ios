#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

for command in plutil python3 xcodebuild; do
  if ! command -v "$command" >/dev/null 2>&1; then
    echo "Required command not found: $command" >&2
    echo "Run this verification on a Mac with Xcode installed." >&2
    exit 69
  fi
done

plutil -lint JohnnyJohnny.xcodeproj/project.pbxproj
plutil -lint JohnnyJohnny/Resources/Info.plist
plutil -lint JohnnyJohnny/Resources/Auth0.plist
plutil -lint JohnnyJohnny/Resources/PrivacyInfo.xcprivacy
python3 -m json.tool JohnnyJohnny/Resources/Assets.xcassets/Contents.json >/dev/null
python3 -m json.tool JohnnyJohnny/Resources/Assets.xcassets/AccentColor.colorset/Contents.json >/dev/null
python3 -m json.tool JohnnyJohnny/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json >/dev/null

AUTH0_CLIENT_ID="$(/usr/libexec/PlistBuddy -c 'Print :ClientId' JohnnyJohnny/Resources/Auth0.plist 2>/dev/null || true)"
if [[ -z "$AUTH0_CLIENT_ID" ]]; then
  echo "Auth0 ClientId is missing from JohnnyJohnny/Resources/Auth0.plist." >&2
  exit 65
fi
if [[ "$AUTH0_CLIENT_ID" == "REPLACE_WITH_NATIVE_AUTH0_CLIENT_ID" ]]; then
  if [[ "${REQUIRE_AUTH0_CONFIG:-0}" == "1" ]]; then
    echo "Auth0 ClientId is still the placeholder." >&2
    exit 65
  fi
  echo "Warning: Auth0 ClientId is still the placeholder; build validation will continue." >&2
fi

SIMULATOR_DESTINATION="${IOS_SIMULATOR_DESTINATION:-platform=iOS Simulator,name=iPhone 17 Pro Max,OS=latest}"

xcodebuild -resolvePackageDependencies \
  -project JohnnyJohnny.xcodeproj \
  -scheme JohnnyJohnny

xcodebuild build \
  -project JohnnyJohnny.xcodeproj \
  -scheme JohnnyJohnny \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO

xcodebuild test \
  -project JohnnyJohnny.xcodeproj \
  -scheme JohnnyJohnny \
  -configuration Debug \
  -destination "$SIMULATOR_DESTINATION" \
  CODE_SIGNING_ALLOWED=NO
