#!/bin/bash
# Checks native/app-bridge.c without a compositor: requests byte-identical with and without it, minimise reported,
# decoration offer hidden. All of it twice: for programs linked to libwayland, and for programs that load it later and privately
# (every ordinary Qt program: up to 0.9.0 the bridge made those crash at the start, Prism Launcher for example).
# Run in the Arch build environment (needs gcc, wayland, wayland-protocols, python).
set -e
A=$(cd "$(dirname "$0")/.." && pwd); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
X=/usr/share/wayland-protocols/stable/xdg-shell/xdg-shell.xml
wayland-scanner client-header "$X" "$T/xdg-shell-client-protocol.h"; wayland-scanner private-code "$X" "$T/xdg-shell.c"
gcc -O2 -Wall -Wextra -fPIC -shared -o "$T/libapp-bridge.so" "$A/native/app-bridge.c" -ldl
gcc -O2 -Wall -I"$T" -o "$T/t" "$A/tests/app-bridge-test.c" "$T/xdg-shell.c" -lwayland-client
# the same test as a plugin, opened the way Qt opens its Wayland plugin; the program itself knows nothing of libwayland
gcc -O2 -Wall -I"$T" -fPIC -shared -Dmain=test_main -o "$T/plugin.so" "$A/tests/app-bridge-test.c" "$T/xdg-shell.c" -lwayland-client
printf '%s\n' '#include <dlfcn.h>' '#include <stdio.h>' 'int main(int c, char **v) { void *h = dlopen(PLUGIN, RTLD_LAZY | RTLD_LOCAL);' \
    'int (*f)(int, char **) = h ? (int (*)(int, char **))dlsym(h, "test_main") : 0; if (!f) { puts(dlerror()); return 9; } return f(c, v); }' > "$T/late.c"
gcc -O2 -Wall -DPLUGIN="\"$T/plugin.so\"" -o "$T/late" "$T/late.c" -ldl
# a stand-in for Hyprland's command socket that records what it is sent
export XDG_RUNTIME_DIR=$T HYPRLAND_INSTANCE_SIGNATURE=test; mkdir -p "$T/hypr/test"
python3 - "$T/hypr/test/.socket.sock" "$T/got" <<'EOF' &
import socket, sys
s = socket.socket(socket.AF_UNIX); s.bind(sys.argv[1]); s.listen(2); s.settimeout(5)
for end in "", "-late":
    c, _ = s.accept(); open(sys.argv[2] + end, "wb").write(c.recv(4096)); c.sendall(b"ok"); c.close()
EOF
sleep 0.5
"$T/t" "$T/plain"
LD_PRELOAD=$T/libapp-bridge.so "$T/t" "$T/bridged"
late=0; LD_PRELOAD=$T/libapp-bridge.so "$T/late" "$T/bridged-late" > "$T/o3" || late=$?
wait
cmp "$T/plain" "$T/bridged" && echo "  ok    requests byte-identical"
grep -qE 'Sputnik\.app_minimize\([0-9]+\)' "$T/got"; echo "  ok    minimise reported: $(cat "$T/got")"
# the KDE "server draws the title bar" offer is hidden, so GTK 3 draws its own; everything else is still announced
LD_PRELOAD=$T/libapp-bridge.so "$T/t" "$T/x" > "$T/o1"
! grep -q org_kde_kwin_server_decoration "$T/o1" && grep -q "global xdg_wm_base" "$T/o1" && grep -q "global wl_compositor" "$T/o1" && echo "  ok    decoration offer hidden, the rest announced"
SPUTNIK_SERVER_TITLEBARS=1 LD_PRELOAD=$T/libapp-bridge.so "$T/t" "$T/x" > "$T/o2"; grep -q "global org_kde_kwin_server_decoration_manager" "$T/o2" && echo "  ok    SPUTNIK_SERVER_TITLEBARS=1 turns that off"
LD_PRELOAD=$T/libapp-bridge.so bash -c 'echo "  ok    loads into a program without Wayland"'
bad() { echo "  FAIL  libwayland loaded later: $*"; exit 1; }
[ $late = 0 ] || bad "the program ended with $late"
cmp "$T/plain" "$T/bridged-late" || bad "requests differ"
grep -qE 'Sputnik\.app_minimize\([0-9]+\)' "$T/got-late" || bad "minimise not reported"
! grep -q org_kde_kwin_server_decoration "$T/o3" && grep -q "global xdg_wm_base" "$T/o3" || bad "decoration offer"
echo "  ok    all of it also when libwayland is loaded later (Qt programs)"
