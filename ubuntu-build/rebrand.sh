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
