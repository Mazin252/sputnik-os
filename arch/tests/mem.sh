#!/bin/bash
# mem.sh LABEL [cpu seconds]: one line per measure: memory in use, where it is, and processor use over the next seconds
l=$1; s=${2:-20}
g() { awk -v k="$1:" '$1==k{print int($2/1024)}' /proc/meminfo; }
pss() { local t=0 p x; for p in $(pgrep -f "$1"); do x=$(awk '/^Pss:/{print $2; exit}' /proc/$p/smaps_rollup 2>/dev/null); t=$((t+${x:-0})); done; echo $((t/1024)); }
all=0; for p in /proc/[0-9]*; do x=$(awk '/^Pss:/{print $2; exit}' $p/smaps_rollup 2>/dev/null); all=$((all+${x:-0})); done
read -r _ u n y id w q f _ < /proc/stat; b0=$((u+n+y+q+f)); t0=$((b0+id+w)); sleep $s
read -r _ u n y id w q f _ < /proc/stat; b1=$((u+n+y+q+f)); t1=$((b1+id+w))
cr=$(df -m --output=used /run/archiso/copytoram 2>/dev/null | tail -1 | xargs); cw=$(df -m --output=used /run/archiso/cowspace 2>/dev/null | tail -1 | xargs)
printf '%-26s used=%s avail=%s programs=%s imagecopy=%s livefiles=%s shmem=%s swap=%s zram=%s | firefox=%s spotify=%s shell+apps=%s hyprland=%s | cpu=%s%%\n' "$l" $(($(g MemTotal)-$(g MemAvailable))) $(g MemAvailable) $((all/1024)) "${cr:-0}" "${cw:-0}" $(g Shmem) $(($(g SwapTotal)-$(g SwapFree))) "$(zramctl -bnro TOTAL 2>/dev/null | awk '{s+=$1}END{print int(s/1048576)}')" $(pss /usr/lib/firefox) $(pss 'share/spotify-launcher') $(pss quickshell) $(pss '^Hyprland|/Hyprland') $(awk "BEGIN{printf \"%.1f\", ($b1-$b0)*100/($t1-$t0)}")
