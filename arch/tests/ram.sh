#!/bin/bash
# ram.sh: where the memory of an idle Sputnik desktop goes. Root, in a dev VM. Proportional set size (PSS) per program,
# so shared libraries are split fairly and the column adds up to what the programs really use.
label=${1:-idle}
echo "== $label  ($(date +%T))"
awk '/MemTotal|MemFree|MemAvailable|^Cached|Shmem:|SReclaimable/ {printf "   %-14s %6d MiB\n", $1, $2/1024}' /proc/meminfo
echo "   used (total - available): $(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{print int((t-a)/1024)}' /proc/meminfo) MiB"
echo "   tmpfs / live overlay:"; df -m -t tmpfs 2>/dev/null | awk 'NR>1 && $3>2 {printf "     %-30s %5d MiB\n", $6, $3}'
echo "   programs by PSS (MiB):"
for p in /proc/[0-9]*; do
    [ -r "$p/smaps_rollup" ] || continue
    pss=$(awk '/^Pss:/{print $2; exit}' "$p/smaps_rollup" 2>/dev/null); [ -n "$pss" ] || continue
    printf '%s %s\n' "$pss" "$(tr '\0' ' ' < "$p/cmdline" | cut -c1-70)"
done | awk '$1 > 0 {n=$2; sub(/^.*\//, "", n); s[n] += $1; c[n]++; t += $1} END {for (k in s) printf "%8.1f  %3d  %s\n", s[k]/1024, c[k], k; printf "%8.1f       ALL PROGRAMS\n", t/1024}' | sort -rn | head -${2:-25}
echo "   systemd units (memory.current):"
for u in $(systemctl list-units --type=service --state=running --no-legend | awk '{print $1}'); do
    m=$(systemctl show -p MemoryCurrent --value "$u" 2>/dev/null); [[ $m =~ ^[0-9]+$ ]] && awk -v m="$m" -v u="$u" 'BEGIN{printf "%8.1f  %s\n", m/1048576, u}'
done | sort -rn | head -12
