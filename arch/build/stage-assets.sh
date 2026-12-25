#!/bin/bash
# Generated and static assets, and the native shim, into the package stage. $1 = source, $2 = stage
set -e
A=$1/assets; R=$2
install -d "$R/usr/share/wallpapers/sputnik" "$R/usr/share/plymouth/themes" "$R/usr/share/icons" "$R/usr/share/fonts/sputnik" "$R/usr/share/sputnik/start" "$R/usr/lib/sputnik"
cp -r "$A/wallpapers/." "$R/usr/share/wallpapers/sputnik/"
cp -r "$A/plymouth/sputnik" "$R/usr/share/plymouth/themes/"
python3 "$A/gen/icons.py" "$R/usr/share/icons/Sputnik"
python3 "$A/gen/sounds.py" "$R/usr/share/sputnik/sounds"
F=$(find /usr/share/fonts -iname 'MaterialSymbolsRounded*.ttf' | head -1)
[ -n "$F" ] || { echo "ttf-material-symbols-variable is missing in the build environment" >&2; exit 1; }
python3 "$A/gen/symbols.py" "$F" "$R/usr/share/sputnik/shell" "$R/usr/share/fonts/sputnik/SputnikSymbols.ttf"
python3 "$A/gen/faces.py" "$F" "$R/usr/share/sputnik/faces"
cp "$A/boot/grub-background.png" "$R/usr/share/sputnik/grub/background.png"
python3 -c "from PIL import Image; import sys; Image.open(sys.argv[1]).resize((1600,900)).save(sys.argv[2], quality=82, progressive=True)" "$A/wallpapers/lunar-lake.jpg" "$R/usr/share/sputnik/start/bg.jpg"
bash "$1/native/build.sh" "$1" "$R"
# fonts: only the weights in use (Noto and IBM Plex are under the SIL Open Font License)
for w in Regular Medium Bold; do install -m644 -t "$R/usr/share/fonts/sputnik" "/usr/share/fonts/noto/NotoSansArabic-$w.ttf"; done
for w in Regular Bold; do install -m644 -t "$R/usr/share/fonts/sputnik" "/usr/share/fonts/noto/NotoSans-$w.ttf"; done
for w in Regular Medium SemiBold; do install -m644 -t "$R/usr/share/fonts/sputnik" "/usr/share/fonts/TTF/IBMPlexSansArabic-$w.ttf"; done
install -d "$R/usr/share/licenses/sputnik-desktop"
for p in noto-fonts ttf-ibm-plex; do for l in /usr/share/licenses/$p/*; do [ -f "$l" ] && install -m644 "$l" "$R/usr/share/licenses/sputnik-desktop/$p-$(basename "$l")"; done; done
# the app store's list
python3 "$A/store/store.py" "$R/usr/share/sputnik/store/apps.json"
# translations
python3 "$1/i18n/make.py" "$R/usr/share/sputnik/shell" "$1/i18n" "$R/usr/share/sputnik/i18n"
