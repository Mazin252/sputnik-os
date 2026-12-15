#!/bin/bash
# clipboard.sh: copy and paste between real programs, and the clipboard history. Real key events. Root, in the dev VM.
export YDOTOOL_SOCKET=/tmp/yd; pgrep -x ydotoold >/dev/null || { setsid ydotoold -p /tmp/yd -P 0666 >/dev/null 2>&1 & sleep 1; }
L() { /usr/local/bin/L "$@"; }; hl() { L hyprctl -q eval "$1"; }
combo() { local d= u= k; for k in "$@"; do d="$d $k:1"; u="$k:0 $u"; done; ydotool key $d $u >/dev/null; sleep "${WAIT:-.6}"; }
SUPER=125 SHIFT=42 CTRL=29; C=46 V=47 X=45 A=30 S=31 Z=44 Y=21
type() { ydotool type "$1" >/dev/null; sleep .4; }
fails=0; ok() { echo "  ok    $*"; }; no() { fails=$((fails+1)); echo "  FAIL  $*"; }
list() { L sputnik-ipc clipboard list; }
H=/home/live
close() { hl 'for _, w in ipairs(hl.get_windows()) do hl.dispatch(hl.dsp.window.close({ window = "address:" .. w.address })) end'; sleep .8; pkill -x mousepad; pkill -x thunar; pkill -x xfce4-terminal; sleep .4; }
open() { hl "hl.exec_cmd([[$1]])"; sleep "${2:-2}"; }
L sputnik-ipc desktop close; close; L /usr/lib/sputnik/clip wipe; sleep .3; L systemctl --user restart sputnik-shell; sleep 4
L systemctl --user reset-failed sputnik-shell 2>/dev/null
L sh -c "rm -f ~/a.txt ~/b.txt; mkdir -p ~/Documents/from ~/Documents/to; echo one > ~/Documents/from/report.txt; echo two > ~/Documents/from/notes.txt; : > ~/a.txt; : > ~/b.txt; rm -f ~/Documents/to/*"
pgrep -fa 'wl-paste --watch' >/dev/null && ok "clipboard watcher runs" || no "no watcher"
echo "== a fresh sign-in: no folder yet"; cd /      # (systemd allows 4 starts in 40 s: the counter is reset below)
bad=0; for i in 1 2 3 4 5; do L systemctl --user stop sputnik-shell 2>/dev/null; pkill -x wl-paste; sleep .3; L /usr/lib/sputnik/clip wipe; rmdir /run/user/1000/sputnik-clip 2>/dev/null || { L sh -c 'find "$XDG_RUNTIME_DIR/sputnik-clip" -mindepth 1 -delete; rmdir "$XDG_RUNTIME_DIR/sputnik-clip"'; }
  L systemctl --user reset-failed sputnik-shell 2>/dev/null; L systemctl --user start sputnik-shell 2>/dev/null; sleep 4; L wl-copy "fresh $i"; sleep .8; list | grep -q "fresh $i" || bad=$((bad+1)); done
[ $bad = 0 ] && ok "5 starts from nothing: the history fills each time" || no "empty after $bad of 5 starts"
echo "== text between programs"
open "mousepad $H/a.txt"; type "Hello from the editor"; combo $CTRL $A; combo $CTRL $C; sleep .4
[ "$(L wl-paste -n)" = "Hello from the editor" ] && ok "Ctrl + A, Ctrl + C in the editor" || no "clipboard: $(L wl-paste -n)"
list | grep -q 'text.*Hello from the editor' && ok "it is in the history" || no "history: $(list)"
combo $CTRL $X; combo $CTRL $S; [ ! -s $H/a.txt ] && ok "Ctrl + X, Ctrl + S" || no "cut: $(cat $H/a.txt)"
combo $CTRL $Z; combo $CTRL $S; grep -q Hello $H/a.txt && ok "Ctrl + Z undoes" || no "undo: $(cat $H/a.txt)"
combo $CTRL $Y; combo $CTRL $S; [ ! -s $H/a.txt ] && ok "Ctrl + Y redoes" || no "redo (Ctrl + Y): $(cat $H/a.txt)"
open "xfce4-terminal --disable-server -x sh -c 'cat > $H/b.txt'"; combo $CTRL $SHIFT $V; ydotool key 28:1 28:0 32 >/dev/null; sleep .3; combo $CTRL 32
grep -q 'Hello from the editor' $H/b.txt && ok "Ctrl + Shift + V in the terminal" || no "terminal got: $(cat $H/b.txt)"
open "xfce4-terminal --disable-server -x sh -c 'trap \"echo stopped > $H/b.txt; exit\" INT; while :; do sleep .1; done'"; combo $CTRL $C; sleep .4; grep -q stopped $H/b.txt && ok "Ctrl + C in the terminal still stops a command" || no "Ctrl + C: $(cat $H/b.txt)"
echo "== after the program is closed"
close; open "mousepad $H/a.txt"; type "survives"; combo $CTRL $A; combo $CTRL $C; combo $CTRL $S; close; sleep .6
[ "$(L wl-paste -n)" = "survives" ] && ok "copied text is still there after closing the program" || no "lost: '$(L wl-paste -n 2>&1)'"
echo "== history"
L wl-copy "مرحبا بالعالم"; sleep .4; L wl-copy -- "second line
of text"; sleep .4; L wl-copy "Hello from the editor"; sleep .5
[ "$(list | grep -c 'Hello from the editor')" = 1 ] && list | head -1 | grep -q Hello && ok "the same text again moves up, no duplicate" || no "duplicates"
list | grep -q 'مرحبا' && ok "Arabic text" || no "Arabic text"
L sh -c 'printf secret123 | wl-copy --sensitive'; sleep .5; list | grep -q secret123 && no "a password was kept" || ok "marked as secret: not kept"
L /usr/lib/sputnik/screenshot full; sleep 1.2; list | head -1 | grep -qP '\timage\t' && ok "a screenshot lands in the history: $(list | head -1 | cut -f4)" || no "image: $(list | head -1)"
echo "== pasting from the history"
open "mousepad $H/a.txt"; combo $CTRL $A; combo $SUPER $V; sleep .5; L grim -t jpeg -q 88 /tmp/clip.jpg; type "second"; ydotool key 28:1 28:0 >/dev/null; sleep 1; combo $CTRL $S
grep -q 'of text' $H/a.txt && ok "Super + V, type to search, Enter pastes it" || no "pasted: $(cat $H/a.txt)"
echo "== files"
close; open "thunar $H/Documents/from" 2.5; combo $CTRL $A; combo $CTRL $C; sleep .5; list | head -1 | grep -qP '\tfiles\t' && ok "2 files copied: $(list | head -1 | cut -f4)" || no "files: $(list | head -1)"
close; sleep .5; open "thunar $H/Documents/to" 2.5; combo $CTRL $V; sleep 1; [ -s $H/Documents/to/report.txt ] && [ -s $H/Documents/to/notes.txt ] && ok "pasted into another folder, even after the first window was closed" || no "to: $(ls $H/Documents/to)"
combo $CTRL $A; WAIT=1 combo 111; [ -z "$(ls $H/Documents/to)" ] && ok "Delete moves them to the trash ($(ls $H/.local/share/Trash/files 2>/dev/null | wc -l) there)" || no "Delete: $(ls $H/Documents/to)"
echo "== pin, clear, limits, keeping"
id=$(list | grep 'survives' | cut -f1); L sputnik-ipc clipboard pin "$id"; sleep .5; list | head -1 | grep -q 'pinned.*survives' && ok "pinned entry comes first" || no "pin: $(list | head -2)"
L sputnik-ipc clipboard clear; sleep .6; [ "$(list | wc -l)" = 1 ] && ok "Clear all keeps the pinned entry" || no "after clear: $(list)"
for i in $(seq 1 30); do L wl-copy "entry $i"; sleep .07; done; sleep .8
d=/run/user/1000/sputnik-clip; echo "    $(grep -c . $d/index.tsv) entries, $(find $d -regextype posix-extended -regex '.*/[0-9a-f]{20}' | wc -l) files, $(stat -c '%a %U' $d)"
[ "$(stat -c %a $d)" = 700 ] && [ -z "$(find $d -type f -perm /077)" ] && ok "only the user can read it" || no "permissions"
[ ! -e $H/.local/share/sputnik/clip/index.tsv ] && ok "nothing on the disk by default" || no "found on the disk"
echo; echo "$fails failed"
