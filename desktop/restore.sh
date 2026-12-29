#!/bin/bash
# put the saved desktop config back into place
set -euo pipefail
cd "$(dirname "$0")"

# keep a copy of anything that is about to be replaced
old="$HOME/desktop-before-restore-$(date +%Y%m%d-%H%M%S)"
for d in "$HOME/.config/quickshell/mybar" "$HOME/.config/rofi"; do
    if [[ -d "$d" ]]; then mkdir -p "$old"; cp -r "$d" "$old/"; fi
done

mkdir -p ~/.config/quickshell/mybar ~/.config/rofi ~/.config/autostart \
         ~/.local/bin ~/.local/share/applications
cp -r quickshell/mybar/. ~/.config/quickshell/mybar/
cp rofi/*.rasi ~/.config/rofi/
install -m 755 bin/rofi-launch bin/rofi-clip ~/.local/bin/
cp autostart/*.desktop ~/.config/autostart/
cp applications/*.desktop ~/.local/share/applications/

# start the bar at login (-n: never start a second copy)
cat > ~/.config/autostart/quickshell-mybar.desktop <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Quickshell mybar
Exec=qs -n -c mybar -d
DESKTOP

if command -v kbuildsycoca6 >/dev/null; then kbuildsycoca6 >/dev/null 2>&1 || true; fi

echo "Desktop config restored. Log out and in to start it."
echo "Still to do by hand: remove the Plasma panel, pick your Kvantum theme,"
echo "and set the shortcuts to $HOME/.local/bin/rofi-launch (add 'clip' for Meta+V)."
