#!/usr/bin/env bash
# End-to-end release pipeline for Morphix:
#   1. Build release binary
#   2. Assemble Morphix.app (via bundle.sh)
#   3. codesign the .app with Developer ID + hardened runtime + entitlements
#   4. Build a DMG (with /Applications symlink) containing the signed .app
#   5. codesign the DMG
#   6. Submit the DMG to Apple's notary service and wait for result
#   7. Staple the notarization ticket to the DMG
#   8. Verify end-to-end
#
# Prerequisites (one-time):
#   - Xcode Command Line Tools installed (codesign, notarytool, stapler)
#   - Developer ID Application certificate in login keychain
#   - notarytool credentials stored under a keychain profile. Run once:
#       xcrun notarytool store-credentials "morphix-notary" \
#         --apple-id "<you@example.com>" \
#         --team-id  "<TEAMID>" \
#         --password "<app-specific-password>"
#
# Environment variables (optional overrides):
#   DEVELOPER_ID   Certificate common name. Default: "Developer ID Application: Simon-Pierre Boucher (3YM54G49SN)"
#   NOTARY_PROFILE notarytool --keychain-profile value. Default: "morphix-notary"

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

APP_NAME="Morphix"
VERSION="0.1.0"
BUILD_DIR="$ROOT/build"
APP_DIR="$BUILD_DIR/$APP_NAME.app"
ENTITLEMENTS="$ROOT/scripts/entitlements.plist"
DMG_PATH="$BUILD_DIR/${APP_NAME}-${VERSION}.dmg"
STAGING_DIR="$BUILD_DIR/dmg-staging"

DEVELOPER_ID="${DEVELOPER_ID:-Developer ID Application: Simon-Pierre Boucher (3YM54G49SN)}"
NOTARY_PROFILE="${NOTARY_PROFILE:-morphix-notary}"

hr() { printf '\n── %s ──\n' "$1"; }

hr "1/8  Assemble app bundle"
"$ROOT/scripts/bundle.sh"

hr "2/8  Sign $APP_NAME.app"
codesign --force \
         --timestamp \
         --options runtime \
         --entitlements "$ENTITLEMENTS" \
         --sign "$DEVELOPER_ID" \
         "$APP_DIR"

hr "3/8  Verify app signature"
codesign -v --deep --strict --verbose=2 "$APP_DIR"
codesign --display --verbose=2 "$APP_DIR" 2>&1 | grep -E 'Identifier|TeamIdentifier|Authority|Timestamp|Runtime'

hr "4/8  Build DMG"
rm -rf "$STAGING_DIR"
mkdir -p "$STAGING_DIR"
cp -R "$APP_DIR" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"
rm -f "$DMG_PATH"
hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    -fs HFS+ \
    "$DMG_PATH" >/dev/null

hr "5/8  Sign DMG"
codesign --force \
         --timestamp \
         --sign "$DEVELOPER_ID" \
         "$DMG_PATH"

hr "6/8  Submit for notarization (this can take 1–10 minutes)"
xcrun notarytool submit "$DMG_PATH" \
    --keychain-profile "$NOTARY_PROFILE" \
    --wait

hr "7/8  Staple ticket"
xcrun stapler staple "$DMG_PATH"

hr "8/8  Final verification"
xcrun stapler validate "$DMG_PATH"
spctl -a -t open --context context:primary-signature -v "$DMG_PATH" || true

echo
echo "✅ Done."
echo "   App:  $APP_DIR"
echo "   DMG:  $DMG_PATH"
echo "   SHA:  $(shasum -a 256 "$DMG_PATH" | awk '{print $1}')"
