#!/bin/sh
# copy the live desktop config into this folder
set -e
cd "$(dirname "$0")"
mkdir -p quickshell rofi bin autostart applications
cp -r ~/.config/quickshell/mybar quickshell/
cp ~/.config/rofi/*.rasi rofi/
cp ~/.local/bin/rofi-launch ~/.local/bin/rofi-clip bin/
cp ~/.config/autostart/cliphist-watch*.desktop autostart/
cp ~/.local/share/applications/org.quickshell.mybar.desktop applications/
cp "$HOME/Quickshell/qs -c mybar.sh" autostart/
echo "Copied. Review with: git status"
