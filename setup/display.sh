#!/bin/bash
# HUB10: Bildausgabe fix 1920x1080@60 und unsichtbarer Mauszeiger
grep -q 'video=HDMI-A-1' /boot/firmware/cmdline.txt || sudo sed -i '1 s/$/ video=HDMI-A-1:1920x1080@60 video=HDMI-A-2:1920x1080@60/' /boot/firmware/cmdline.txt
python3 - <<'PY'
import os, struct
d=os.path.expanduser('~/.icons/hub10-blank/cursors'); os.makedirs(d,exist_ok=True)
img=struct.pack('<9I',36,0xfffd0002,24,1,1,1,0,0,0)+struct.pack('<I',0)
data=b'Xcur'+struct.pack('<3I',16,0x10000,1)+struct.pack('<3I',0xfffd0002,24,28)+img
open(os.path.join(d,'default'),'wb').write(data)
for n in ['left_ptr','arrow','pointer','hand1','hand2','text','xterm','watch','wait','progress','top_left_arrow','crosshair','move','grab','grabbing','not-allowed','help','context-menu','cell','all-scroll']:
    p=os.path.join(d,n)
    if not os.path.exists(p): os.symlink('default',p)
open(os.path.expanduser('~/.icons/hub10-blank/index.theme'),'w').write('[Icon Theme]\nName=hub10-blank\n')
PY
mkdir -p ~/.config/labwc
touch ~/.config/labwc/environment
grep -q XCURSOR_THEME ~/.config/labwc/environment || printf 'XCURSOR_THEME=hub10-blank\nXCURSOR_SIZE=24\n' >> ~/.config/labwc/environment
# Chromium: keine Uebersetzungs-Leiste, keine Hinweise
sudo mkdir -p /etc/chromium/policies/managed
echo '{"TranslateEnabled":false,"PromotionsEnabled":false,"DefaultNotificationsSetting":2,"PasswordManagerEnabled":false,"AutofillAddressEnabled":false}' | sudo tee /etc/chromium/policies/managed/hub10.json >/dev/null
echo "display ok"
