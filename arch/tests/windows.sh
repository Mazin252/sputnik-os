#!/bin/bash
# windows.sh: 0.7 shortcuts and window states with real key and mouse events. Root, in the dev VM (needs ydotool, python).
export YDOTOOL_SOCKET=/tmp/yd; pgrep -x ydotoold >/dev/null || { setsid ydotoold -p /tmp/yd -P 0666 >/dev/null 2>&1 & sleep 1; }
L() { /usr/local/bin/L "$@"; }
hl() { L hyprctl -q eval "$1"; }
key() { ydotool key "$@" >/dev/null; sleep "${WAIT:-.7}"; }
combo() { local d= u= k; for k in "$@"; do d="$d $k:1"; u="$k:0 $u"; done; key $d $u; }
SUPER=125 SHIFT=42 CTRL=29 ALT=56 TAB=15 LEFT=105 RIGHT=106 UP=103 DOWN=108
nudge() { ydotool mousemove -x 2 -y 0 >/dev/null; ydotool mousemove -x -2 -y 0 >/dev/null; }
to() { hl "hl.dispatch(hl.dsp.cursor.move({x=$1,y=$2}))"; nudge; sleep .15; }
Q() { L hyprctl clients -j | python3 -c "
import json,sys
c=[w for w in json.load(sys.stdin) if w['class'].lower()=='$1']; w=c[-1] if c else None
print(*(w['at']+w['size']+[w['fullscreen'],w['workspace']['name'].replace(' ','_')]) if w else ['none'])"; }
act() { L hyprctl activewindow -j | python3 -c "import json,sys; print(json.load(sys.stdin).get('class','').lower())" 2>/dev/null; }
read -r MW MH <<< "$(L hyprctl monitors -j | python3 -c "import json,sys; m=json.load(sys.stdin)[0]; print(int(m['width']/m['scale']),int(m['height']/m['scale']))")"
read -r RT RB <<< "$(L hyprctl monitors -j | python3 -c "import json,sys; r=json.load(sys.stdin)[0]['reserved']; print(r[1],r[3])")"
fails=0; ok() { echo "  ok    $*"; }; no() { fails=$((fails+1)); echo "  FAIL  $*"; }
near() { local d=$(($1-$2)); [ ${d#-} -le ${3:-3} ]; }
is() { # name class x y w h
  read -r x y w h f ws <<< "$(Q "$2")"; if near "$x" "$3" && near "$y" "$4" && near "$w" "$5" && near "$h" "$6"; then ok "$1 ($x,$y ${w}x$h)"; else no "$1: is $x,$y ${w}x$h full=$f, wanted $3,$4 $5x$6"; fi; }
AX=8 AY=$((RT+8)) AW=$((MW-16)) AH=$((MH-RT-RB-16)); HW=$((AW/2-4)) HH=$((AH/2-4))
for k in 29 56 125 42 58; do ydotool key $k:0 >/dev/null; done
hl 'for _, w in ipairs(hl.get_windows()) do hl.dispatch(hl.dsp.window.close({ window = "address:" .. w.address })) end'; sleep .8
L sputnik-ipc desktop close; pkill -x xfce4-terminal; pkill -x thunar; pkill -x mousepad; sleep .6; hl 'hl.dispatch(hl.dsp.focus({ workspace = 1 }))'
hl 'hl.exec_cmd("env LANG=en_US.UTF-8 xfce4-terminal --disable-server")'; sleep 2.2
T=xfce4-terminal; read -r ox oy ow oh f ws <<< "$(Q $T)"; echo "screen ${MW}x$MH, reserved top $RT bottom $RB; terminal at $ox,$oy ${ow}x$oh"
echo "== snapping with the keyboard"
combo $SUPER $LEFT;  is "Super + Left"  $T $AX $AY $HW $AH
combo $SUPER $RIGHT; is "Super + Right" $T $((AX+AW/2+4)) $AY $HW $AH
combo $SUPER $DOWN;  is "Super + Down restores" $T $ox $oy $ow $oh
combo $SUPER $UP;    read -r x y w h f ws <<< "$(Q $T)"; [ "$f" = 1 ] && [ $y -ge $RT ] && [ $((y+h)) -le $((MH-RB+1)) ] && ok "Super + Up maximises, bar and dock stay visible ($x,$y ${w}x$h)" || no "Super + Up: $x,$y ${w}x$h full=$f"
combo $SUPER $DOWN;  is "Super + Down restores a maximised window" $T $ox $oy $ow $oh
combo $SUPER $DOWN;  read -r x y w h f ws <<< "$(Q $T)"; [ "$ws" = special:minimized ] && ok "Super + Down again minimises" || no "not minimised: $ws"
hl 'for _, w in ipairs(hl.get_windows()) do Sputnik.restore(w.address) end'; sleep .6
combo $SUPER 33; read -r x y w h f ws <<< "$(Q $T)"; [ "$f" = 2 ] && [ "$w" = "$MW" ] && [ "$h" = "$MH" ] && ok "Super + F: true full screen ${w}x$h" || no "Super + F: ${w}x$h full=$f"
combo $SUPER $DOWN; is "Super + Down leaves full screen" $T $ox $oy $ow $oh
combo 87; read -r x y w h f ws <<< "$(Q $T)"; [ "$f" = 2 ] && ok "F11 in the terminal" || no "F11: full=$f"; combo 87; sleep .4; is "F11 again" $T $ox $oy $ow $oh
echo "== dragging to the edges"
drag() { # from x y, to x y
  to $1 $2; ydotool click 0x40 >/dev/null; sleep .2; local i; for i in 1 2 3 4; do ydotool mousemove -x 5 -y 4 >/dev/null; sleep .05; done
  hl "hl.dispatch(hl.dsp.cursor.move({x=$(( ($1+$3)/2 )),y=$(( ($2+$4)/2 ))}))"; nudge; sleep .15; hl "hl.dispatch(hl.dsp.cursor.move({x=$3,y=$4}))"; nudge; sleep .35; [ -n "$5" ] && L grim -t jpeg -q 88 "$5"; ydotool click 0x80 >/dev/null; sleep .8; }
drag $((ox+ow/3)) $((oy+16)) 1 $((MH/2)) /tmp/drag.jpg; is "to the left edge" $T $AX $AY $HW $AH
drag $((AX+HW/3)) $((AY+16)) $((MW/2)) $((MH/2)); read -r x y w h f ws <<< "$(Q $T)"; near $w $ow && near $h $oh && ok "pulled away: old size is back (${w}x$h)" || no "pulled away: ${w}x$h, was ${ow}x$oh"
read -r x y w h f ws <<< "$(Q $T)"; drag $((x+w/3)) $((y+16)) $((MW-1)) 30; is "to the top right corner" $T $((AX+AW/2+4)) $AY $HW $HH
read -r x y w h f ws <<< "$(Q $T)"; drag $((x+w/3)) $((y+16)) $((MW/2)) 0; read -r x y w h f ws <<< "$(Q $T)"; [ "$f" = 1 ] && ok "to the top: maximised" || no "to the top: full=$f $x,$y ${w}x$h"
combo $SUPER $DOWN; hl 'for _, w in ipairs(hl.get_windows()) do Sputnik.unsnap(w) end'; sleep .5
echo "== Alt + Tab"
hl 'hl.exec_cmd("thunar /home/live")'; sleep 2.5; hl 'hl.exec_cmd("mousepad")'; sleep 2; [ "$(act)" = mousepad ] || echo "    (front: $(act))"
combo $ALT $TAB; a=$(act); [[ $a == *thunar* ]] && ok "quick Alt + Tab: the previous window ($a)" || no "Alt + Tab went to $a"
combo $ALT $TAB; a=$(act); [[ $a == *mousepad* ]] && ok "again: back ($a)" || no "second Alt + Tab went to $a"
ydotool key $ALT:1 $TAB:1 $TAB:0 >/dev/null; sleep .4; ydotool key $TAB:1 $TAB:0 >/dev/null; sleep .6; L grim -t jpeg -q 88 /tmp/tab.jpg; ydotool key $ALT:0 >/dev/null; sleep .6; a=$(act); [[ $a == *terminal* ]] && ok "held, Tab twice: third window ($a)" || no "held: $a"
ydotool key $ALT:1 $SHIFT:1 $TAB:1 $TAB:0 $SHIFT:0 >/dev/null; sleep .4; ydotool key $ALT:0 >/dev/null; sleep .6; a=$(act); [[ $a == *thunar* ]] && ok "Alt + Shift + Tab: the last one ($a)" || no "backwards: $a"
layout() { L hyprctl devices -j | python3 -c "import json,sys; print([k['active_keymap'] for k in json.load(sys.stdin)['keyboards'] if k['main']][0])"; }
[[ $(layout) == English* ]] && ok "the keyboard stayed English" || no "Alt + Shift + Tab left the keyboard in $(layout)"
ydotool key $CTRL:1 $ALT:1 $SHIFT:1 $RIGHT:1 $RIGHT:0 $SHIFT:0 $ALT:0 $CTRL:0 >/dev/null; sleep .8; read -r x y w h f ws <<< "$(Q thunar)"; [ "$ws" = 2 ] && [[ $(layout) == English* ]] && ok "Ctrl + Alt + Shift + Right moves the window, keyboard stays English" || no "window on $ws, keyboard $(layout)"
ydotool key $CTRL:1 $ALT:1 $SHIFT:1 $LEFT:1 $LEFT:0 $SHIFT:0 $ALT:0 $CTRL:0 >/dev/null; sleep .8
combo $ALT $SHIFT; [[ $(layout) == Arabic* ]] && ok "Alt + Shift alone still switches to Arabic" || no "Alt + Shift: $(layout)"
combo $SUPER $LEFT; read -r x y w h f ws <<< "$(Q thunar)"; near "$w" $HW && ok "shortcuts work with the Arabic keyboard (snap)" || no "snap with Arabic keyboard: $x,$y ${w}x$h"
combo $SUPER 47; [ "$(L sputnik-ipc desktop state | grep -o '"panel":"[a-z]*"')" = '"panel":"clipboard"' ] && ok "Super + V with the Arabic keyboard" || no "Super + V with the Arabic keyboard"; combo 1; combo $SUPER $DOWN; combo $ALT $SHIFT
echo "== desktop and panels"
combo $SUPER 32; n=$(L hyprctl clients -j | python3 -c "import json,sys; print(sum(w['workspace']['name']=='special:minimized' for w in json.load(sys.stdin)))"); [ "$n" = 3 ] && ok "Super + D hides all 3" || no "Super + D: $n hidden"
combo $SUPER 32; n=$(L hyprctl clients -j | python3 -c "import json,sys; print(sum(w['workspace']['name']=='special:minimized' for w in json.load(sys.stdin)))"); [ "$n" = 0 ] && ok "Super + D brings them back" || no "$n still hidden"
panel() { L sputnik-ipc desktop state | python3 -c "import json,sys; print(json.load(sys.stdin)['panel'])"; }
for p in "47 clipboard" "$TAB overview" "57 search" "30 quicksettings" "49 notifications" "44 snaplayouts"; do set -- $p; combo $SUPER $1; a=$(panel); [ "$a" = "$2" ] && ok "Super + key opens $2" || no "$2: panel is '$a'"; combo 1; [ -z "$(panel)" ] || { no "$2 not closed by Esc"; L sputnik-ipc desktop close; }; done
echo "== programs"
combo $SUPER 18; sleep 1.5; n=$(L hyprctl clients -j | grep -ciE '"class": "thunar"'); [ "$n" -ge 2 ] && ok "Super + E opens Files" || no "Super + E: $n"
combo $ALT 62; m=$(L hyprctl clients -j | grep -ciE '"class": "thunar"'); [ "$m" -lt "$n" ] && ok "Alt + F4 closes it" || no "Alt + F4: $m"
combo $SUPER 23; sleep 3; a=$(act); [[ $a == *settings* ]] && ok "Super + I opens the Control Center" || no "Super + I: $a"; combo $ALT 62
echo; echo "$fails failed"
