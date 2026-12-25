#!/bin/bash
# Builds Sputnik Zero Gravity inside an Arch Linux environment (chroot, container or VM). Run as root.
#   build.sh [--dev] [--out DIR]
# --dev adds an SSH server with a throw-away key and fast compression. Never publish a --dev image.
set -Eeuo pipefail
SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
DEV=0; OUT=/build/out
while (($#)); do case $1 in --dev) DEV=1;; --out) OUT=$2; shift;; *) echo "unknown option $1" >&2; exit 2;; esac; shift; done
# Run from a private copy so editing the sources mid-build cannot corrupt the run.
if [[ -z ${SPUTNIK_COPY:-} ]]; then
    c=$(mktemp -d /build/src.XXXX 2>/dev/null || { mkdir -p /build; mktemp -d /build/src.XXXX; })
    cp -r "$SRC/." "$c/"; rm -rf "$c/assets/out" "$c/SCREENSHOTS" "$c/DEMO_VIDEOS"; # text files only: stripping carriage returns from a picture destroys it (this broke the boot splash of 1.0)
    grep -rIlZ $'\r$' "$c" --include='*' 2>/dev/null | xargs -0r sed -i 's/\r$//' || true
    args=(--out "$OUT"); ((DEV)) && args+=(--dev)
    SPUTNIK_COPY=$c exec bash "$c/build/build.sh" "${args[@]}"
fi
trap 'rm -rf "$SPUTNIK_COPY" ${PEAK_FILE:+"$PEAK_FILE" "$PEAK_FILE.max"}; [[ -z ${PEAK_PID:-} ]] || kill $PEAK_PID 2>/dev/null || true' EXIT
step(){ printf '\n==> [%s] %s\n' "$(date +%T)" "$*"; }
free_g(){ df -Pk "$1" | awk 'NR==2{printf "%d", $4/1048576}'; }
die(){ echo "BUILD STOPPED: $*" >&2; exit 1; }

step "Preflight"
[[ $EUID -eq 0 ]] || die "must run as root"
grep -q '^ID=arch' /etc/os-release || die "not an Arch Linux environment"
command -v mkarchiso >/dev/null || die "archiso is not installed"
HOSTFREE=$( [[ -d /mnt/c/Windows ]] && free_g /mnt/c || free_g /build )
echo "free space: host ${HOSTFREE} GiB, linux $(free_g /build) GiB"
(( HOSTFREE >= 7 )) || die "only ${HOSTFREE} GiB free on the host volume (7 GiB needed)"
START_FREE=$HOSTFREE
pacman -Syq --noconfirm >/dev/null
bash "$SRC/tests/validate.sh" "$SRC" || die "the source checks failed"
for p in $(grep -vE '^\s*(#|$)' "$SRC/iso/packages.x86_64"); do [[ $p == sputnik-desktop ]] || pacman -Si "$p" >/dev/null 2>&1 || pacman -Sg "$p" >/dev/null 2>&1 || MISSING="${MISSING:-} $p"; done
[[ -z ${MISSING:-} ]] || die "packages that do not exist:$MISSING"
PEAK_FILE=$(mktemp); ( m=0; while [[ -e $PEAK_FILE ]]; do u=$(du -sm /build 2>/dev/null | cut -f1); c=$(du -sm /var/cache/pacman/pkg 2>/dev/null | cut -f1); t=$(( ${u:-0} + ${c:-0} )); (( t > m )) && { m=$t; echo $m > "$PEAK_FILE.max"; }; sleep 5; done ) & PEAK_PID=$!

WORK=/build/work; rm -rf "$WORK"; mkdir -p "$WORK" "$OUT" /build/repo
P=$WORK/profile; STAGE=$WORK/stage
cp -r "$SRC/iso" "$P"

step "Stage the sputnik-desktop package"
cp -r "$SRC/rootfs" "$STAGE"
bash "$SRC/build/stage-assets.sh" "$SRC" "$STAGE"
find "$STAGE" -type d -exec chmod 755 {} +; find "$STAGE" -type f -exec chmod 644 {} +
chmod 755 "$STAGE"/etc/grub.d/* "$STAGE"/usr/lib/NetworkManager/dispatcher.d/*
[[ -z ${SPUTNIK_UPDATE_KEY:-} ]] || install -m644 "$SPUTNIK_UPDATE_KEY" "$STAGE/usr/share/sputnik/update-key.pem"
[[ -s $STAGE/usr/share/sputnik/update-key.pem ]] || die "no update-key.pem: installed systems could never check an update"
find "$STAGE/usr/bin" -type f -exec chmod 755 {} +; chmod 755 "$STAGE"/usr/lib/sputnik/*.so "$STAGE/usr/lib/sputnik/sputnik-bluetooth" "$STAGE/usr/lib/sputnik/pick-file"
grep -rlE '^#!' "$STAGE/usr/lib/sputnik" "$STAGE/usr/lib/initcpio" 2>/dev/null | xargs -r chmod 755
id builder &>/dev/null || useradd -m builder
PB=$WORK/pkg; mkdir -p "$PB"; cp "$SRC/build/PKGBUILD" "$SRC/build/sputnik-desktop.install" "$PB/"; chown -R builder "$PB"
VER=$(date +0.9.0.%y%m%d%H%M); sed -i "s/^pkgver=.*/pkgver=$VER/" "$PB/PKGBUILD"
rm -f /build/repo/sputnik-desktop-*
su builder -c "cd '$PB' && SPUTNIK_STAGE='$STAGE' PKGEXT=.pkg.tar.zst makepkg -fd --nodeps" 2>&1 | tail -4
cp "$PB"/*.pkg.tar.zst /build/repo/; rm -f /build/repo/sputnik.*; repo-add -q /build/repo/sputnik.db.tar.gz /build/repo/*.pkg.tar.zst
rm -f /var/lib/pacman/sync/sputnik.db; find /var/cache/pacman/pkg -name 'sputnik-desktop-*' -delete

step "Assemble the profile"
bash "$SRC/build/stage-boot.sh" "$SRC" "$P"
S=$P/airootfs/etc/systemd/system
mkdir -p "$S"/{multi-user.target.wants,sysinit.target.wants,bluetooth.target.wants}
en(){ ln -sf "/usr/lib/systemd/system/$1" "$S/$2"; }
en greetd.service display-manager.service
ln -sf /usr/lib/systemd/system/graphical.target "$S/default.target"
en NetworkManager.service multi-user.target.wants/NetworkManager.service
en bluetooth.service bluetooth.target.wants/bluetooth.service
en bluetooth.service dbus-org.bluez.service
en power-profiles-daemon.service multi-user.target.wants/power-profiles-daemon.service
en fstrim.timer multi-user.target.wants/fstrim.timer
en vmtoolsd.service multi-user.target.wants/vmtoolsd.service
en sputnik-firewall.service multi-user.target.wants/sputnik-firewall.service
en sputnik-earlier.service multi-user.target.wants/sputnik-earlier.service
en systemd-resolved.service sysinit.target.wants/systemd-resolved.service
en NetworkManager-dispatcher.service dbus-org.freedesktop.nm-dispatcher.service
ln -sf /run/systemd/resolve/stub-resolv.conf "$P/airootfs/etc/resolv.conf"
en systemd-timesyncd.service sysinit.target.wants/systemd-timesyncd.service
ln -sf /etc/systemd/system/sputnik-live.service "$S/multi-user.target.wants/sputnik-live.service"
mkdir -p "$S/timers.target.wants"; ln -sf /etc/systemd/system/sputnik-live-keyring.timer "$S/timers.target.wants/sputnik-live-keyring.timer"
# The image ships a ready library cache; rebuilding it on every live start took 20 s on a weak computer. nsresourced hands out
# user namespaces for containers, which nothing here uses, and took 9 s.
for u in ldconfig.service systemd-journal-catalog-update.service systemd-hwdb-update.service systemd-nsresourced.service systemd-nsresourced.socket systemd-mountfsd.service systemd-mountfsd.socket; do ln -sf /dev/null "$S/$u"; done
ln -sf /dev/null "$S/systemd-loop@.service"      # the live CD drive cannot be attached this way; only produces a failed unit
ln -sf /usr/share/zoneinfo/UTC "$P/airootfs/etc/localtime"
mkdir -p "$P/airootfs/etc/plymouth"; printf '[Daemon]\nTheme=sputnik\nShowDelay=0\n' > "$P/airootfs/etc/plymouth/plymouthd.conf"
if ((DEV)); then
    echo "DEVELOPMENT IMAGE: ssh enabled"
    export SPUTNIK_ZSTD=3
    printf 'openssh\nrsync\nwtype\nmesa-utils\nstrace\n' >> "$P/packages.x86_64"
    en sshd.service multi-user.target.wants/sshd.service
    mkdir -p "$P/airootfs/etc/sputnik/firewall.d"; echo 'add element inet sputnik open_tcp { 22 }' > "$P/airootfs/etc/sputnik/firewall.d/dev.nft"
    [[ -f /build/devkey ]] || ssh-keygen -q -t ed25519 -N '' -f /build/devkey
    mkdir -p "$P/airootfs/etc/ssh/sshd_config.d" "$P/airootfs/root/.ssh"; cp /build/devkey.pub "$P/airootfs/root/.ssh/authorized_keys"
    echo 'PermitRootLogin prohibit-password' > "$P/airootfs/etc/ssh/sshd_config.d/dev.conf"
    sed -i '/^file_permissions/a ["/root/.ssh"]="0:0:700"\n["/root/.ssh/authorized_keys"]="0:0:600"' "$P/profiledef.sh"
fi

step "mkarchiso"
NAME=Sputnik_OS_0.9.0_amd64; ((DEV)) && NAME=${NAME}-DEV
rm -f "$OUT"/*.iso
mkarchiso -v -w "$WORK/iso" -o "$OUT" "$P"
mv "$OUT"/Sputnik_Zero_Gravity-*.iso "$OUT/$NAME.iso"

step "Verify and report"
cp "$WORK/iso/iso/sputnik/pkglist.x86_64.txt" "$OUT/PACKAGE_MANIFEST.txt" 2>/dev/null || cp "$WORK"/iso/x86_64/pkglist.x86_64.txt "$OUT/PACKAGE_MANIFEST.txt" 2>/dev/null || true
A=$WORK/iso/x86_64/airootfs
for f in usr/bin/sputnik-session usr/share/sputnik/shell/shell.qml usr/share/sputnik/hypr/sputnik.lua usr/share/plymouth/themes/sputnik/sputnik.script usr/share/wallpapers/sputnik/lunar-lake.jpg usr/share/sputnik/i18n/sputnik_ar.qm usr/lib/qt6/qml/Sputnik/Native/libsputniknative.so usr/lib/sputnik/libvm-graphics.so usr/lib/sputnik/libapp-bridge.so usr/lib/sputnik/sputnik-bluetooth usr/lib/sputnik/libvm-context.so usr/lib/tmpfiles.d/sputnik-memory.conf usr/share/fonts/sputnik/NotoSansArabic-Regular.ttf usr/lib/locale/locale-archive; do
    [[ -e $A/$f ]] || die "missing in image: /$f"; done
if grep -rliE 'openai|anthropic|chatgpt|ollama|llama' "$A/usr/share/sputnik" "$A/usr/bin/"sputnik* "$A/usr/lib/sputnik" 2>/dev/null | grep -q .; then die "AI reference found in Sputnik files"; fi
for f in $(find "$A/usr/share/plymouth/themes/sputnik" "$A/usr/share/sputnik" -name '*.png'); do [[ $(head -c 8 "$f" | od -An -tx1 | tr -d ' \n') == 89504e470d0a1a0a ]] || die "damaged picture: ${f#$A}"; done
lsinitcpio "$WORK/iso/iso/sputnik/boot/x86_64/initramfs-linux.img" > /tmp/initramfs.lst; grep -q "hooks/sputnik-vblank" /tmp/initramfs.lst && grep -q "bin/vmware-rpctool" /tmp/initramfs.lst || die "the frame pacing hook is missing from the boot image"
grep -q "hooks/sputnik-livespace" /tmp/initramfs.lst && grep -q "bin/mke2fs" /tmp/initramfs.lst && grep -qE "zram\.ko" /tmp/initramfs.lst || die "the compressed live storage is missing from the boot image"
xorriso -indev "$OUT/$NAME.iso" -report_el_torito plain 2>/dev/null | tee "$OUT/BOOT_REPORT.txt" | grep -q 'El Torito boot img.*UEFI' || die "the ISO has no UEFI boot entry"
grep -q 'El Torito boot img.*BIOS' "$OUT/BOOT_REPORT.txt" || die "the ISO has no BIOS boot entry"
{ echo; echo "Partition table seen when the image is written to a USB stick:"; fdisk -l "$OUT/$NAME.iso" 2>/dev/null | sed -n '1,12p'; } >> "$OUT/BOOT_REPORT.txt"
fdisk -l "$OUT/$NAME.iso" 2>/dev/null | grep -q 'EFI' || die "the ISO would not start from a USB stick (no EFI partition)"
(cd "$OUT" && sha256sum "$NAME.iso" > SHA256SUMS)
{ echo "Installed size (airootfs): $(du -sm "$A" | cut -f1) MiB"; echo "ISO size: $(stat -c %s "$OUT/$NAME.iso" | awk '{printf "%d MiB", $1/1048576}')"
  echo "Packages: $(wc -l < "$OUT/PACKAGE_MANIFEST.txt")"; echo "Peak build storage (work + package cache): $(p=$(cat "$PEAK_FILE.max" 2>/dev/null || echo 0); n=$(( $(du -sm /build | cut -f1) + $(du -sm /var/cache/pacman/pkg | cut -f1) )); echo $(( p > n ? p : n ))) MiB"; echo "Package cache: $(du -sm /var/cache/pacman/pkg | cut -f1) MiB"; echo "Work dir: $(du -sm "$WORK" | cut -f1) MiB"
  echo "Host free before/after: ${START_FREE}/$( [[ -d /mnt/c/Windows ]] && free_g /mnt/c || free_g /build ) GiB"; } | tee "$OUT/STORAGE_REPORT.txt"
rm -rf "$WORK"
echo "BUILD FINISHED: $OUT/$NAME.iso"
