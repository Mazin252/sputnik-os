#!/bin/bash
# Records real clips of the running desktop, inside the VM, as the desktop user. Needs wf-recorder, ydotool (socket /tmp/yd).
#   demo.sh OUTDIR [clip...]
O=${1:-/tmp/demo}; shift; mkdir -p "$O"; export YDOTOOL_SOCKET=/tmp/yd
mv_() { hyprctl -q eval "hl.dispatch(hl.dsp.cursor.move({x=$1,y=$2}))"; }
glide() { local x0=$1 y0=$2 x1=$3 y1=$4 n=${5:-40} i; for ((i=0;i<=n;i++)); do mv_ $((x0+(x1-x0)*i/n)) $((y0+(y1-y0)*i/n)); sleep 0.012; done; nudge; }
nudge() { ydotool mousemove -x 1 -y 0 >/dev/null; ydotool mousemove -x -1 -y 0 >/dev/null; }
click() { mv_ $1 $2; nudge; sleep .15; ydotool click ${3:-0xC0} >/dev/null; }
ipc() { sputnik-ipc "$@" >/dev/null 2>&1; }
hl() { hyprctl -q eval "$1"; }
rec() { local n=$1; rm -f "$O/$n.mp4"; wf-recorder --no-dmabuf -r ${FPS:-60} -D -c libx264 -p preset=ultrafast -p crf=24 -f "$O/$n.mp4" >/dev/null 2>&1 & RP=$!; for i in $(seq 40); do [ -s "$O/$n.mp4" ] && break; sleep 0.25; done; sleep ${LEAD:-1.5}; }
stop() { sleep ${1:-0.8}; kill -INT $RP; wait $RP 2>/dev/null; }
clean() { hl 'for _, w in ipairs(hl.get_windows()) do hl.dispatch(hl.dsp.window.close({ window = "address:" .. w.address })) end'; ipc desktop close; sleep 1; hl 'hl.dispatch(hl.dsp.focus({ workspace = 1 }))'; mv_ 960 640; sleep .6; }

open_close() { clean; rec 01-open-close; click 728 1034; sleep 2.6; mv_ 960 700; hl 'hl.dispatch(hl.dsp.window.close())'; sleep 1.3; (cd ~; xfce4-terminal >/dev/null 2>&1 &); sleep 1.6; hl 'hl.dispatch(hl.dsp.window.close())'; stop 1.4; }
minimise()   { clean; (cd ~; thunar >/dev/null 2>&1 &); sleep 3; rec 02-minimise-restore; hl 'Sputnik.minimize()'; sleep 1.4; click 728 1034; sleep 1.6; mv_ 960 700; sleep .4; hl 'hl.dispatch(hl.dsp.window.fullscreen({mode="maximized",action="toggle"}))'; sleep 1.3; hl 'hl.dispatch(hl.dsp.window.fullscreen({mode="maximized",action="toggle"}))'; stop 1.2; }
launcher()   { clean; rec 03-launchpad; click 670 1034; sleep 1.6; ydotool type "fire" >/dev/null; sleep 1.2; ydotool key 1:1 1:0 >/dev/null; sleep .8; ydotool key 1:1 1:0 >/dev/null; stop 1.2; }
dock()       { clean; rec 04-dock-hover; glide 640 1034 1290 1034 70; glide 1290 1034 660 1034 70; glide 660 1034 960 700 20; stop 1; }
quick()      { clean; rec 05-quick-settings; click 1790 17; sleep 1.6; ipc desktop close; sleep .8; click 1852 17; sleep 1.4; ipc desktop close; sleep .7; click 960 17; sleep 1.4; ipc desktop close; stop 1; }
widgets()    { clean; rec 06-widget-editing; ipc desktop edit; sleep 1.4; mv_ 1600 700; nudge; ydotool click 0x40 >/dev/null; for i in $(seq 1 30); do ydotool mousemove -x -16 -y 4 >/dev/null; sleep .02; done; ydotool click 0x80 >/dev/null; sleep 1; ipc desktop reset; sleep 1; ipc desktop edit; stop 1.2; }
notify()     { clean; rec 07-notifications; notify-send -a Files -i org.xfce.thunar "Copy finished" "14 items were copied to Documents"; sleep .7; notify-send -a "Download Station" -i sputnik-downloads "Download finished" "wallpaper.jpg was saved"; sleep 2.2; ipc notifications toggle; sleep 1.4; ipc desktop close; stop .8; }
workspaces() { clean; (cd ~; thunar >/dev/null 2>&1 &); sleep 2.5; hl 'hl.dispatch(hl.dsp.focus({ workspace = 2 }))'; (cd ~; xfce4-terminal >/dev/null 2>&1 &); sleep 1.5; hl 'hl.dispatch(hl.dsp.focus({ workspace = 1 }))'; sleep 1; rec 08-workspaces; for w in 2 1 2 3 1; do hl "hl.dispatch(hl.dsp.focus({ workspace = $w }))"; sleep 1; done; ipc overview toggle; sleep 1.6; ipc desktop close; stop 1; }
themes()     { clean; rec 09-themes-wallpaper; for t in red-horizon aurora deep-orbit light-glass lunar-blue; do ipc theme set $t; sleep 1.9; done; stop .6; }
apps()       { clean; rec 10-apps; (sputnik-app settings >/dev/null 2>&1 &); sleep 3.2; click 520 400; sleep 1.2; (sputnik-app mission performance >/dev/null 2>&1 &); sleep 3.5; stop 1; }
language()   { clean; rec 12-arabic; ipc launchpad toggle; sleep 1.2; ipc desktop close; sleep .6; sputnik language ar >/dev/null; sleep 2; ipc launchpad toggle; sleep 1.6; ipc desktop close; sleep .6; ipc quicksettings toggle; sleep 1.6; ipc desktop close; sleep .6; sputnik language en >/dev/null; stop 1.8; }
control()    { clean; rec 13-control-center; (sputnik-app settings >/dev/null 2>&1 &); sleep 5; (timeout 4 sputnik-app settings language &); sleep 2; (timeout 4 sputnik-app settings boot &); sleep 2; (timeout 4 sputnik-app settings themes &); sleep 2; stop 1; }
lowend()     { clean; rec 14-ultra-lite; sputnik profile ultra >/dev/null; sleep 3; ipc launchpad toggle; sleep 1.2; ipc desktop close; sleep .8; (cd ~; xfce4-terminal >/dev/null 2>&1 &); sleep 1.6; hl 'hl.dispatch(hl.dsp.window.close())'; sleep 1; sputnik profile auto >/dev/null; stop 2; }
download()   { clean; rec 15-download; (sputnik-app downloads "https://geo.mirror.pkgbuild.com/iso/latest/archlinux-bootstrap-x86_64.tar.zst" >/dev/null 2>&1 &); sleep 3.5; click 960 430; ydotool key 28:1 28:0 >/dev/null; sleep 12; stop 1; }
lockit()     { clean; rec 11-lock; ipc lock lock; sleep 2.6; ydotool key 28:1 28:0 >/dev/null; stop 2.4; }
for c in ${@:-open_close minimise launcher dock quick widgets notify workspaces themes apps language control lowend download lockit}; do $c; done; clean
ls -la "$O"
