#!/bin/bash
# bridge.sh: 0.6.1 checks with real input (ydotool), as root in a dev VM: the terminal's title bar (drag, resize, minimise),
# app minimise buttons (Files), English terminal in an Arabic session, Alt + Shift keyboard switch.
# Screenshots go to /tmp/bridge-*.png. Needs ydotool (pacman -S ydotool in the dev VM).
export YDOTOOL_SOCKET=/tmp/yd
pgrep -x ydotoold >/dev/null || { ydotoold -p /tmp/yd -P 0666 >/dev/null 2>&1 & sleep 1; }
L() { runuser -u live -- env XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=$(basename "$(ls -d /run/user/1000/wayland-? | head -1)") \
      HYPRLAND_INSTANCE_SIGNATURE=$(ls -t /run/user/1000/hypr | head -1) DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus HOME=/home/live "$@"; }
hl() { L hyprctl -q eval "$1"; }
nudge() { ydotool mousemove -x 2 -y 0 >/dev/null; ydotool mousemove -x -2 -y 0 >/dev/null; }
click() { hl "hl.dispatch(hl.dsp.cursor.move({x=$1,y=$2}))"; nudge; sleep .3; ydotool click 0xC0 >/dev/null; sleep 1; }
# GTK starts a move or resize only after the pointer passes a threshold: drag in small steps
drag() { hl "hl.dispatch(hl.dsp.cursor.move({x=$1,y=$2}))"; nudge; sleep .4; ydotool click 0x40 >/dev/null; sleep .25
         for i in $(seq 1 20); do ydotool mousemove -x 6 -y 3 >/dev/null; sleep .04; done; sleep .3; ydotool click 0x80 >/dev/null; sleep .8; }
shot() { L grim "/tmp/bridge-$1.png"; }
win() { L hyprctl clients -j | python3 -c "import json,sys; c=[w for w in json.load(sys.stdin) if w['class'].lower()=='$1'.lower()]; w=c[-1] if c else None; print(*(w['at']+w['size']+[w['workspace']['name'], w['pid']]) if w else '')"; }
fails=0; ok() { echo "  ok    $*"; }; no() { fails=$((fails+1)); echo "  FAIL  $*"; }
restore() { hl "for _, w in ipairs(hl.get_windows()) do if w.class == \"$1\" then Sputnik.restore(w.address) end end"; sleep 1; }

wait_win() { for i in $(seq 1 20); do [ -n "$(win "$1")" ] && return 0; sleep .5; done; return 1; }
keymap() { L hyprctl devices -j | python3 -c "import json,sys; print([k['active_keymap'] for k in json.load(sys.stdin)['keyboards'] if k['name']=='ydotoold-virtual-device'][0])"; }
# start clean: no test windows, workspace 1, English keyboard
pkill -x xfce4-terminal; pkill -x thunar; sleep .5
hl 'hl.dispatch(hl.dsp.focus({ workspace = 1 }))'
case "$(keymap)" in Arabic*) ydotool key 56:1 42:1 42:0 56:0 >/dev/null; sleep .5;; esac

echo "== environment"
p=$(pgrep -u live -x quickshell | head -1); tr '\0' '\n' < /proc/$p/environ | grep -q 'LD_PRELOAD=.*libapp-bridge' && ok "shell has the bridge" || no "shell has no bridge"

echo "== terminal (session language Arabic)"
rm -f /tmp/t-locale /tmp/t-pacman
# as the dock and Super + T start it (Apps.qml, sputnik.lua), from an Arabic session
hl 'hl.exec_cmd("env LANG=ar_BH.UTF-8 LANGUAGE=ar:en env LANG=en_US.UTF-8 LANGUAGE=en LC_MESSAGES=en_US.UTF-8 xfce4-terminal -x bash -ic \"locale > /tmp/t-locale; pacman -Q no-such-package > /tmp/t-pacman 2>&1; exec bash\"")'; wait_win xfce4-terminal; sleep 1.5
read -r x y w h ws pid <<< "$(win xfce4-terminal)"
[ -n "$pid" ] && ok "terminal open at $x,$y ${w}x$h" || no "terminal did not open"
t=$(L hyprctl clients -j | python3 -c "import json,sys; print([w['title'] for w in json.load(sys.stdin) if w['class']=='xfce4-terminal'][-1])")
[[ $t == Terminal* ]] && ok "window title is English: $t" || no "window title: $t"
tr '\0' '\n' < /proc/$pid/environ | grep -q libapp-bridge && ok "terminal has the bridge" || no "terminal without bridge"
grep -q '^LANG=en_US.UTF-8' /tmp/t-locale && grep -q 'was not found' /tmp/t-pacman && ok "terminal is English: $(cat /tmp/t-pacman)" || { no "terminal locale"; cat /tmp/t-locale /tmp/t-pacman; }
shot terminal
drag $((x + w / 3)) $((y + 16))
read -r x2 y2 w h ws pid <<< "$(win xfce4-terminal)"; [ "$x2" != "$x" ] && ok "dragging the title bar moves it (by $((x2-x)),$((y2-y)))" || no "title bar drag did nothing"
x=$x2; y=$y2; drag $((x + w + 2)) $((y + h + 2))
read -r x y w2 h2 ws pid <<< "$(win xfce4-terminal)"; [ "$w2" -gt "$w" ] && ok "dragging the corner resizes it (${w}x$h -> ${w2}x$h2)" || no "corner drag did not resize"
shot resized; echo "    minimise button aimed at $((x + w2 - 95)),$((y + 21))"; click $((x + w2 - 95)) $((y + 21))
read -r x y w h ws pid <<< "$(win xfce4-terminal)"; [ "$ws" = "special:minimized" ] && ok "terminal minimise button" || { no "terminal minimise button (workspace $ws)"; L hyprctl clients -j | grep -E '"class"|"name"'; }
restore xfce4-terminal

echo "== keyboard"
L hyprctl devices -j | python3 -c "import json,sys; d=json.load(sys.stdin); [print('   ', k['name'], '|', k['layout'], '|', k['options'], '|', k['active_keymap']) for k in d['keyboards'] if k['main']]"
echo "    before: $(keymap)"; ydotool key 56:1 42:1 42:0 56:0 >/dev/null; sleep .8
[[ $(keymap) == Arabic* ]] && ok "Alt + Shift switches to Arabic" || no "Alt + Shift did not switch"
shot arabic-layout
ydotool key 56:1 42:1 42:0 56:0 >/dev/null; sleep .5
[[ $(keymap) == English* ]] && ok "and back to English" || no "did not switch back"

echo "== Files: minimise button"
hl 'hl.exec_cmd("thunar /home/live")'; wait_win thunar; sleep 1.5   # started by Hyprland, as in the session (it carries LD_PRELOAD)
read -r x y w h ws pid <<< "$(win thunar)"; shot files
click $((x + w - 95)) $((y + 26))
read -r x y w h ws pid <<< "$(win thunar)"; [ "$ws" = "special:minimized" ] && ok "Files minimise button" || no "Files minimise button (workspace $ws)"
restore thunar; pkill -x thunar
echo; echo "$fails failed"; exit $fails
