#!/bin/bash
# HUB10 Absicherung gegen Haenger: Hardware-Watchdog, bleibendes Log,
# taeglicher Neustart 04:30 und Bild-Waechter (startet Chromium neu,
# wenn sich das Bild 6 Minuten lang nicht veraendert).
set -e
U=$(id -un); UID_=$(id -u)

sudo mkdir -p /var/log/journal /etc/systemd/system.conf.d
sudo systemctl restart systemd-journald
printf '[Manager]\nRuntimeWatchdogSec=15\nRebootWatchdogSec=2min\n' | sudo tee /etc/systemd/system.conf.d/hub10-watchdog.conf >/dev/null
sudo systemctl daemon-reexec

sudo tee /usr/local/bin/hub10-bildcheck.sh >/dev/null <<EOF
#!/bin/bash
export XDG_RUNTIME_DIR=/run/user/$UID_ WAYLAND_DISPLAY=wayland-0
D=/tmp/hub10-bild; mkdir -p \$D
grim -s 0.25 \$D/now.png 2>/dev/null || exit 0
N=\$(md5sum < \$D/now.png); P=\$(cat \$D/prev 2>/dev/null); echo "\$N" > \$D/prev
if [ "\$N" = "\$P" ]; then
  C=\$(( \$(cat \$D/count 2>/dev/null || echo 0) + 1 )); echo \$C > \$D/count
  if [ \$C -ge 2 ]; then
    logger -t hub10 "Bild steht still, Chromium wird neu gestartet"
    echo 0 > \$D/count; pkill -f /usr/lib/chromium/chromium
  fi
else echo 0 > \$D/count; fi
EOF
sudo chmod +x /usr/local/bin/hub10-bildcheck.sh

printf '30 4 * * * root /sbin/reboot\n*/3 * * * * %s /usr/local/bin/hub10-bildcheck.sh\n' "$U" | sudo tee /etc/cron.d/hub10 >/dev/null
sudo chmod 644 /etc/cron.d/hub10
echo "HUB10 Watchdog OK: $(systemctl show -p RuntimeWatchdogUSec)"
