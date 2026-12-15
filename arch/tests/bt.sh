#!/bin/bash
# bt.sh: Bluetooth search, pairing with every kind of code, errors, reconnecting, switching off and on. Root, in a dev VM, with
# simulated devices (tests/bt-lab.py running), real key events (ydotool) and tests/as-live-user.sh as /usr/local/bin/L.
export YDOTOOL_SOCKET=/tmp/yd; pgrep -x ydotoold >/dev/null || { ydotoold -p /tmp/yd -P 0666 >/dev/null 2>&1 & sleep 1.5; }
fails=0; ok() { echo "  ok    $*"; }; no() { fails=$((fails+1)); echo "  FAIL  $*     $(st)"; }
t() { if eval "$2"; then ok "$1"; else no "$1"; fi; }
ipc() { L sputnik-ipc "$@"; }; st() { ipc bluetooth state; }
is() { st | python3 -c "import json,sys; s=json.load(sys.stdin); sys.exit(not ($1))"; }
wait_for() { local i; for ((i=0;i<${2:-40};i++)); do is "$1" && return 0; sleep .5; done; return 1; }
key() { ydotool key "$@" >/dev/null; sleep .3; }; enter() { key 28:1 28:0; }; esc() { key 1:1 1:0; }
code() { st | python3 -c "import json,sys; print(json.load(sys.stdin)['code'])"; }; shot() { L grim "/tmp/bt-$1.png"; }
how() { ipc bluetooth list | grep "$1" | cut -f3; }; bonded() { bluetoothctl info "$1" | grep -q "Paired: yes"; }; addr() { echo "C$1:F2:F3:F4:F5:F6"; }
seen() { local i; ipc bluetooth search true; for i in $(seq 30); do ipc bluetooth list | grep -q "$1" && return 0; sleep .5; done; return 1; }
join() { seen "$1"; sleep .5; ipc bluetooth join "$1" >/dev/null; ipc bluetooth search false; sleep .6; }
clean() { ipc bluetooth cancel; ipc desktop close; local d; for d in $(bluetoothctl devices | awk '{print $2}'); do bluetoothctl remove "$d" >/dev/null; done; sleep 1; }
trusted() { bluetoothctl info "$1" | grep -q "Trusted: yes"; }
pid0=$(cat /run/user/1000/sputnik-shell.pid)

echo "== adapter and search"
t "the desktop sees the adapter" 'wait_for "s[\"adapter\"] and s[\"on\"]" 20'; clean
ipc bluetooth search true; t "opening the list starts the search" 'wait_for "s[\"searching\"]" 12'
t "all five devices are found" 'for i in $(seq 30); do [ "$(ipc bluetooth list | grep -c Lab)" = 5 ] && break; sleep .5; done; [ "$(ipc bluetooth list | grep -c Lab)" = 5 ]'
ipc bluetooth search false; t "closing it stops the search" 'wait_for "not s[\"searching\"]" 12'
echo "== pairing"
join "$(addr 0)"; wait_for 's["phase"] in ("allow","connected","paired")' 60; is 's["phase"]=="allow"' && enter; t "headphones: paired and connected" 'wait_for "s[\"phase\"] in (\"connected\",\"paired\",\"\")" 60 && [ "$(how "$(addr 0)")" = connected ]'
t "trusted, so they come back by themselves" 'trusted "$(addr 0)"'; sleep 2; t "the dialog closes after success" 'is "not s[\"dialog\"]"'
join "$(addr 1)"; t "phone: the code is shown" 'wait_for "s[\"phase\"]==\"confirm\" and len(s[\"code\"])==6" 60'; t "and it is the code on the phone" '[ -n "$(code)" ] && [ "$(code)" = "$(cat /run/bt-lab/shown)" ]'; shot confirm
enter; t "phone: paired" 'sleep 3; bonded "$(addr 1)"'; sleep 2
join "$(addr 2)"; t "keyboard: a code to type is shown" 'wait_for "s[\"phase\"]==\"show\" and len(s[\"code\"])==6" 60'; shot show; sleep 6; t "the dialog waits while the code is typed" 'is "s[\"dialog\"] and s[\"phase\"]==\"show\""'
code > /run/bt-lab/typed; t "keyboard: paired" 'wait_for "s[\"phase\"] in (\"connected\",\"paired\",\"\")" 40 && bonded "$(addr 2)"'; sleep 2
join "$(addr 3)"; t "device with a display: asks for its code" 'wait_for "s[\"phase\"]==\"passkey\"" 60'; shot passkey; ydotool type -d 25 "$(cat /run/bt-lab/shown)" >/dev/null; sleep .3; enter; t "device with a display: paired" 'wait_for "s[\"phase\"] in (\"connected\",\"paired\",\"\")" 40 && bonded "$(addr 3)"'; sleep 2
echo "== errors"
join "$(addr 4)"; wait_for 's["phase"] in ("allow","failed")' 60; is 's["phase"]=="allow"' && enter; t "a refusal is explained and the dialog stays" 'wait_for "s[\"phase\"]==\"failed\" and s[\"error\"] and s[\"dialog\"]" 60'; shot refused; esc; sleep .6; t "Escape closes it" 'is "not s[\"dialog\"]"'; ipc desktop close
clean; join "$(addr 2)"; wait_for 's["phase"]=="show"' 60; echo 1 > /run/bt-lab/typed; t "wrong code: explained" 'wait_for "s[\"phase\"]==\"failed\" and s[\"error\"]" 60'; esc; ipc desktop close; sleep 1
join "$(addr 1)"; wait_for 's["phase"]=="confirm"' 60; esc; sleep 2.5; t "cancelled in the middle: not paired, nothing left running" '! bonded "$(addr 1)" && ! pgrep -f "sputnik-bluetooth pair" >/dev/null'; ipc desktop close
echo "== reconnecting"
clean; join "$(addr 0)"; wait_for 's["phase"] in ("allow","connected","paired")' 60; is 's["phase"]=="allow"' && enter; sleep 4; g=0
for i in 1 2 3 4 5; do bluetoothctl disconnect "$(addr 0)" >/dev/null; sleep 1.5; ipc bluetooth join "$(addr 0)" >/dev/null; for k in $(seq 30); do [ "$(how "$(addr 0)")" = connected ] && { g=$((g+1)); break; }; sleep .5; done; done; t "paired device: $g of 5 reconnections without a dialog" '[ $g = 5 ] && is "not s[\"dialog\"]"'
echo "== switching off and on"
bluetoothctl power off >/dev/null; t "off is noticed" 'wait_for "not s[\"on\"]" 12'; bluetoothctl power on >/dev/null; t "on again" 'wait_for "s[\"on\"]" 12'
rfkill block bluetooth; t "hardware switch or airplane mode: off" 'wait_for "not s[\"on\"]" 12'; ipc bluetooth power true; t "switched on from the desktop: unblocked too" 'wait_for "s[\"on\"]" 16'
systemctl restart bluetooth; sleep 4; t "the Bluetooth service restarted: the desktop still has it" 'wait_for "s[\"adapter\"] and s[\"on\"]" 30'
seen "$(addr 1)"; t "and finds devices" 'ipc bluetooth list | grep -q "Lab Phone"'; ipc bluetooth search false
t "the shell never restarted" '[ "$(cat /run/user/1000/sputnik-shell.pid)" = "$pid0" ] && kill -0 $pid0'
clean; echo; echo "$fails failed"; exit $fails
