#!/bin/bash
# Source checks before a build: shell syntax, Lua syntax, QML syntax, JSON, desktop entries, translations, and the regressions
# listed in docs/KNOWN_BUGS.md. Run inside the Arch build environment.  validate.sh <arch/ dir>
cd "$1" || exit 2; bad=0
ok() { echo "  ok    $1"; }; no() { echo "  FAIL  $1"; bad=$((bad+1)); }
check() { if eval "$2"; then ok "$1"; else no "$1"; fi; }
R=rootfs; SHELL_DIR=$R/usr/share/sputnik/shell
n=0; for f in $(grep -rlE '^#!/(usr/)?bin/(ba|a)?sh|^#!/usr/bin/(ash|env bash)' $R build native tests iso 2>/dev/null); do grep -q "^exec tail" "$f" && continue; n=$((n+1)); tr -d '\r' < "$f" | bash -n 2>/tmp/e || { no "shell syntax: $f"; cat /tmp/e; }; done; ok "shell syntax ($n files)"
for f in $(find $R -name '*.lua'); do luac -p "$f" 2>/tmp/e && ok "Lua: ${f##*/}" || { no "Lua: $f"; cat /tmp/e; }; done
n=0; for f in $(find $SHELL_DIR -name '*.qml'); do n=$((n+1)); /usr/lib/qt6/bin/qmllint --bare "$f" >/tmp/e 2>&1; grep -qE 'Failed to parse|Error:.*(Expected|Unexpected|Syntax|parse)|: (Expected token|Syntax error)' /tmp/e && { no "QML syntax: $f"; grep -E 'Expected|Syntax|parse' /tmp/e | head -3; }; done; ok "QML syntax ($n files)"
python3 -m json.tool $R/usr/share/sputnik/themes/themes.json >/dev/null && ok "themes.json" || no "themes.json"
for f in $R/usr/share/applications/*.desktop; do grep -q '^Exec=' "$f" && grep -q '^Name=' "$f" || no "desktop entry: $f"; done
python3 i18n/make.py $SHELL_DIR i18n /tmp --check >/tmp/e && ok "$(head -1 /tmp/e)" || { no "Arabic translation is incomplete"; cat /tmp/e; }
# --- regressions ---------------------------------------------------------------------------------------------------
check "frame pacing hook runs before udev (live)"            'grep -qE "HOOKS=\(base sputnik-vblank udev" iso/airootfs/etc/mkinitcpio.conf.d/archiso.conf'
check "installer has mounts of its own (closing the disk)"     'grep -q "unshare --mount" $R/usr/lib/sputnik/installer'
check "installer makes its own firmware entry (both ways)"     '[ $(grep -c "^    register$" $R/usr/lib/sputnik/installer) = 2 ]'
check "start menu keeps its look on an encrypted disk"         'grep -q "/boot/grub/themes/sputnik/theme.txt" $R/usr/lib/sputnik/installer'
check "recovery key is shown before the disk is closed"      'grep -q "RECOVERY .*cryptsetup close" $R/usr/lib/sputnik/installer'
check "frame pacing hook runs before udev (installed)"       'grep -qE "HOOKS=\(base sputnik-vblank udev" $R/usr/lib/sputnik/installer'
check "no blur on a software renderer"                       'grep -q "if software and (profile == \"full\"" $R/usr/share/sputnik/hypr/sputnik.lua'
check "shell never offers blur on a software renderer"       'grep -q "software && (wanted === \"full\"" $SHELL_DIR/common/Perf.qml'
check "software rendering retry stays in place"              'grep -q "terminated by signal" $R/usr/lib/sputnik/gfx-env'
check "compositor link is not closed in its error handler"    '! grep -A3 "onError:" $SHELL_DIR/common/Hypr.qml | grep -q "connected = false"'
check "no unit waits for the desktop from inside the boot"     '! grep -l "^After=graphical.target" iso/airootfs/etc/systemd/system/*.service 2>/dev/null | grep -q .'
check "desktop does not keep the keyboard"                   '! grep -q "keyboardFocus: WlrKeyboardFocus.OnDemand" $SHELL_DIR/desktop/Desktop.qml'
check "live session logs in without a password"              'grep -q "passwd -d live" iso/airootfs/usr/lib/sputnik-live/live-setup'
check "installed system gets no live autologin"              'grep -q "49-live.rules" $R/usr/lib/sputnik/installer'
check "live system image is not copied into memory"          '[ $(grep -rhE "archisobasedir=" iso/efiboot/loader/entries iso/syslinux/syslinux.cfg | grep -vc "copytoram=n") = 0 ]'
check "live files go to compressed memory"                    'grep -qE "archiso sputnik-livespace" iso/airootfs/etc/mkinitcpio.conf.d/archiso.conf && grep -q "\^has_journal" iso/airootfs/usr/lib/initcpio/hooks/sputnik-livespace'
check "huge pages only on request"                            'grep -q "enabled - - - - madvise" $R/usr/lib/tmpfiles.d/sputnik-memory.conf'
check "Wi-Fi password field is not inside a list"             '[ "$(grep -rlE "connectWithPsk" $SHELL_DIR)" = $SHELL_DIR/common/WifiJoin.qml ] && ! grep -qE "Repeater|ListView" $SHELL_DIR/popups/WifiDialog.qml'
check "network list is never a model directly"                '! grep -rnE "model:.*Net\.networks" $SHELL_DIR --include=*.qml | grep -v ScriptModel | grep -q .'
check "Wi-Fi password is never logged or passed to a program" '! grep -nE "console\.|password.*command|command.*password" $SHELL_DIR/common/WifiJoin.qml $SHELL_DIR/popups/WifiDialog.qml | grep -q .'
check "Bluetooth type is loaded only when the service runs"   '[ "$(grep -rl "import Quickshell.Bluetooth" $SHELL_DIR)" = $SHELL_DIR/common/BtApi.qml ]'
check "Bluetooth pairing goes through the agent"             '! grep -rnE "\.pair\(\)" $SHELL_DIR --include=*.qml | grep -q . && grep -q "\"Trusted\"" native/bluetooth.c'
check "installer: dual boot never wipes the disk or the other boot loader" '! awk "/^if \[ \"\\\$mode\" = erase \]/{e=1} /^else/{e=0} /^fi/{e=0} !e" $R/usr/lib/sputnik/installer | grep -vE "^ *#" | grep -qE "sgdisk -Z|grub-install.*--removable|mkfs.fat"'
check "installer: Windows is near the top of the boot menu"  'grep -q "grub.d/11_windows" $R/usr/lib/sputnik/installer'
check "no unconditional endless animation"                   '! grep -rnE "loops: Animation.Infinite" $SHELL_DIR --include=*.qml | grep -vE "DockItem|app-installer|app-software" | grep -q .'
check "every timer that repeats is gated or an app page"     '[ $(grep -rnE "Timer \{[^}]*repeat: true; running: true" $SHELL_DIR --include=*.qml | grep -vE "app-[a-z]+\.qml" | wc -l) -eq 0 ]'
check "no QML property named like a signal handler"          '! grep -rnE "property [a-z]+ on[A-Z][A-Za-z]*" $SHELL_DIR --include=*.qml | grep -q .'
check "no QML id hides a JavaScript global"                     '! grep -rnE "\bid: (gc|print|eval|Object|Array|Date|Math|String|Number|Map|Set|parseInt|parseFloat|isNaN|console|Qt)\b" $SHELL_DIR --include=*.qml | grep -q .'
check "no JavaScript that Qt does not have (matchAll, replaceAll, at)" '! grep -rnE "\.(matchAll|replaceAll|at)\(|Object\.fromEntries|structuredClone" $SHELL_DIR --include=*.qml | grep -vE "ma\.at|[^.]\bat\(" | grep -qE "matchAll|replaceAll|fromEntries|structuredClone"'
check "reopening an app reaches the running one"            'grep -q "app showPage" $R/usr/bin/sputnik-app && grep -q "function showPage" $SHELL_DIR/ui/AppWindow.qml'
check "no AI service in the system"                          '! grep -rliE "openai|anthropic|chatgpt|ollama" $R | grep -q .'
check "every picture in the sources is intact"                '! find assets rootfs -name "*.png" -exec sh -c "head -c 8 \"\$1\" | od -An -tx1 | tr -d \" \\n\" | grep -qx 89504e470d0a1a0a || echo \$1" _ {} \; | grep -q .'
check "wallpaper exists"                                     '[ -s assets/wallpapers/lunar-lake.jpg ]'
for id in $(sed -n 's/.*property var dockApps: \[\(.*\)\].*/\1/p' $SHELL_DIR/common/Config.qml | tr -d '", ' | tr ',' ' '); do :; done
for k in hw-profile cleanup inspect set-arabic-font download-daemon; do check "helper $k" "[ -s $R/usr/lib/sputnik/$k ]"; done
check "helper pick-file is compiled" "grep -q pick-file.c native/build.sh"
echo; [ $bad -eq 0 ] && echo "All source checks passed." || echo "$bad checks failed."; exit $((bad > 0))
