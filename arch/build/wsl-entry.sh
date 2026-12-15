#!/bin/bash
# Runs inside any WSL 2 distribution, as root. Keeps a self-contained Arch Linux build environment in
# /var/tmp/sputnik-builds/arch (downloaded from Arch and checked against its SHA-256 list) and builds the ISO in it.
# The host distribution is not changed: nothing is installed into it.
#   wsl-entry.sh <windows source dir as /mnt/...> <export dir as /mnt/...> [--dev]
set -Eeuo pipefail
SRC=$1; EXPORT=$2; shift 2
B=/var/tmp/sputnik-builds/arch; R=$B/root.x86_64; MIRROR=https://geo.mirror.pkgbuild.com/iso/latest; F=archlinux-bootstrap-x86_64.tar.zst
say() { printf '\n==> %s\n' "$*"; }
[ "$(id -u)" -eq 0 ] || { echo "run as root" >&2; exit 1; }
mkdir -p "$B"; cd "$B"
for t in curl tar zstd sha256sum; do command -v $t >/dev/null || { echo "This WSL distribution needs '$t'." >&2; exit 1; }; done
if [ ! -x "$R/usr/bin/pacman" ]; then
    say "Downloading the Arch Linux environment (about 130 MB)"
    curl -fsSL -o sums "$MIRROR/sha256sums.txt"; curl -fL --retry 3 -o "$F" "$MIRROR/$F"
    grep " $F\$" sums | sha256sum -c -
    tar --zstd -xf "$F" --numeric-owner 2>/dev/null; rm -f "$F"
    printf 'Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch\nServer = https://fastly.mirror.pkgbuild.com/$repo/os/$arch\n' > "$R/etc/pacman.d/mirrorlist"
    sed -i 's/^#ParallelDownloads.*/ParallelDownloads = 8/; s/^CheckSpace/#CheckSpace/; s/^DownloadUser/#DownloadUser/' "$R/etc/pacman.conf"
fi
say "Preparing the Arch Linux environment"
# a build that was interrupted leaves its package lock behind
[ -e "$R/var/lib/pacman/db.lck" ] && ! pgrep -x pacman >/dev/null && rm -f "$R/var/lib/pacman/db.lck"
mountpoint -q "$R" || mount --bind "$R" "$R"
for d in proc sys dev; do mountpoint -q "$R/$d" || mount --rbind --make-rslave "/$d" "$R/$d"; done
for d in run tmp; do mountpoint -q "$R/$d" || mount -t tmpfs tmpfs "$R/$d"; done
mkdir -p "$R/mnt/c"; mountpoint -q "$R/mnt/c" || mount --bind /mnt/c "$R/mnt/c"
cp -L /etc/resolv.conf "$R/etc/resolv.conf"
arch_run() { chroot "$R" /usr/bin/env -i HOME=/root TERM=xterm LANG=C.UTF-8 PATH=/usr/local/sbin:/usr/local/bin:/usr/bin /bin/bash -c "$1"; }
[ -s "$R/etc/pacman.d/gnupg/pubring.gpg" ] || arch_run 'pacman-key --init && pacman-key --populate archlinux' >/dev/null 2>&1
arch_run 'pacman -Syu --noconfirm --needed archiso base-devel git openssh python python-pillow python-numpy python-fonttools inter-font ttf-material-symbols-variable qt6-declarative qt6-tools quickshell lua noto-fonts ttf-ibm-plex libisoburn mkinitcpio' | tail -2
say "Building"
arch_run "bash '$SRC/arch/build/build.sh' --out /build/out $*" 2>&1 | tee "$B/build.log" && rc=0 || rc=${PIPESTATUS[0]}
[ "$rc" -eq 0 ] || { mkdir -p "$EXPORT"; cp "$B/build.log" "$EXPORT/BUILD_LOG.txt"; exit "$rc"; }
say "Copying the results to Windows"
mkdir -p "$EXPORT"; cp "$R"/build/out/{SHA256SUMS,PACKAGE_MANIFEST.txt,STORAGE_REPORT.txt,BOOT_REPORT.txt} "$EXPORT/"; cp "$B/build.log" "$EXPORT/BUILD_LOG.txt"
for i in "$R"/build/out/*.iso; do cp "$i" "$EXPORT/"; done
(cd "$EXPORT" && sha256sum -c SHA256SUMS) && rm -f "$R"/build/out/*.iso
