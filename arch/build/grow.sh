#!/bin/bash
# Gives the installed Sputnik OS the unused space of its disk (space that no partition occupies, made in Windows Disk Management).
# No partition is moved, resized or formatted: a new one is made in the empty space and joined to Sputnik's Btrfs file system.
#   grow.sh          asks before it changes anything          grow.sh undo     takes the added space away again
R=$'\e[38;5;203m' G=$'\e[32m' B=$'\e[1m' N=$'\e[0m'
stop() { echo; echo "  ${R}Stopped:${N} $*"; echo; exit 1; }
[ "$(id -u)" -eq 0 ] || exec sudo bash "$(readlink -f "$0")" "$@"
[ -d /run/archiso ] && stop "this is the live session. Start the installed Sputnik first."
for t in sgdisk btrfs partprobe; do command -v $t >/dev/null || stop "the program $t is missing."; done
[ "$(findmnt -no FSTYPE /)" = btrfs ] || stop "Sputnik is not on a Btrfs file system here."
root=$(findmnt -no SOURCE / | sed 's/\[.*//'); disk=/dev/$(lsblk -no PKNAME "$root" | head -1)
[ -b "$disk" ] && [ "$(lsblk -dno TYPE "$disk")" = disk ] || stop "the disk of Sputnik was not recognised."
size() { df -h --output=size,avail / | tail -1 | awk '{print $1" in total, "$2" free"}'; }
echo; echo "  ${R}★${N} ${B}Sputnik OS: more space${N}"; echo
if [ "${1:-}" = undo ]; then
    p=$(lsblk -nrpo NAME,PARTLABEL "$disk" | awk '$2=="sputnik-extra"{print $1}' | tail -1); [ -b "$p" ] || stop "no added space found."
    echo "  $p will be emptied, taken out of Sputnik and deleted. Your files move back first."; read -rp "  Type yes: " a; [ "$a" = yes ] || stop "nothing was changed."
    btrfs device remove "$p" / || stop "there is not enough room to take it out. Nothing was lost."
    n=$(cat "/sys/class/block/${p##*/}/partition"); sgdisk -d "$n" "$disk" >/dev/null && partprobe "$disk"; echo "  ${G}Done.${N} Sputnik: $(size)"; echo; exit 0
fi
sgdisk -v "$disk" 2>/dev/null | grep -q "No problems found" || stop "the partition table of $disk has a problem (sudo sgdisk -v $disk). It was not touched."
s=$(sgdisk -F "$disk" | tail -1); e=$(sgdisk -E "$disk" | tail -1); sec=$(blockdev --getss "$disk")
[[ $s =~ ^[0-9]+$ && $e =~ ^[0-9]+$ ]] || stop "the empty space could not be read."
mb=$(( (e - s + 1) * sec / 1048576 ))
echo "  Disk:         $disk"; echo "  Sputnik now:  $(size)"
[ "$mb" -ge 1024 ] || { echo "  Empty space:  ${mb} MB"; stop "there is no empty space to add. Shrink C: in Windows first."; }
awk -v m=$mb -v b="$B" -v n="$N" 'BEGIN{printf "  Empty space:  %s%.1f GB%s\n\n", b, m/1024, n}'
echo "  Windows and your files are not changed."; read -rp "  Add the empty space to Sputnik? Type yes: " a; [ "$a" = yes ] || stop "nothing was changed."
mkdir -p /var/lib/sputnik; sgdisk --backup="/var/lib/sputnik/partition-table-$(date +%Y%m%d-%H%M%S).bin" "$disk" >/dev/null || stop "the partition table could not be saved first."
before=$(lsblk -nrpo NAME "$disk" | sort)
sgdisk -n "0:$s:$e" -t 0:8300 -c 0:sputnik-extra "$disk" >/dev/null || stop "the new partition could not be made. Nothing else was changed."
partprobe "$disk" 2>/dev/null || partx -u "$disk"; udevadm settle; sleep 1
new=$(comm -13 <(echo "$before") <(lsblk -nrpo NAME "$disk" | sort)); [ "$(echo "$new" | wc -l)" = 1 ] && [ -b "$new" ] || stop "restart the computer and run this again."
[ "$(cat "/sys/class/block/${new##*/}/start")" = $(( s * sec / 512 )) ] || stop "the new partition is not where it should be. It was not used."
# old remains of Windows in that space are normal: -f replaces them, in the new partition only
btrfs device add -f "$new" / || stop "the space could not be joined. The new partition $new is empty and can be deleted."
sync; echo; echo "  ${G}Done.${N} Sputnik: ${B}$(size)${N}"; echo "  A restart is not needed."; echo
