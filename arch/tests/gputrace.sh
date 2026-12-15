#!/bin/bash
# gputrace.sh OUT: records page-flips and vmwgfx fence life times during scripted actions. Run as root in the VM.
T=/sys/kernel/tracing; U=1000; O=${1:-/tmp/gt.txt}
L() { runuser -u live -- env XDG_RUNTIME_DIR=/run/user/$U WAYLAND_DISPLAY=$(basename $(ls -d /run/user/$U/wayland-? | head -1)) HYPRLAND_INSTANCE_SIGNATURE=$(ls -t /run/user/$U/hypr | head -1) DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$U/bus HOME=/home/live "$@"; }
echo 0 > $T/tracing_on; echo 32768 > $T/buffer_size_kb; echo > $T/set_event
for e in drm:drm_vblank_event_delivered dma_fence:dma_fence_init dma_fence:dma_fence_signaled dma_fence:dma_fence_wait_start dma_fence:dma_fence_wait_end; do echo $e >> $T/set_event; done
echo > $T/trace; echo 1 > $T/tracing_on
a() { local n=$1 d=$2; shift 2; echo "ACT $n" > $T/trace_marker; L "$@" >/dev/null 2>&1; sleep $d; }
E="hyprctl eval"; I=sputnik-ipc
a idle 3 true
for i in 1 2 3; do a launchpad-open 1 $I launchpad toggle; a launchpad-close 1 $I desktop close; done
for i in 1 2; do a quick-open 1 $I quicksettings toggle; a quick-close 1 $I desktop close; done
for i in 1 2; do a overview-open 1 $I overview toggle; a overview-close 1 $I desktop close; done
for i in 1 2; do a term-open 1 $E 'hl.exec_cmd("xfce4-terminal")'; a ws2 1 $E 'hl.dispatch(hl.dsp.focus({ workspace = 2 }))'; a ws1 1 $E 'hl.dispatch(hl.dsp.focus({ workspace = 1 }))'; a term-close 1 $E 'hl.dispatch(hl.dsp.window.close())'; done
a end 0.2 true
echo 0 > $T/tracing_on; cat $T/trace > $O; echo > $T/set_event; wc -l $O
