#!/bin/bash
# HUB10: Pi meldet sich per HDMI-CEC (Philips EasyLink / Samsung Anynet+ usw.)
# beim TV als aktive Quelle -> TV schaltet auf den HDMI-Eingang des Pi.
# Laeuft beim Start und alle 5 Minuten.
set -e
command -v cec-ctl >/dev/null || sudo apt-get install -y v4l-utils
sudo tee /usr/local/bin/hub10-cec.sh >/dev/null <<'EOF'
#!/bin/bash
for D in /dev/cec0 /dev/cec1; do
  [ -e "$D" ] || continue
  cec-ctl -d "$D" --playback --osd-name HUB10 >/dev/null 2>&1 || continue
  PA=$(cec-ctl -d "$D" 2>/dev/null | awk '/Physical Address/{print $NF; exit}')
  [ -n "$PA" ] && [ "$PA" != "f.f.f.f" ] || continue
  cec-ctl -d "$D" --to 0 --image-view-on >/dev/null 2>&1
  cec-ctl -d "$D" --to 0 --active-source phys-addr="$PA" >/dev/null 2>&1
  logger -t hub10 "CEC aktive Quelle $PA ($D)"
done
EOF
sudo chmod +x /usr/local/bin/hub10-cec.sh
sudo sed -i '/hub10-cec/d' /etc/cron.d/hub10 2>/dev/null || true
echo "@reboot root sleep 40; /usr/local/bin/hub10-cec.sh" | sudo tee -a /etc/cron.d/hub10 >/dev/null
echo "*/5 * * * * root /usr/local/bin/hub10-cec.sh" | sudo tee -a /etc/cron.d/hub10 >/dev/null
sudo /usr/local/bin/hub10-cec.sh || true
echo "HUB10 CEC OK"; journalctl -t hub10 -n 3 --no-pager | cat
