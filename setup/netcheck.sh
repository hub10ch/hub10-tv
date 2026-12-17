#!/bin/bash
# HUB10: Internet-Waechter. Prueft alle 5 Min die Verbindung.
# Nach 10 Min ohne Internet: WLAN neu verbinden. Nach 15 Min: Pi neu starten.
# Kein Neustart in den ersten 20 Min nach dem Hochfahren (keine Neustart-Schleife).
set -e
sudo tee /usr/local/bin/hub10-netcheck.sh >/dev/null <<'EOF'
#!/bin/bash
F=/var/tmp/hub10-netfail
if curl -sfI -m 15 https://hub10ch.github.io/hub10-tv/eingang.json >/dev/null 2>&1 || curl -sfI -m 15 https://www.google.com >/dev/null 2>&1; then
  echo 0 > $F; exit 0
fi
N=$(( $(cat $F 2>/dev/null || echo 0) + 1 )); echo $N > $F
logger -t hub10 "Kein Internet ($N. Pruefung in Folge)"
UP=$(cut -d. -f1 /proc/uptime)
if [ $N -eq 2 ]; then
  logger -t hub10 "WLAN wird neu verbunden"
  nmcli radio wifi off; sleep 5; nmcli radio wifi on
elif [ $N -ge 3 ] && [ "$UP" -gt 1200 ]; then
  logger -t hub10 "Immer noch kein Internet, Neustart"
  echo 0 > $F; /sbin/reboot
fi
EOF
sudo chmod +x /usr/local/bin/hub10-netcheck.sh
echo "*/5 * * * * root /usr/local/bin/hub10-netcheck.sh" | sudo tee /etc/cron.d/hub10-net >/dev/null
sudo chmod 644 /etc/cron.d/hub10-net
# Energiesparen des WLAN ausschalten (haeufige Ursache fuer Abbrueche)
sudo mkdir -p /etc/NetworkManager/conf.d
printf '[connection]\nwifi.powersave = 2\n' | sudo tee /etc/NetworkManager/conf.d/hub10-wifi-powersave.conf >/dev/null
sudo systemctl reload NetworkManager 2>/dev/null || true
sudo /usr/local/bin/hub10-netcheck.sh
echo "HUB10 Netcheck OK"
