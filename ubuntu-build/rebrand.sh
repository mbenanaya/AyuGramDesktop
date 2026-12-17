#!/usr/bin/env bash
# Renames the app to "Telegram" in user-visible text. Run on a throwaway checkout (CI), never on your working copy.
# Used by both the Linux .deb and the macOS .dmg workflows; perl -pi works the same on GNU and BSD.
set -euo pipefail
cd "$(dirname "$0")/.."
S=Telegram/SourceFiles

# Skip the other platforms' files; _other holds stubs.
[ "$(uname)" = Darwin ] && skip='_other|win|linux' || skip='_other|win|mac'
files=$(grep -rl 'AyuGram' "$S" | grep -vE "/($skip)/")
perl -pi -e '
  s/"AyuGram /"Telegram /g;
  s/AyuGram Desktop/Telegram Desktop/g;
  s/(u|QString\()"AyuGram"/$1"Telegram"/g;
  s/\.replace\("Telegram", "AyuGram"\)//g;
' $files

# Every tr:: string, built-in and downloaded from AyuGram's CDN.
perl -pi -e 's/return GetInstance\(\)\.getValue\(key\);/return GetInstance().getValue(key).replace(u"AyuGram"_q, u"Telegram"_q);/' \
  "$S/lang/lang_instance.cpp"
grep -q 'u"AyuGram"_q, u"Telegram"_q' "$S/lang/lang_instance.cpp" \
  || { echo "rebrand: Lang::details::Current() changed upstream, update rebrand.sh" >&2; exit 1; }

# Default download folder: ~/Downloads/Telegram (AppName also names the data dir, so don't touch it).
perl -pi -e 's/: AppName\.utf16\(\);/: u"Telegram"_q;/' "$S/core/file_utilities.cpp"
grep -q ': u"Telegram"_q;' "$S/core/file_utilities.cpp" \
  || { echo "rebrand: DefaultDownloadPathFolder() changed upstream, update rebrand.sh" >&2; exit 1; }

# App icons: ubuntu-build/app-icons/<name>.png (1024px) replace AyuGram's picker icons; ids stay, so saved settings keep working.
# macOS .icon bundles reuse the Tgdark recipe: 824px content crop, scale 1.25, fill = the icon's edge colour.
A=Telegram/Resources/art/ayu; M=Telegram/Telegram
while read -r slot bundle name fill; do
  rm -f "$A/$slot/app.svg"; cp "ubuntu-build/app-icons/$name.png" "$A/$slot/app.png"
  perl -pi -e "s#art/ayu/$slot/app\.svg#art/ayu/$slot/app.png#g" Telegram/Resources/qrc/ayu/ayu.qrc
  grep -q "\"art/ayu/$slot/app.png\"" Telegram/Resources/qrc/ayu/ayu.qrc \
    || { echo "rebrand: ayu.qrc has no $slot icon, update rebrand.sh" >&2; exit 1; }
  if [ "$(uname)" = Darwin ]; then
    rm -rf "$M/AppIcon-$bundle.icon" && mkdir -p "$M/AppIcon-$bundle.icon/Assets"
    sips -c 824 824 "$A/$slot/app.png" --out "$M/AppIcon-$bundle.icon/Assets/app.png" >/dev/null
    sed "s/srgb:0.11000,0.11000,0.11000,1.00000/srgb:$fill,1.00000/" "$M/AppIcon-Tgdark.icon/icon.json" > "$M/AppIcon-$bundle.icon/icon.json"
  fi
done <<'ICONS'
default Default glow 0.008,0.052,0.072
alt Alt gradient 0.191,0.191,0.191
discord Discord dark-circle 0.192,0.192,0.192
spotify Spotify mono-dark 0.192,0.192,0.192
extera Extera space 0.145,0.137,0.263
nothing Nothing aurora 0.110,0.196,0.787
bard Bard classic-blue 0.286,0.776,0.988
yaplus Yaplus violet 0.529,0.295,0.899
win95 Win95 mint 0.296,0.899,0.725
chibi Chibi coral 0.899,0.295,0.295
chibi2 Chibi2 paper 0.979,0.959,0.912
ICONS
# 11 new icons + Tgdark fill 12 slots: hide the 13th (Extera2) from the picker.
perl -ni -e 'print unless /^\s*AyuAssets::EXTERA2_ICON,$/' "$S/ayu/ui/components/icon_picker.cpp"
grep -q 'EXTERA2_ICON' "$S/ayu/ui/components/icon_picker.cpp" \
  && { echo "rebrand: icon_picker.cpp changed upstream, update rebrand.sh" >&2; exit 1; }
true
