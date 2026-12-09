#!/usr/bin/env bash
# Renames the app to "Telegram" in user-visible text. Run on a throwaway checkout (CI), never on your working copy.
set -euo pipefail
cd "$(dirname "$0")/.."
S=Telegram/SourceFiles

# Windows/macOS-only files are skipped; this fork builds Linux only.
files=$(grep -rl 'AyuGram' "$S" | grep -vE '/(_other|win|mac)/')
sed -i -E \
  -e 's/"AyuGram /"Telegram /g' \
  -e 's/AyuGram Desktop/Telegram Desktop/g' \
  -e 's/(u|QString\()"AyuGram"/\1"Telegram"/g' \
  -e 's/\.replace\("Telegram", "AyuGram"\)//g' \
  $files

# Every tr:: string, built-in and downloaded from AyuGram's CDN.
sed -i 's/return GetInstance().getValue(key);/return GetInstance().getValue(key).replace(u"AyuGram"_q, u"Telegram"_q);/' \
  "$S/lang/lang_instance.cpp"
grep -q 'u"AyuGram"_q, u"Telegram"_q' "$S/lang/lang_instance.cpp" \
  || { echo "rebrand: Lang::details::Current() changed upstream, update rebrand.sh" >&2; exit 1; }
