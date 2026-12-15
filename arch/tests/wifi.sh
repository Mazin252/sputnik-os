#!/bin/bash
# wifi.sh: the Wi-Fi password dialog with real key events and real (simulated) access points, as root in a dev VM.
# Guards the bug of 0.6.1: every change in the network list destroyed the password prompt while people were typing.
# Needs tests/wifi-lab.sh next to it, tests/as-live-user.sh as /usr/local/bin/L, and: pacman -S hostapd dnsmasq iw ydotool
export YDOTOOL_SOCKET=/tmp/yd; here=$(cd "$(dirname "$0")" && pwd); lab() { bash "$here/wifi-lab.sh" "$@" >/dev/null 2>&1; }
pgrep -x ydotoold >/dev/null || { ydotoold -p /tmp/yd -P 0666 >/dev/null 2>&1 & sleep 1.5; }
[ -d /run/wifi-lab ] || lab start
W=$(cat /run/wifi-lab/client); fails=0
ok() { echo "  ok    $*"; }; no() { fails=$((fails+1)); echo "  FAIL  $*     $(st)"; }
t() { if eval "$2"; then ok "$1"; else no "$1"; fi; }
ipc() { L sputnik-ipc "$@"; }; st() { ipc wifi state; }
is() { st | python3 -c "import json,sys; s=json.load(sys.stdin); sys.exit(not ($1))"; }
wait_for() { local i; for ((i=0;i<${2:-40};i++)); do is "$1" && return 0; sleep .5; done; return 1; }
type_() { ydotool type -d 25 "$1" >/dev/null; sleep .3; }; key() { ydotool key "$@" >/dev/null; sleep .3; }
enter() { key 28:1 28:0; }; esc() { key 1:1 1:0; }; all() { key 29:1 30:1 30:0 29:0; }
hl() { L hyprctl -q eval "$1"; }
click() { hl "hl.dispatch(hl.dsp.cursor.move({x=$1,y=$2}))"; ydotool mousemove -x 2 -y 0 >/dev/null; ydotool mousemove -x -2 -y 0 >/dev/null; sleep .2; ydotool click 0xC0 >/dev/null; sleep .5; }
shot() { L grim "/tmp/wifi-$1.png"; }
storm() { lab signal 1 -78; lab hide 3; nmcli device wifi rescan ifname "$W" 2>/dev/null; sleep 5; lab signal 1 -45; lab show 3; nmcli device wifi rescan ifname "$W" 2>/dev/null; sleep 5; }     # the list really changes: strength, order, length
forget() { local c; nmcli -t -f UUID,TYPE connection show | grep wireless | cut -d: -f1 | while read -r c; do nmcli connection delete "$c" >/dev/null; done; sleep 1; }
seen() { local i; ipc wifi scan true; for i in $(seq 20); do nmcli -t -f SSID device wifi list ifname "$W" --rescan no | grep -qx "$1" && [ "$(ipc wifi join "$1")" = ok ] && { ipc wifi scan false; return 0; }; nmcli device wifi rescan ifname "$W" 2>/dev/null; sleep 1.5; done; return 1; }
join() { seen "$1"; sleep .8; }
fresh() { ipc wifi cancel >/dev/null; ipc desktop close >/dev/null; nmcli device disconnect "$W" >/dev/null 2>&1; forget; }
pid0=$(cat /run/user/1000/sputnik-shell.pid); since=$(date '+%F %T'); L rm -f /tmp/wifi-typed
PW="correct horse"; WH=$(L hyprctl monitors -j | python3 -c "import json,sys; m=json.load(sys.stdin)[0]; print(m['width'],m['height'])"); read -r SW SH <<< "$WH"

echo "== typing while the list changes"
fresh; join "Sputnik Lab"; t "a secured network opens the dialog" 'is "s[\"dialog\"] and s[\"phase\"]==\"ask\""'
type_ "corr"; storm; t "still open after the scan changed strength, order and length" 'is "s[\"dialog\"]"'; shot typing
type_ "ect "; L notify-send Test "A notification"; sleep 1; lab hide 1; nmcli device wifi rescan ifname "$W" 2>/dev/null; sleep 6; t "still open when the network itself vanishes" 'is "s[\"dialog\"]"'
lab show 1; type_ "ho"; storm; type_ "rse"; for i in $(seq 12); do nmcli -t -f SSID device wifi list ifname "$W" --rescan auto | grep -qx "Sputnik Lab" && break; sleep 1; done
enter; t "every character typed over 25 s was kept: connected" 'wait_for "s[\"connected\"]==\"Sputnik Lab\""'; sleep 2; t "the dialog closes by itself after success" 'is "not s[\"dialog\"]"'
u=$(nmcli -t -f UUID,TYPE connection show --active | grep wireless | cut -d: -f1); t "it really has an address" 'ip -4 addr show "$W" | grep -q 10.77.1.'

echo "== focus"
fresh; join "Sputnik Lab"; type_ "correct"; click $((SW/2)) $((SH-200)); click 40 $((SH/2)); t "clicking elsewhere does not close it" 'is "s[\"dialog\"]"'
ipc quicksettings toggle; sleep 1; ipc desktop close; sleep .8; ipc launchpad toggle; sleep 1; ipc desktop close; sleep .8; t "other panels opened and closed, still open" 'is "s[\"dialog\"]"'
hl 'hl.exec_cmd("xfce4-terminal")'; sleep 2.5; t "a new window does not close it" 'is "s[\"dialog\"]"'
type_ " horse"; enter; t "and the keyboard still writes into it: connected" 'wait_for "s[\"connected\"]==\"Sputnik Lab\""'; pkill -x xfce4-terminal; sleep 1.5

echo "== wrong passwords"
fresh; join "Sputnik Lab"; type_ "abc"; enter; sleep .5; t "too short is not sent" 'is "s[\"phase\"]==\"ask\""'; all
type_ "wrong password"; enter; sleep .7; t "progress is shown" 'is "s[\"phase\"]==\"connecting\" and s[\"step\"]>=1"'; shot progress
t "wrong password: a clear error, dialog stays" 'wait_for "s[\"phase\"]==\"failed\"" 100 && is "s[\"dialog\"] and \"password\" in s[\"error\"]"'; shot wrong
type_ "x"; enter; t "second wrong attempt fails the same way" 'sleep 1; wait_for "s[\"phase\"]==\"failed\"" 100 && is "s[\"dialog\"] and \"password\" in s[\"error\"]"'
all; type_ "$PW"; enter; t "corrected in the same dialog: connected" 'wait_for "s[\"connected\"]==\"Sputnik Lab\"" 60'; sleep 1.5
t "exactly one saved entry for it" '[ "$(nmcli -t -f NAME,TYPE connection show | grep -c wireless)" = 1 ]'

echo "== repeated connections"
g=0; for i in $(seq ${ROUNDS:-8}); do nmcli device disconnect "$W" >/dev/null; sleep 1.2; join "Sputnik Lab"; wait_for "s[\"connected\"]==\"Sputnik Lab\"" 40 && is 'not s["dialog"]' && g=$((g+1)); done
t "saved network: $g of ${ROUNDS:-8} reconnections, no password asked" '[ $g = ${ROUNDS:-8} ]'
lab deauth 1; sleep 1; t "thrown out by the access point: it comes back, no dialog pops up" 'sleep 6; wait_for "s[\"connected\"]==\"Sputnik Lab\"" 60 && is "not s[\"dialog\"]"'
u=$(nmcli -t -f UUID,TYPE connection show | grep wireless | cut -d: -f1); nmcli device disconnect "$W" >/dev/null; nmcli connection modify "$u" wifi-sec.psk "old password"; sleep 1
join "Sputnik Lab"; t "saved password no longer right: the dialog asks" 'wait_for "s[\"phase\"]==\"failed\" and s[\"dialog\"]" 100'; type_ "$PW"; enter; t "the new one replaces it" 'wait_for "s[\"connected\"]==\"Sputnik Lab\"" 60'; sleep 1.5
nmcli device disconnect "$W" >/dev/null; sleep 1; join "Sputnik Lab"; t "and it was saved" 'wait_for "s[\"connected\"]==\"Sputnik Lab\"" 40'

echo "== cancel, other kinds of network, no answer"
fresh; join "Sputnik Lab"; type_ "correct"; esc; sleep .6; t "Escape is Cancel" 'is "not s[\"dialog\"]"'; ipc desktop close
join "Sputnik Lab"; type_ "wrong password"; enter; sleep .4; esc; sleep 3; t "cancelled while connecting: nothing is left behind" 'is "not s[\"dialog\"]" && ! nmcli -t -f TYPE connection show | grep -q wireless'; ipc desktop close
join "Cafe Orbit"; t "open network: connected, no dialog" 'wait_for "s[\"connected\"]==\"Cafe Orbit\"" 40 && is "not s[\"dialog\"]"'
fresh; join "Sputnik Lab 3"; type_ "$PW"; enter; t "WPA3" 'wait_for "s[\"connected\"]==\"Sputnik Lab 3\"" 60'; sleep 1.5
fresh; join "Sputnik Lab 3"; type_ "nonsense"; enter; t "WPA3, wrong password" 'wait_for "s[\"phase\"]==\"failed\"" 120 && is "s[\"dialog\"]"'; shot sae-wrong
fresh; kill "$(cat /run/wifi-lab/d1.pid)"; join "Sputnik Lab"; type_ "$PW"; enter; t "no address: says the password is right" 'wait_for "s[\"phase\"]==\"failed\"" 180 && is "\"address\" in s[\"error\"]"'; shot no-address
ip netns exec ap dnsmasq -i wlan1 --bind-interfaces --except-interface=lo -p 0 --dhcp-range=10.77.1.10,10.77.1.90,1h -x /run/wifi-lab/d1.pid -l /run/wifi-lab/l1; enter; t "retry without typing again" 'wait_for "s[\"connected\"]==\"Sputnik Lab\"" 80'; sleep 1.5

echo "== secrets"
f=$(grep -l "Sputnik Lab" /etc/NetworkManager/system-connections/* /run/NetworkManager/system-connections/* 2>/dev/null | head -1)
t "only root can read what NetworkManager saved" '[ -n "$f" ] && [ "$(stat -c %a%U "$f")" = 600root ]'
t "no password in the system log" '! journalctl --since "$since" --no-pager | grep -vE "ydotool|sudo" | grep -qE "correct horse|wrong password"'
t "no password in the files of the desktop" '! grep -rqsE "correct horse" /home/live/.config /home/live/.local/state /home/live/.cache/sputnik /run/user/1000/quickshell'
t "the shell never restarted" '[ "$(cat /run/user/1000/sputnik-shell.pid)" = "$pid0" ] && kill -0 $pid0'
fresh; echo; echo "$fails failed"; exit $fails
