#!/bin/bash
# Compiles the native parts into the package stage. $1 = source (arch/), $2 = stage
set -e
N=$1/native; R=$2
install -d "$R/usr/lib/sputnik" "$R/usr/lib/qt6/qml/Sputnik/Native"
gcc -O2 -fPIC -shared -Wall -Wextra -o "$R/usr/lib/sputnik/libvm-graphics.so" "$N/vm-graphics.c" -ldl
gcc -O2 -fPIC -shared -Wall -Wextra -o "$R/usr/lib/sputnik/libapp-bridge.so" "$N/app-bridge.c" -ldl
gcc -O2 -fPIC -shared -Wall -Wextra -fvisibility=hidden -o "$R/usr/lib/sputnik/libvm-context.so" "$N/vm-context.c" -lEGL -ldl
gcc -O2 -Wall -Wextra -o "$R/usr/lib/sputnik/sputnik-bluetooth" "$N/bluetooth.c" -lsystemd
gcc -O2 -Wall -Wextra -o "$R/usr/lib/sputnik/pick-file" "$N/pick-file.c" -lsystemd
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cp "$N/qml/i18n.cpp" "$t/"; /usr/lib/qt6/moc $(pkg-config --cflags-only-I --cflags-only-other Qt6Qml | tr " " "\n" | grep -E "^-[ID]") "$t/i18n.cpp" -o "$t/i18n.moc"
g++ -std=c++20 -O2 -fPIC -shared -Wall -I"$t" $(pkg-config --cflags Qt6Qml Qt6Gui) -o "$R/usr/lib/qt6/qml/Sputnik/Native/libsputniknative.so" "$t/i18n.cpp" $(pkg-config --libs Qt6Qml Qt6Gui)
install -m644 "$N/qml/qmldir" "$R/usr/lib/qt6/qml/Sputnik/Native/qmldir"
strip "$R/usr/lib/sputnik/libvm-context.so" "$R/usr/lib/sputnik/sputnik-bluetooth" "$R/usr/lib/sputnik/pick-file" "$R/usr/lib/sputnik/libapp-bridge.so" "$R/usr/lib/sputnik/libvm-graphics.so" "$R/usr/lib/qt6/qml/Sputnik/Native/libsputniknative.so"
