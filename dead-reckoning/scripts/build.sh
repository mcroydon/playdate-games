#!/usr/bin/env bash
set -euo pipefail

SDK_PATH="${PLAYDATE_SDK_PATH:-$HOME/Developer/PlaydateSDK}"
PDC="$SDK_PATH/bin/pdc"
SIM="$SDK_PATH/bin/Playdate Simulator.app"

if [[ ! -x "$PDC" ]]; then
  echo "Playdate SDK not found at: $SDK_PATH"
  echo "Download & install from https://play.date/dev/ (or export PLAYDATE_SDK_PATH=/path/to/PlaydateSDK)"
  exit 1
fi

mkdir -p Source/fonts
cp "$SDK_PATH/Resources/Fonts/Roobert/Roobert-9-Mono-Condensed.fnt" \
   "$SDK_PATH/Resources/Fonts/Roobert/Roobert-9-Mono-Condensed-table-8-14.png" \
   "$SDK_PATH/Resources/Fonts/Roobert/Roobert-11-Medium.fnt" \
   "$SDK_PATH/Resources/Fonts/Roobert/Roobert-11-Medium-table-22-22.png" \
   "$SDK_PATH/Resources/Fonts/Roobert/Roobert-11-Bold.fnt" \
   "$SDK_PATH/Resources/Fonts/Roobert/Roobert-11-Bold-table-22-22.png" \
   "$SDK_PATH/Resources/Fonts/Roobert/Roobert-20-Medium.fnt" \
   "$SDK_PATH/Resources/Fonts/Roobert/Roobert-20-Medium-table-32-32.png" \
   "$SDK_PATH/Resources/Fonts/Rains/font-rains-1x.fnt" \
   "$SDK_PATH/Resources/Fonts/Rains/font-rains-1x-table-7-7.png" \
   Source/fonts/

"$PDC" Source DeadReckoning.pdx
echo "Compiled DeadReckoning.pdx!"

if [[ "${1:-}" == "--run" ]]; then
  open -a "$SIM" DeadReckoning.pdx
fi
