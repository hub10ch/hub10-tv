#!/bin/bash
# HUB10 TV – richtet einen Raspberry Pi als Anzeige ein.
# Aufruf: curl -sL https://hub10ch.github.io/hub10-tv/setup/kiosk.sh | bash -s <bar|lounge|klasse>
set -e
SCREEN="${1:-bar}"
URL="https://hub10ch.github.io/hub10-tv/${SCREEN}.html"
if ! command -v chromium >/dev/null && ! command -v chromium-browser >/dev/null; then
  echo "Installiere Chromium ..."; sudo apt-get update -qq && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq chromium
fi
BIN="$(command -v chromium || command -v chromium-browser)"
[ -z "$BIN" ] && { echo "Chromium fehlt"; exit 1; }
echo "$SCREEN" > "$HOME/.hub10-screen"
mkdir -p "$HOME/bin"
cat > "$HOME/bin/hub10-kiosk.sh" <<EOK
#!/bin/bash
sleep 8
pkill -f wf-panel-pi; pkill -f pcmanfm
for o in HDMI-A-1 HDMI-A-2; do wlr-randr --output \$o --custom-mode 1920x1080@60Hz 2>/dev/null; done
while true; do
  SCREEN=\$(cat "$HOME/.hub10-screen" 2>/dev/null || echo $SCREEN)
  rm -rf "$HOME/.config/chromium/Singleton"* 2>/dev/null
  sed -i 's/"exited_cleanly":false/"exited_cleanly":true/; s/"exit_type":"[^"]*"/"exit_type":"Normal"/' "$HOME/.config/chromium/Default/Preferences" 2>/dev/null || true
  "$BIN" --kiosk --noerrdialogs --disable-infobars --disable-session-crashed-bubble \\
    --no-first-run --password-store=basic --autoplay-policy=no-user-gesture-required \\
    --check-for-update-interval=31536000 --disable-features=Translate \\
    --overscroll-history-navigation=0 --disable-pinch --ignore-gpu-blocklist --enable-gpu-rasterization \\
    "https://hub10ch.github.io/hub10-tv/\${SCREEN}.html"
  sleep 3
done
EOK
chmod +x "$HOME/bin/hub10-kiosk.sh"
# Autostart (labwc und wayfire)
mkdir -p "$HOME/.config/labwc"
touch "$HOME/.config/labwc/autostart"
grep -q hub10-kiosk "$HOME/.config/labwc/autostart" || echo "$HOME/bin/hub10-kiosk.sh &" >> "$HOME/.config/labwc/autostart"
if [ -f "$HOME/.config/wayfire.ini" ] && ! grep -q hub10-kiosk "$HOME/.config/wayfire.ini"; then
  printf '\n[autostart]\nhub10 = %s/bin/hub10-kiosk.sh\n' "$HOME" >> "$HOME/.config/wayfire.ini"
fi
# Bild 1080p, Mauszeiger unsichtbar
curl -sfL https://hub10ch.github.io/hub10-tv/setup/display.sh | bash || true
# Desktop-Autologin, kein Bildschirmschoner
sudo raspi-config nonint do_boot_behaviour B4 || true
sudo raspi-config nonint do_blanking 1 || true
# Mauszeiger verstecken (Theme ohne sichtbaren Cursor ist nicht noetig: Zeiger an den Rand)
# Watchdog, Log, Neustart 04:30, Bild-Waechter
curl -sfL https://hub10ch.github.io/hub10-tv/setup/watchdog.sh | bash || true
# TV automatisch auf den Pi-Eingang schalten (HDMI-CEC)
curl -sfL https://hub10ch.github.io/hub10-tv/setup/cec.sh | bash || true
# Internet-Waechter (WLAN neu verbinden, notfalls Neustart)
curl -sfL https://hub10ch.github.io/hub10-tv/setup/netcheck.sh | bash || true
echo "HUB10 Kiosk eingerichtet: $SCREEN -> $URL"
echo "Neustart in 5 Sekunden ..."
sleep 5
sudo reboot
