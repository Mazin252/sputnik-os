#!/bin/bash
# shortcuts.sh: change a shortcut in the Control Center with the mouse and keyboard; layouts picker; icon style. Root, dev VM, 1920x1080.
export YDOTOOL_SOCKET=/tmp/yd; pgrep -x ydotoold >/dev/null || { setsid ydotoold -p /tmp/yd -P 0666 >/dev/null 2>&1 & sleep 1; }
L() { /usr/local/bin/L "$@"; }; hl() { L hyprctl -q eval "$1"; }
combo() { local d= u= k; for k in "$@"; do d="$d $k:1"; u="$k:0 $u"; done; ydotool key $d $u >/dev/null; sleep .8; }
fails=0; ok() { echo "  ok    $*"; }; no() { fails=$((fails+1)); echo "  FAIL  $*"; }
keys() { L sputnik-ipc keys list | awk -F'\t' -v i="$1" '$1==i{print $2}'; }
panel() { L sputnik-ipc desktop state | grep -o '"panel":"[a-z]*"' | cut -d'"' -f4; }
hl 'for _, w in ipairs(hl.get_windows()) do hl.dispatch(hl.dsp.window.close({ window = "address:" .. w.address })) end'; sleep .8
hl 'Sputnik.places = {}'; hl 'hl.exec_cmd("sputnik-app settings keys")'; sleep 4
# the button of "Clipboard history", the 4th row: found by its place in the window
read -r x y w h <<< "$(L hyprctl activewindow -j | python3 -c "import json,sys; w=json.load(sys.stdin); print(*w['at'],*w['size'])")"
click() { hl "hl.dispatch(hl.dsp.cursor.move({x=$1,y=$2}))"; ydotool mousemove -x 2 -y 0 >/dev/null; ydotool mousemove -x -2 -y 0 >/dev/null; sleep .3; ydotool click 0xC0 >/dev/null; sleep .6; }
click $((x + w - 118)) $((y + 310)); L grim -t jpeg -q 88 /tmp/rec.jpg
combo 29 56 46; sleep 2; [ "$(keys clipboard)" = "CTRL + ALT + C" ] && ok "recorded Ctrl + Alt + C for the clipboard" || no "clipboard is $(keys clipboard)"
sleep 1.6; combo 29 56 46; [ "$(panel)" = clipboard ] && ok "the new shortcut works" || no "new shortcut: panel '$(panel)'"; combo 1
combo 125 47; [ -z "$(panel)" ] && ok "the old one is free" || no "Super + V still opens $(panel)"; L sputnik-ipc desktop close
r=$(L sputnik-ipc keys set clipboard "SUPER + E"); [[ $r == *files* ]] && ok "a shortcut in use is refused ($r)" || no "clash: $r"
L sputnik-ipc keys set clipboard "SUPER + V"; sleep 1.8; combo 125 47; [ "$(panel)" = clipboard ] && ok "back to Super + V" || no "Super + V: '$(panel)'"; combo 1
combo 125 44; combo 5; combo 3; read -r x y w h <<< "$(L hyprctl activewindow -j | python3 -c "import json,sys; w=json.load(sys.stdin); print(*w['at'],*w['size'])")"
read -r MW MH <<< "$(L hyprctl monitors -j | python3 -c "import json,sys; m=json.load(sys.stdin)[0]; print(m['width'],m['height'])")"
[ $((x + w)) -ge $((MW - 12)) ] && [ $((x + w)) -le $MW ] && [ $y -ge 38 ] && [ $h -lt $((MH * 55 / 100)) ] && ok "Super + Z, 4, 2: top right quarter ($x,$y ${w}x$h)" || no "snap layouts: $x,$y ${w}x$h"
echo; echo "$fails failed"
