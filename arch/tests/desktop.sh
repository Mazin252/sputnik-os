#!/bin/bash
# desktop.sh: 0.7 phase 5 with real key and mouse events: notifications, search, workspaces, launchpad folders, widgets. Root, dev VM, 1920x1080.
cd /; export YDOTOOL_SOCKET=/tmp/yd; pgrep -x ydotoold >/dev/null || { setsid ydotoold -p /tmp/yd -P 0666 >/dev/null 2>&1 & sleep 1; }
L() { /usr/local/bin/L "$@"; }; hl() { L hyprctl -q eval "$1"; }; ipc() { L sputnik-ipc "$@"; }
combo() { local d= u= k; for k in "$@"; do d="$d $k:1"; u="$k:0 $u"; done; ydotool key $d $u >/dev/null; sleep "${WAIT:-.8}"; }
type() { ydotool type "$1" >/dev/null; sleep "${2:-1}"; }
shot() { L grim -t jpeg -q 88 "/tmp/p5-$1.jpg"; }
to() { hl "hl.dispatch(hl.dsp.cursor.move({x=$1,y=$2}))"; ydotool mousemove -x 2 -y 0 >/dev/null; ydotool mousemove -x -2 -y 0 >/dev/null; sleep .15; }
click() { to $1 $2; ydotool click 0xC0 >/dev/null; sleep .7; }
drag() { to $1 $2; ydotool click 0x40 >/dev/null; sleep .2; local i; for i in 1 2 3 4; do ydotool mousemove -x 5 -y 2 >/dev/null; sleep .05; done
  for i in 1 2 3 4 5; do to $(($1+($3-$1)*i/5)) $(($2+($4-$2)*i/5)); done; [ -n "$5" ] && shot "$5"; ydotool click 0x80 >/dev/null; sleep 1; }
S=/home/live/.config/sputnik/settings.json
get() { L python3 -c "import json; d=json.load(open('$S')); print(json.dumps(eval('d'+'''$1''')))" 2>/dev/null; }
put() { L python3 - "$1" <<'X'
import json,sys,os
p=os.path.expanduser("~/.config/sputnik/settings.json"); d=json.load(open(p)); d.update(json.loads(sys.argv[1])); json.dump(d,open(p,"w"),indent=1)
X
sleep 1.2; }
nst() { ipc notify state | python3 -c "import json,sys; d=json.load(sys.stdin); print(eval(sys.argv[1]))" "$1"; }
fails=0; ok() { echo "  ok    $*"; }; no() { fails=$((fails+1)); echo "  FAIL  $*"; }
is() { [ "$2" = "$3" ] && ok "$1 ($2)" || no "$1: is '$2', wanted '$3'"; }
closeall() { hl 'for _, w in ipairs(hl.get_windows()) do hl.dispatch(hl.dsp.window.close({ window = "address:" .. w.address })) end'; sleep .9; }
ipc desktop close; closeall; hl 'hl.dispatch(hl.dsp.focus({ workspace = 1 }))'
put '{"dnd":false,"mutedApps":[],"silentApps":[],"quietFullscreen":true,"notifySound":"orbit","workspaces":4,"workspaceNames":{},"appFolders":[],"appSort":"name","appOrder":[],"widgetsPerWs":false,"wsWidgets":{},"widgetsVersion":0,"widgets":[],"widgetsLocked":false}'
clearn() { ipc notifications toggle; sleep .8; click 1852 79; ipc desktop close; sleep .5; }
echo "== notifications"
clearn; is "cleared" "$(nst "d['history']")" 0
for i in 1 2 3; do L notify-send -a Alpha "Title $i" "Body"; done; L notify-send -a Beta One; L notify-send -a Beta One; sleep .6
is "grouped by program, the double one dropped" "$(nst "d['groups']")" "[['Beta', 1], ['Alpha', 3]]"
sleep 7; hl 'hl.exec_cmd("xfce4-terminal --disable-server")'; sleep 2; combo 125 33; L notify-send -a Alpha Quiet; sleep .5; is "no banner over a full screen program" "$(nst "d['toasts']")" 0
L notify-send -u critical -a Alpha Urgent; sleep .5; is "an urgent one appears all the same" "$(nst "d['toasts']")" 1; combo 125 108; closeall
L timeout 5 pw-play --volume 0.2 /usr/share/sputnik/sounds/orbit.wav && ok "the sound plays" || no "pw-play failed"
ps_play() { for i in $(seq 1 12); do pgrep -x pw-play >/dev/null && return 0; pgrep -x pw-cat >/dev/null && return 0; sleep .05; done; return 1; }
sleep 2; L notify-send -a Gamma Sound & ps_play && ok "a notification makes a sound" || no "no sound started"
put '{"silentApps":["Gamma"]}'; sleep 1; L notify-send -a Gamma Silent & ps_play && no "a silenced program made a sound" || ok "a silenced program makes none"
echo "== search"
L sh -c 'mkdir -p ~/Documents/Rocketplans; echo x > ~/Documents/Rocketplans/zarya-notes.txt'; hl 'hl.exec_cmd("mousepad /home/live/Documents/Rocketplans/zarya-notes.txt")'; sleep 2; type "a"; combo 29 31; combo 29 45 ; closeall; L wl-copy "zarya copied text"; sleep .6
combo 125 57; type zarya 1.6; shot search1; combo 28; sleep 2; c=$(L hyprctl activewindow -j | grep '"title"'); [[ $c == *zarya* ]] && ok "a file is found and opens" || no "opened: $c"; closeall
combo 125 57; type rocketpl 1.6; shot search2; combo 28; sleep 2; c=$(L hyprctl activewindow -j | grep -E '"title"|"class"' | xargs); [[ $c == *hunar* ]] && ok "a folder is found and opens in Files" || no "folder: $c"; closeall
r=$(ipc search recent | head -1); [[ $r == *zarya-notes.txt ]] && ok "recent files: $r" || no "recent files: '$r'"
combo 125 57; sleep .5; shot search4; combo 1; ipc desktop close
combo 125 57; type "12*(3+4)" 1; combo 28; sleep .6; is "a sum, copied" "$(L wl-paste -n)" 84
combo 125 57; type "private" 1.2; shot search3; combo 1; ipc desktop close
echo "== workspaces"
put '{"workspaceNames":{"2":"Two","3":"Three"}}'
hl 'hl.dispatch(hl.dsp.focus({ workspace = 3 }))'; hl 'hl.exec_cmd("xfce4-terminal --disable-server")'; sleep 2; hl 'hl.dispatch(hl.dsp.focus({ workspace = 2 }))'; hl 'hl.exec_cmd("mousepad")'; sleep 2
combo 125 15; sleep .6; shot overview; is "4 workspaces" "$(ipc workspaces count)" 4
ipc workspaces add; sleep 1.6; is "added one" "$(ipc workspaces count)" 5; is "and went there" "$(L hyprctl activeworkspace -j | grep -oE '"id": [0-9]+' | head -1)" '"id": 5'
ipc workspaces remove 2; sleep 1.8; is "removed the second" "$(ipc workspaces count)" 4
wsof() { L hyprctl clients -j | python3 -c "import json,sys; print([w['workspace']['id'] for w in json.load(sys.stdin) if '$1' in w['class'].lower()][0])"; }
is "its window went to the first" "$(wsof mousepad)" 1; is "the third one's window moved up" "$(wsof terminal)" 2; is "and its name" "$(get "['workspaceNames']")" '{"2": "Three"}'
ipc desktop close; closeall; hl 'hl.dispatch(hl.dsp.focus({ workspace = 1 }))'; sleep .6
echo "== launchpad"
combo 125; sleep 1; shot pad0
# 5 x 3 grid inside the panel (860 x 800 at the middle): centres of cells
PX=$(( (1920-860)/2 )); PY=$(( 38 + (1080-38-96-800)/2 )); GX=$((PX+44)); CW=$((772/5)); TOP=$((PY+22+36+4+26+4+17+16+52+18+42+12)); CH=$(( (PY+800-52-TOP)/3 ))
cell() { echo $((GX + CW*($1%5) + CW/2)) $((TOP + CH*($1/5) + CH/2 - 14)); }
read -r ax ay <<< "$(cell 2)"; read -r bx by <<< "$(cell 3)"; drag $ax $ay $bx $by pad1; n=$(get "['appFolders']"); [[ $n == *'"apps"'* ]] && ok "one program dropped on another makes a folder: $(get "['appFolders'][0]['name']") $(get "['appFolders'][0]['apps']")" || no "no folder: $n"
shot pad2; read -r fx fy <<< "$(cell 0)"; click $fx $fy; sleep .5; shot pad3; combo 1; sleep .4; is "Esc closes the folder, not the launchpad" "$(ipc desktop state | grep -o '"panel":"[a-z]*"')" '"panel":"launchpad"'
read -r ax ay <<< "$(cell 4)"; drag $ax $ay $fx $fy; is "a third one goes in" "$(get "['appFolders'][0]['apps'].__len__()")" 3
read -r ax ay <<< "$(cell 6)"; read -r bx by <<< "$(cell 1)"; drag $ax $ay $((bx-CW/2+8)) $by; is "dropped between two: my own order" "$(get "['appSort']")" '"custom"'
combo 1; ipc desktop close
echo "== widgets"
ipc desktop edit; sleep 1; drag 374 200 900 420; v=$(get "['widgets']" | python3 -c "import json,sys; w=[x for x in json.load(sys.stdin) if x['type']=='date'][0]; print(w['x']>500)"); is "a widget moves by dragging" "$v" True
put '{"widgetsLocked":true}'; a=$(get "['widgets']"); drag 145 200 600 700; [ "$a" = "$(get "['widgets']")" ] && ok "locked widgets stay" || no "a locked widget moved"
put '{"widgetsLocked":false,"widgetsPerWs":true}'; hl 'hl.dispatch(hl.dsp.focus({ workspace = 2 }))'; sleep 1; b=$(get "['widgets']"); click 1128 949; sleep .8; [ -n "$(get "['wsWidgets']['2']")" ] && [ "$b" = "$(get "['widgets']")" ] && ok "a widget added on workspace 2 is only there" || no "per workspace: $(get "['wsWidgets']" | cut -c1-80)"
shot widgets; ipc desktop edit; hl 'hl.dispatch(hl.dsp.focus({ workspace = 1 }))'
put '{"widgetsPerWs":false,"wsWidgets":{},"widgetsVersion":0,"widgets":[],"appFolders":[],"appSort":"name","appOrder":[],"workspaceNames":{},"silentApps":[]}'
L sputnik-ipc notify state >/dev/null; echo; echo "$fails failed"
