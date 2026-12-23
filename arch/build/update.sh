#!/bin/bash
# Updates an installed Sputnik OS (0.6 or later) to the packages that lie next to this script.
# Your files and settings are not touched. A restore point is made first; nothing is changed if a check fails.
cd "$(dirname "$(readlink -f "$0")")" || exit 1
R=$'\e[38;5;203m' G=$'\e[32m' B=$'\e[1m' N=$'\e[0m'
stop() { echo; echo "${R}Stopped:${N} $*"; echo "Nothing was changed."; read -rp "Press Enter to close. " _; exit 1; }
echo; echo "  ${R}★${N} ${B}Sputnik OS update${N}"; echo
[ "$(id -u)" -ne 0 ] || stop "start this as your normal user, without sudo."
[ -d /run/archiso ] && stop "this is the live session. Start the installed Sputnik first."
old=$(pacman -Q sputnik-desktop 2>/dev/null | cut -d' ' -f2) || true; [ -n "$old" ] || stop "Sputnik OS is not installed here."
p=(sputnik-desktop-*.pkg.tar.zst); [ ${#p[@]} = 1 ] && [ -f "${p[0]}" ] || stop "the package is missing, or there is more than one."
echo "  Checking the package"; sha256sum -c --quiet SHA256SUMS || stop "the package is damaged. Copy the folder again."
new=$(pacman -Qp "${p[0]}" 2>/dev/null | cut -d' ' -f2); [ -n "$new" ] || stop "the package cannot be read."
[ "$(vercmp "$new" "$old")" -gt 0 ] || stop "this version ($old) is as new as the package ($new)."
[ "$(df -Pk / | awk 'NR==2{print $4}')" -gt 1048576 ] || stop "less than 1 GB free. Run: sputnik clean"
echo "  Installed: $old"; echo "  New:       $new"; echo
read -rp "  Update now? Type yes: " a; [ "$a" = yes ] || stop "you did not type yes."
# a copy on the Sputnik disk: the administrator cannot always read other drives, and a drive may be unplugged
t=$(mktemp -d /var/tmp/sputnik-update.XXXXXX) && cp ./*.pkg.tar.zst "$t/" || stop "no room for a copy."
echo; echo "  Your password is needed to install."; sudo -v || stop "no administrator rights."
echo "  Making a restore point"; if sudo sputnik-timemachine create "Before the update to $new"; then back=1; else back=; read -rp "  No restore point could be made. Go on without one? Type yes: " a; [ "$a" = yes ] || stop "no restore point."; fi
echo "  Installing. This takes one to two minutes; do not switch the computer off."; echo
sudo pacman -U --needed --noconfirm "$t"/*.pkg.tar.zst; rc=$?
rm -f -- "$t"/*.pkg.tar.zst; rmdir -- "$t"
if [ $rc -ne 0 ]; then echo; echo "  ${R}The update did not finish.${N} The old version is still installed."; read -rp "  Press Enter to close. " _; exit 1; fi
echo; echo "  ${G}Done.${N} Restart the computer to use it."
[ -n "$back" ] && echo "  To go back: Mission Control, Time Machine, then the restore point \"Before the update\"."
while read -rst 0.1 -n 1000 _; do :; done      # keys pressed while it was working are not an answer
echo; read -rp "  Restart now? (yes/no) " a; [ "$a" = yes ] && systemctl reboot
