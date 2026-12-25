#!/bin/bash
# Builds the sputnik-desktop package (the whole desktop) and the update for installed systems, without a new ISO:
#   sputnik-update-VERSION.tar   the package, the few Arch packages it newly needs, update.sh to install them by hand
#   UPDATE                       what "Update Sputnik" in the App Store reads (lib/sputnik/self-update)
#   package.sh <arch/ dir> <out dir>      inside the Arch build environment, as root
set -Eeuo pipefail
OUT=$2; T=$(mktemp -d /build/pkg.XXXX); trap 'rm -rf "${T:?}"' EXIT
cp -r "$1" "$T/src"; rm -rf "$T/src/SCREENSHOTS" "$T/src/DEMO_VIDEOS" "$T/src/assets/out"
grep -rIlZ $'\r$' "$T/src" 2>/dev/null | xargs -0r sed -i 's/\r$//' || true
S=$T/src; bash "$S/tests/validate.sh" "$S" | grep -vE '^  ok' ; [ "${PIPESTATUS[0]}" -eq 0 ] || { echo "the source checks failed" >&2; exit 1; }
cp -r "$S/rootfs" "$T/stage"; bash "$S/build/stage-assets.sh" "$S" "$T/stage"
# the same permissions as in build.sh
find "$T/stage" -type d -exec chmod 755 {} +; find "$T/stage" -type f -exec chmod 644 {} +
chmod 755 "$T"/stage/etc/grub.d/* "$T"/stage/usr/lib/NetworkManager/dispatcher.d/*
find "$T/stage/usr/bin" -type f -exec chmod 755 {} +; chmod 755 "$T"/stage/usr/lib/sputnik/*.so "$T/stage/usr/lib/sputnik/sputnik-bluetooth" "$T/stage/usr/lib/sputnik/pick-file"
grep -rlE '^#!' "$T/stage/usr/lib/sputnik" "$T/stage/usr/lib/initcpio" 2>/dev/null | xargs -r chmod 755
id builder &>/dev/null || useradd -m builder
V=$(sed -n 's/^VERSION_ID=//p' "$S/rootfs/usr/share/sputnik/os-release" | tr -d '"')
# SPUTNIK_UPDATE_KEY: the public key of a test build; releases carry their own in the sources
[ -z "${SPUTNIK_UPDATE_KEY:-}" ] || install -m644 "$SPUTNIK_UPDATE_KEY" "$T/stage/usr/share/sputnik/update-key.pem"
[ -s "$T/stage/usr/share/sputnik/update-key.pem" ] || { echo "no update-key.pem: installed systems could never check an update" >&2; exit 1; }
mkdir "$T/pb"; cp "$S/build/PKGBUILD" "$S/build/sputnik-desktop.install" "$T/pb/"; sed -i "s/^pkgver=.*/pkgver=$(date +$V.%y%m%d%H%M)/" "$T/pb/PKGBUILD"; chown -R builder "$T/pb"; chmod 755 "$T"
su builder -c "cd '$T/pb' && SPUTNIK_STAGE='$T/stage' PKGEXT=.pkg.tar.zst makepkg -fd --nodeps" 2>&1 | tail -3
U=$T/sputnik-update-$V; mkdir "$U"; cp "$T"/pb/sputnik-desktop-*.pkg.tar.zst "$U/"; install -m755 "$S/build/update.sh" "$U/update.sh"
# packages of Arch that systems up to 0.8 may not have
NEW="rtkit noise-suppression-for-voice swappy fakeroot cryptsetup squashfs-tools fuse2 attr nftables"; mkdir "$T/cache"; chmod 755 "$T/cache"
pacman -Swdd --noconfirm --cachedir "$T/cache" $NEW >/dev/null; for p in $NEW; do cp "$T"/cache/"$p"-[0-9r]*-*-*.pkg.tar.zst "$U/"; done
(cd "$U" && sha256sum ./*.pkg.tar.zst > SHA256SUMS)
mkdir -p "$OUT"; tar -C "$T" --owner=0 --group=0 -cf "$OUT/sputnik-update-$V.tar" "sputnik-update-$V"
{ echo "version=$V"; echo "file=sputnik-update-$V.tar"; echo "sha256=$(sha256sum < "$OUT/sputnik-update-$V.tar" | cut -c1-64)"; echo "size=$(stat -c %s "$OUT/sputnik-update-$V.tar")"; sed -n 's/^- /note=/p' "$S/build/notes.txt"; } > "$OUT/UPDATE"
tar -tvf "$OUT/sputnik-update-$V.tar"; cat "$OUT/UPDATE"
