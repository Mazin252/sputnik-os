#!/bin/bash
# typing.sh: does the keyboard still reach the window after everyday actions? Real key events (uinput). Root, in the VM.
export YDOTOOL_SOCKET=/tmp/yd; U=1000
L() { /usr/local/bin/L "$@"; }
hl() { L hyprctl -q eval "$1"; }
ipc() { L sputnik-ipc "$@" >/dev/null 2>&1; }
nudge() { ydotool mousemove -x 2 -y 0 >/dev/null; ydotool mousemove -x -2 -y 0 >/dev/null; }
click() { hl "hl.dispatch(hl.dsp.cursor.move({x=$1,y=$2}))"; nudge; sleep .2; ydotool click ${3:-0xC0} >/dev/null; sleep .35; }
keys() { ydotool key "$@" >/dev/null; sleep .3; }
W=$(L hyprctl monitors -j | grep -oE '"width": [0-9]+' | head -1 | grep -oE '[0-9]+'); H=$(L hyprctl monitors -j | grep -oE '"height": [0-9]+' | head -1 | grep -oE '[0-9]+')
fails=0
check() { # name : type a word, see whether the terminal got it
  local w="t$RANDOM"; ydotool type "$w" >/dev/null; ydotool key 28:1 28:0 >/dev/null; sleep .5
  if grep -q "$w" /home/live/typed; then echo "  ok    $1"; else fails=$((fails+1)); echo "  FAIL  $1     focused: $(L hyprctl activewindow -j | grep -E '"class"' | xargs)  last: $(tail -n 1 /home/live/typed)"; fi; }
fresh() { hl 'for _, w in ipairs(hl.get_windows()) do hl.dispatch(hl.dsp.window.close({ window = "address:" .. w.address })) end'; sleep .8; hl 'hl.dispatch(hl.dsp.focus({ workspace = 1 }))'; hl "hl.dispatch(hl.dsp.cursor.move({x=$((W/2)),y=$((H/2))}))"; nudge; sleep .4; }
printf '#!/bin/sh\nwhile read -r x; do echo "$x" >> /home/live/typed; done\n' > /usr/local/bin/typetest; chmod 755 /usr/local/bin/typetest; rm -f /tmp/typed; L sh -c ': > /home/live/typed'
term() { hl 'hl.exec_cmd("xfce4-terminal --disable-server -x typetest")'; sleep 1.6; }
for k in 29 56 125 42 58; do ydotool key $k:0 >/dev/null; done; ipc desktop close; sleep .5
fresh; term; check "terminal just opened"
click $((W/2)) $((H/2)); check "after clicking in it"
ipc launchpad toggle; sleep .8; keys 1:1 1:0; sleep .5; check "launchpad opened, closed with Esc"
ipc launchpad toggle; sleep .8; click 30 $((H/2)); check "launchpad closed by clicking beside it"
ipc quicksettings toggle; sleep .8; click $((W/2)) $((H/2)); check "quick settings closed by clicking the window"
ipc quicksettings toggle; sleep .8; ipc quicksettings toggle; sleep .6; check "quick settings toggled twice"
ipc search toggle; sleep .8; keys 1:1 1:0; sleep .4; check "search closed with Esc"
ipc calendar toggle; ipc desktop panel calendar; sleep .8; ipc desktop close; sleep .5; check "calendar closed"
ipc overview toggle; sleep .9; keys 1:1 1:0; sleep .5; check "workspace overview closed"
ipc power toggle; sleep .8; keys 1:1 1:0; sleep .5; check "power menu closed"
L notify-send Test Body; sleep 1.2; check "while a notification shows"
click $((W/2)) $((H-10)) 0xC1; sleep .8; keys 1:1 1:0; ipc desktop close; sleep .5; check "right click on the dock, menu closed"
click $((W/2)) 60 0xC1; sleep .6; keys 1:1 1:0; ipc desktop close; sleep .5; check "desktop menu opened and closed (no click back)"
click $((W/2)) 60; sleep .4; click $((W/2)) $((H/2)); check "clicked the desktop, then the window"
click $((W/2)) 60; sleep .6; check "clicked the desktop, did not click back"
hl 'hl.dispatch(hl.dsp.focus({ workspace = 2 }))'; sleep .7; hl 'hl.dispatch(hl.dsp.focus({ workspace = 1 }))'; sleep .7; check "went to workspace 2 and back"
hl 'Sputnik.minimize()'; sleep .6; a=$(L hyprctl clients -j | grep -oE '"address": "0x[0-9a-f]+"' | head -1 | grep -oE '0x[0-9a-f]+'); hl "Sputnik.restore(\"$a\")"; sleep .8; check "minimised and restored"
hl 'hl.exec_cmd("mousepad")'; sleep 2.2; hl 'hl.dispatch(hl.dsp.window.close())'; sleep .8; check "another window opened and closed"
hl 'hl.exec_cmd("sputnik-app settings")'; sleep 4; hl 'hl.dispatch(hl.dsp.window.close())'; sleep 1; check "Control Center opened and closed"
keys 125:1 125:0; sleep .9; keys 125:1 125:0; sleep .6; check "Super key pressed twice (launchpad)"
fresh; term; term; hl 'hl.dispatch(hl.dsp.window.close())'; sleep .9; check "two terminals, one closed"
echo; echo "$fails failed"
