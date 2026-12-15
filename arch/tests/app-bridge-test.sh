#!/bin/bash
# Checks native/app-bridge.c without a compositor: requests byte-identical with and without it, minimise reported,
# decoration offer hidden.
# Run in the Arch build environment (needs gcc, wayland, wayland-protocols, python).
set -e
A=$(cd "$(dirname "$0")/.." && pwd); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
X=/usr/share/wayland-protocols/stable/xdg-shell/xdg-shell.xml
wayland-scanner client-header "$X" "$T/xdg-shell-client-protocol.h"; wayland-scanner private-code "$X" "$T/xdg-shell.c"
gcc -O2 -Wall -Wextra -fPIC -shared -o "$T/libapp-bridge.so" "$A/native/app-bridge.c" -ldl
gcc -O2 -Wall -I"$T" -o "$T/t" "$A/tests/app-bridge-test.c" "$T/xdg-shell.c" -lwayland-client
# a stand-in for Hyprland's command socket that records what it is sent
export XDG_RUNTIME_DIR=$T HYPRLAND_INSTANCE_SIGNATURE=test; mkdir -p "$T/hypr/test"
python3 - "$T/hypr/test/.socket.sock" "$T/got" <<'EOF' &
import socket, sys
s = socket.socket(socket.AF_UNIX); s.bind(sys.argv[1]); s.listen(1); s.settimeout(10)
c, _ = s.accept(); open(sys.argv[2], "wb").write(c.recv(4096)); c.sendall(b"ok"); c.close()
EOF
sleep 0.5
"$T/t" "$T/plain"
LD_PRELOAD=$T/libapp-bridge.so "$T/t" "$T/bridged"
wait
cmp "$T/plain" "$T/bridged" && echo "  ok    requests byte-identical"
grep -qE 'Sputnik\.app_minimize\([0-9]+\)' "$T/got"; echo "  ok    minimise reported: $(cat "$T/got")"
# the KDE "server draws the title bar" offer is hidden, so GTK 3 draws its own; everything else is still announced
LD_PRELOAD=$T/libapp-bridge.so "$T/t" "$T/x" > "$T/o1"
! grep -q org_kde_kwin_server_decoration "$T/o1" && grep -q "global xdg_wm_base" "$T/o1" && grep -q "global wl_compositor" "$T/o1" && echo "  ok    decoration offer hidden, the rest announced"
SPUTNIK_SERVER_TITLEBARS=1 LD_PRELOAD=$T/libapp-bridge.so "$T/t" "$T/x" > "$T/o2"; grep -q "global org_kde_kwin_server_decoration_manager" "$T/o2" && echo "  ok    SPUTNIK_SERVER_TITLEBARS=1 turns that off"
LD_PRELOAD=$T/libapp-bridge.so bash -c 'echo "  ok    loads into a program without Wayland"'
