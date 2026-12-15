#!/bin/bash
# leak.sh [rounds=60] [quiet minutes=10]: does the desktop give its memory back? Root, in a dev VM (tests/as-live-user.sh as /usr/local/bin/L).
# One round uses every panel, a theme, the language, notifications, the calendar, a window, a workspace and the settings window.
# After a warm-up (first third) the memory of the shell, the compositor, the graphics buffers (no process shows those) and the whole
# system must stop growing.
R=${1:-60}; Q=${2:-10}; O=/tmp/leak.tsv; ps_=$(cat /run/user/1000/sputnik-shell.pid); ph=$(pgrep -x Hyprland | head -1)
pss() { awk '/^Pss:/{print int($2/1024); exit}' "/proc/$1/smaps_rollup" 2>/dev/null; }; used() { awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{print int((t-a)/1024)}' /proc/meminfo; }
fds() { ls "/proc/$1/fd" 2>/dev/null | wc -l; }; ipc() { L sputnik-ipc "$@" >/dev/null 2>&1; }; hl() { L hyprctl -q eval "$1"; }
row() { printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "$(date +%s)" "$(pss $ps_)" "$(pss $ph)" "$(used)" "$(fds $ps_)" "$(fds $ph)" "$(awk '/^GPUActive/{print int($2/1024)}' /proc/meminfo)" | tee -a $O; }
printf 'round\ttime\tshell\thyprland\tused\tshell_fds\thypr_fds\tgraphics\n' | tee $O; row 0
th=(red-horizon aurora deep-orbit light-glass lunar-blue)
for ((r=1;r<=R;r++)); do
    for x in launchpad overview search quicksettings notifications wallpapers power; do ipc $x toggle; sleep .45; ipc desktop close; sleep .25; done
    for x in calendar shelf; do ipc desktop panel $x; sleep .4; ipc desktop close; sleep .2; done
    ipc theme set ${th[$((r % 5))]}; L notify-send -a Files "Round $r" "Memory test"; sleep .7
    if ((r % 5 == 0)); then L sputnik language ar >/dev/null; sleep 1; L sputnik language en >/dev/null; sleep 1; fi
    hl 'hl.exec_cmd("xfce4-terminal --disable-server")'; sleep 1.3; hl 'hl.dispatch(hl.dsp.focus({ workspace = 2 }))'; sleep .3; hl 'hl.dispatch(hl.dsp.focus({ workspace = 1 }))'; sleep .3; hl 'hl.dispatch(hl.dsp.window.close())'; sleep .4
    if ((r % 6 == 0)); then hl 'hl.exec_cmd("sputnik-app settings")'; sleep 3; hl 'hl.dispatch(hl.dsp.window.close())'; sleep .6; fi
    if [ -d /run/wifi-lab ]; then ipc wifi join "Sputnik Lab"; sleep .3; ipc wifi cancel; sleep .3; ipc desktop close; fi
    ((r % 5 == 0)) && row $r
done
for ((i=1;i<=Q;i++)); do sleep 60; row "quiet$i"; done
python3 - $O <<'P'
import sys
rows=[l.rstrip("\n").split("\t") for l in open(sys.argv[1])][1:]
act=[r for r in rows if r[0].isdigit() and int(r[0])]; act=act[len(act)//3:]; bad=0
for i,n,lim in ((2,"shell",0.15),(3,"hyprland",0.15),(5,"shell files",0.05),(6,"hyprland files",0.05),(7,"graphics buffers",0.6),(4,"whole system",2.5)):
    x=[int(r[0]) for r in act]; y=[int(r[i] or 0) for r in act]; k=len(x); mx=sum(x)/k; my=sum(y)/k
    s=sum((a-mx)*(b-my) for a,b in zip(x,y))/max(1,sum((a-mx)**2 for a in x)); grow=s*(x[-1]-x[0]); b=abs(s)>lim and s>0; bad+=b
    print(f"  {'FAIL' if b else 'ok  '}  {n}: {y[0]} -> {y[-1]}, trend {s:+.3f} per round ({grow:+.1f} over {x[-1]-x[0]} rounds)")
print(f"  at rest afterwards: shell {rows[-1][2]} MiB, hyprland {rows[-1][3]} MiB, system {rows[-1][4]} MiB"); sys.exit(bad)
P
