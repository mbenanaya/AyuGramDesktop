#!/usr/bin/env bash
# Builds Telegram.app (arm64, Release, ad-hoc signed) and packs it into ./Telegram_<ver>.dmg.
# Needs Xcode 26 (the .icon app icons) and ../Libraries from Telegram/build/prepare/mac.sh.
# Rewrites CMakeLists/plist on the checkout: run it in CI, never on your working copy.
set -euo pipefail
cd "$(dirname "$0")/.."
V=$(awk '/AppVersionStr /{print $2}' Telegram/build/version)

# Bundle named Telegram.app; tgdark is the main icon, AyuGram's default becomes an alternate.
perl -0pi -e '
  s/set\(output_name "AyuGram"\)/set(output_name "Telegram")/;
  s/(set\(ayugram_icons\n(\s+))Default\n/$1Default\n$2Tgdark\n/;
  s/APPICON_NAME AppIcon-Default/APPICON_NAME AppIcon-Tgdark/;
  s/ALTERNATE_APPICON_NAMES "/ALTERNATE_APPICON_NAMES "AppIcon-Default /;
' Telegram/CMakeLists.txt
perl -pi -e 's/AppIcon-Default/AppIcon-Tgdark/g' Telegram/Telegram.plist
perl -pi -e 's/u"AppIcon-Default"_q/u"AppIcon-Tgdark"_q/' Telegram/SourceFiles/platform/mac/specific_mac_p.mm
for check in 'output_name "Telegram"' '^\s+Tgdark$' 'APPICON_NAME AppIcon-Tgdark' 'NAMES "AppIcon-Default '; do
  grep -qE "$check" Telegram/CMakeLists.txt || { echo "build-dmg: CMakeLists.txt changed upstream ($check), update build-dmg.sh" >&2; exit 1; }
done
grep -q 'u"AppIcon-Tgdark"_q' Telegram/SourceFiles/platform/mac/specific_mac_p.mm \
  || { echo "build-dmg: specific_mac_p.mm changed upstream, update build-dmg.sh" >&2; exit 1; }

(cd Telegram && ./configure.sh \
  -D TDESKTOP_API_ID=2040 -D TDESKTOP_API_HASH=b18441a1ff607e10a989891a5462e627 \
  -D DESKTOP_APP_DISABLE_AUTOUPDATE=ON -D DESKTOP_APP_DISABLE_CRASH_REPORTS=ON)

# No Apple Developer ID: ad-hoc sign, and no hardened runtime (it rejects ad-hoc signed libraries).
xcodebuild build -project out/Telegram.xcodeproj -scheme Telegram -configuration Release \
  -destination 'generic/platform=macOS' ARCHS=arm64 ONLY_ACTIVE_ARCH=NO \
  CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= ENABLE_HARDENED_RUNTIME=NO

APP=out/Release/Telegram.app
[ -d "$APP" ] || { echo "build-dmg: $APP not found" >&2; exit 1; }
codesign --verify --deep --strict "$APP"

rm -rf dmg && mkdir dmg && cp -R "$APP" dmg/ && ln -s /Applications dmg/Applications
hdiutil create -volname Telegram -srcfolder dmg -fs HFS+ -format UDZO -ov "Telegram_${V}.dmg"
echo "Done: Telegram_${V}.dmg"
