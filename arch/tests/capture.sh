#!/bin/bash
# capture.sh [terminal] [snip] [record]: copy and paste in the terminal, the snipping tool, recording with sound. Real key presses and
# mouse movements. Root, in the dev VM. Needs ydotool.
exec </dev/null; export YDOTOOL_SOCKET=/tmp/yd; pgrep -x ydotoold >/dev/null || { setsid ydotoold -p /tmp/yd -P 0666 >/dev/null 2>&1 & sleep 1; }
L() { /usr/local/bin/L "$@"; }; hl() { L hyprctl -q eval "$1"; }; H=/home/live
fails=0; ok() { echo "  ok    $*"; }; no() { fails=$((fails+1)); echo "  FAIL  $*"; }
combo() { local d= u= k; for k in "$@"; do d="$d $k:1"; u="$k:0 $u"; done; ydotool key $d $u >/dev/null; sleep "${WAIT:-.5}"; }
CTRL=29 SHIFT=42 SUPER=125 ALT=56 C=46 V=47 S=31 R=19 PRINT=99 ESC=1 ENTER=28
at() { hl "hl.dispatch(hl.dsp.cursor.move({x=$1,y=$2}))"; ydotool mousemove -x 1 -y 0 >/dev/null; ydotool mousemove -x -1 -y 0 >/dev/null; sleep .12; }
drag() { at $1 $2; ydotool click 0x40 >/dev/null; sleep .1; at $(( ($1+$3)/2 )) $(( ($2+$4)/2 )); at $3 $4; [ -n "${5:-}" ] && L grim -t jpeg -q 90 "$5"; ydotool click 0x80 >/dev/null; sleep "${WAIT:-1.2}"; }
closeall() { hl 'for _, w in ipairs(hl.get_windows()) do hl.dispatch(hl.dsp.window.close({ window = "address:" .. w.address })) end'; sleep .6; pkill -x xfce4-terminal; sleep .3; }
term() { closeall; hl "hl.exec_cmd([[xfce4-terminal --disable-server -x sh -c '$1']])"; sleep 1.8; }
geo() { L hyprctl clients -j | python3 -c "import json,sys; w=[w for w in json.load(sys.stdin) if w['class']=='$1'][0]; print(*w['at'],*w['size'])"; }
D=$H/Pictures/Screenshots; newest() { ls -t "$D"/*.png 2>/dev/null | head -1; }; dims() { file "$1" | grep -oE '[0-9]+ x [0-9]+'; }
L sputnik-ipc desktop close; [ $# -gt 0 ] || set -- terminal snip record
for part; do case $part in
terminal) echo "== terminal"
    term "cat > $H/p.txt"; L wl-copy "pasted with one key" >/dev/null 2>&1; sleep .3; combo $CTRL $V; combo $ENTER; combo $CTRL 32; grep -qx "pasted with one key" $H/p.txt && ok "Ctrl + V pastes" || no "Ctrl + V: $(cat $H/p.txt)"
    term "cat > $H/p.txt"; combo $CTRL $SHIFT $V; combo $ENTER; combo $CTRL 32; grep -qx "pasted with one key" $H/p.txt && ok "Ctrl + Shift + V still pastes" || no "Ctrl + Shift + V: $(cat $H/p.txt)"
    rm -f $H/p.txt; term "trap \"echo stopped > $H/p.txt; exit\" INT; echo SELECTME; while :; do sleep .1; done"; read -r x y w h <<< "$(geo xfce4-terminal)"
    at $((x+50)) $((y+52)); ydotool click 0xC0 0xC0 >/dev/null; sleep .4; L grim -t jpeg /tmp/term.jpg; combo $CTRL $C
    [ "$(L wl-paste -n)" = SELECTME ] && [ ! -e $H/p.txt ] && ok "Ctrl + C copies the selected text and does not stop the program" || no "copied '$(L wl-paste -n)', $(ls $H/p.txt 2>&1)"
    combo $CTRL $C; sleep .3; grep -q stopped $H/p.txt 2>/dev/null && ok "Ctrl + C without a selection stops the program" || no "not stopped"
    L hyprctl -q switchxkblayout all 1; term "cat > $H/p.txt"; L hyprctl -q switchxkblayout all 1; L wl-copy "with Arabic keys" >/dev/null 2>&1; sleep .3; combo $CTRL $V; combo $ENTER; combo $CTRL 32; grep -qx "with Arabic keys" $H/p.txt && ok "Ctrl + V with the Arabic keyboard" || no "Arabic: $(cat $H/p.txt)"; L hyprctl -q switchxkblayout all 0; closeall ;;
snip) echo "== snipping tool"; rm -f "$D"/Sputnik*.png
    st() { L sputnik-ipc screenshot state; }
    combo $SUPER $SHIFT $S; sleep .7; st | grep -q '"open":true' && ok "Super + Shift + S opens it" || no "$(st)"; L sputnik-ipc screenshot mode rect
    drag 300 300 700 600 /tmp/snip.jpg; f=$(newest); [[ $(dims "$f") =~ ^(399|400|401)\ x\ (299|300|301)$ ]] && ok "rectangle: $(dims "$f")" || no "rectangle: $f $(dims "$f")"
    L wl-paste --list-types | grep -q image/png && [ "$(L wl-paste -t image/png | sha256sum)" = "$(sha256sum < "$f")" ] && ok "the same picture is on the clipboard" || no "clipboard: $(L wl-paste --list-types | head -3)"
    sleep 1; hl 'hl.exec_cmd("xfce4-terminal --disable-server")'; sleep 1.8; read -r x y w h <<< "$(geo xfce4-terminal)"
    combo $PRINT; sleep .7; L sputnik-ipc screenshot mode window; at $((x+w/2)) $((y+h/2)); L grim -t jpeg -q 90 /tmp/snipw.jpg; ydotool click 0xC0 >/dev/null; sleep 1.3; [ "$(newest)" != "$f" ] && [ "$(dims "$(newest)")" = "$w x $h" ] && ok "Print, then a window: $w x $h" || no "window ${w}x$h: $(dims "$(newest)")"; f=$(newest)
    sleep 1; combo $PRINT; sleep .7; L sputnik-ipc screenshot mode screen; at 960 700; ydotool click 0xC0 >/dev/null; sleep 1.5; [ "$(newest)" != "$f" ] && [ "$(dims "$(newest)")" = "1920 x 1080" ] && ok "whole screen" || no "whole: $(dims "$(newest)")"; f=$(newest)
    sleep 1; combo $PRINT; sleep .7; L sputnik-ipc screenshot mode free; at 500 300; ydotool click 0x40 >/dev/null; for p in "800 300" "900 500" "700 700" "450 520"; do at $p; done; L grim -t jpeg -q 90 /tmp/snipf.jpg; ydotool click 0x80 >/dev/null; sleep 1.8
    [ "$(newest)" != "$f" ] && a=$(ffmpeg -v error -i "$(newest)" -vf "crop=1:1:0:0,format=rgba" -f rawvideo - | od -An -tu1 | awk '{print $4}') && [ "$a" = 0 ] && ok "free-form: $(dims "$(newest)"), clear outside the line" || no "free-form: $(newest) $(dims "$(newest)") alpha ${a:-?}"; f=$(newest)
    sleep 1; combo $ALT $PRINT; sleep 1.2; [ "$(newest)" != "$f" ] && [ "$(dims "$(newest)")" = "$w x $h" ] && ok "Alt + Print: the window in front" || no "Alt + Print: $(dims "$(newest)")"; f=$(newest)
    sleep 1; combo $SUPER $PRINT; sleep 1.2; [ "$(newest)" != "$f" ] && [ "$(dims "$(newest)")" = "1920 x 1080" ] && ok "Super + Print: the whole screen" || no "Super + Print: $(dims "$(newest)")"; f=$(newest)
    combo $PRINT; sleep .7; combo $ESC; st | grep -q '"open":false' && [ "$(newest)" = "$f" ] && ok "Esc leaves without a picture" || no "Esc: $(st)"; sleep 4.5; [ -z "$(ls /run/user/1000/sputnik-snip 2>/dev/null)" ] && ok "no still picture of the screen stays behind" || no "left: $(ls /run/user/1000/sputnik-snip)"
    L sputnik-ipc screenshot mode rect; closeall ;;
record) echo "== recording"; rm -f $H/Videos/Sputnik*.mp4; L mkdir -p $H/Videos
    ffmpeg -v error -y -f lavfi -i "sine=frequency=660:duration=14" -ar 48000 -ac 2 /tmp/tone.wav; chmod 644 /tmp/tone.wav
    loud() { ffmpeg -hide_banner -i "$1" -vn -af "bandpass=f=660:w=60,volumedetect" -f null - 2>&1 | sed -n 's/.*mean_volume: \(-*[0-9]*\).*/\1/p'; }
    take() { L pw-play /tmp/tone.wav & sleep .4; combo $SUPER $SHIFT $R; sleep "${2:-4}"; L sputnik-ipc screenshot state | grep -q '"recording":true' || no "it is not recording"; [ -n "${1:-}" ] && L grim -t jpeg -q 90 "$1"; combo $SUPER $SHIFT $R; sleep 1.6; pkill -x pw-play; v=$(ls -t $H/Videos/*.mp4 | head -1); }
    take /tmp/rec.jpg; n=$(loud "$v"); [ "${n:--99}" -gt -35 ] && ok "a program's sound is in the video ($n dB, $(ffprobe -v error -show_entries stream=codec_name,duration -of csv=p=0 "$v" | tr '\n' ' '))" || no "sound: '${n:-none}' $(ffprobe -v error -show_entries stream=codec_name -of csv=p=0 "$v" | tr '\n' ' ')"
    # a clip that flashes and beeps at the same moment, once a second: how far are the two apart in the recording?
    # Through an output without delay: players hold the picture back by the delay of the sound card (150 ms and more in a VM).
    out=$(L pactl get-default-sink); quick=$(L pactl load-module module-null-sink sink_name=quick rate=48000); L pactl set-default-sink quick; sleep .5
    ffmpeg -v error -y -f lavfi -i "color=black:s=640x360:r=60:d=9,geq=lum='if(lt(mod(T,1),0.1),235,16)':cb=128:cr=128" -f lavfi -i "aevalsrc='if(lt(mod(t,1),0.1),0.5*sin(2*PI*1000*t),0)':s=48000:d=9" -c:v libx264 -preset ultrafast -pix_fmt yuv420p -c:a aac /tmp/sync.mp4; chmod 644 /tmp/sync.mp4
    L setsid mpv --fs --no-osc --osd-level=0 --vo=wlshm --ao=pulse --loop /tmp/sync.mp4 >/dev/null 2>&1 & sleep 3; combo $SUPER $SHIFT $R; sleep 5.5; combo $SUPER $SHIFT $R; sleep 1.6; pkill -x mpv; L pactl set-default-sink "$out"; L pactl unload-module "$quick"; v2=$(ls -t $H/Videos/*.mp4 | head -1)
    a=$(ffmpeg -hide_banner -i "$v2" -vn -af silencedetect=n=-30dB:d=0.4 -f null - 2>&1 | sed -n 's/.*silence_end: \([0-9.]*\).*/\1/p'); b=$(ffmpeg -hide_banner -i "$v2" -an -vf "scale=64:36,blackdetect=d=0.4:pix_th=0.3" -f null - 2>&1 | sed -n 's/.*black_end:\([0-9.]*\).*/\1/p')
    d=$(python3 - "$a" "$b" <<'Y'
import sys, statistics
a, b = ([float(x) for x in t.split()] for t in sys.argv[1:3]); d = [min((y - x for x in a), key=abs) for y in b[:-1]] if a else []
print(round(1000 * statistics.median(d)) if d else 'none')
Y
); [ "$d" != none ] && [ "${d#-}" -le 120 ] && ok "picture and sound are $d ms apart" || no "picture and sound are $d ms apart (sound: $(echo $a); picture: $(echo $b)) $(ffprobe -v error -show_entries stream=codec_name,start_time,duration -of csv=p=0 "$v2" | tr '\n' ' ')"
    ffmpeg -v error -i "$v" -f null - 2>/tmp/e; [ ! -s /tmp/e ] && ok "the video plays from start to end" || no "$(head -3 /tmp/e)"
    [ -z "$(L pactl list short modules | grep sputnik_rec)$(pgrep -x pw-loopback)" ] && ok "nothing of the mixer is left" || no "left: $(L pactl list short modules | grep sputnik_rec) $(pgrep -a pw-loopback)"
    [ "$(L pactl get-default-sink)" != "" ] && ! L pactl get-default-sink | grep -q sputnik_rec && ok "the speakers are still the chosen output" || no "default: $(L pactl get-default-sink)" ;;
esac; done
echo; echo "$fails failed"
