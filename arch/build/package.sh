#!/bin/bash
# Builds only the sputnik-desktop package (the whole desktop), for updating an installed system without a new ISO.
#   package.sh <arch/ dir> <out dir>      inside the Arch build environment, as root
set -Eeuo pipefail
OUT=$2; T=$(mktemp -d /build/pkg.XXXX); trap 'rm -rf "${T:?}"' EXIT
cp -r "$1" "$T/src"; rm -rf "$T/src/SCREENSHOTS" "$T/src/DEMO_VIDEOS" "$T/src/assets/out"
grep -rIlZ $'\r$' "$T/src" 2>/dev/null | xargs -0r sed -i 's/\r$//' || true
S=$T/src; bash "$S/tests/validate.sh" "$S" | grep -vE '^  ok' ; [ "${PIPESTATUS[0]}" -eq 0 ] || { echo "the source checks failed" >&2; exit 1; }
cp -r "$S/rootfs" "$T/stage"; bash "$S/build/stage-assets.sh" "$S" "$T/stage"
# the same permissions as in build.sh
find "$T/stage" -type d -exec chmod 755 {} +; find "$T/stage" -type f -exec chmod 644 {} +
find "$T/stage/usr/bin" -type f -exec chmod 755 {} +; chmod 755 "$T"/stage/usr/lib/sputnik/*.so "$T/stage/usr/lib/sputnik/sputnik-bluetooth"
grep -rlE '^#!' "$T/stage/usr/lib/sputnik" "$T/stage/usr/lib/initcpio" 2>/dev/null | xargs -r chmod 755
id builder &>/dev/null || useradd -m builder
mkdir "$T/pb"; cp "$S/build/PKGBUILD" "$S/build/sputnik-desktop.install" "$T/pb/"; sed -i "s/^pkgver=.*/pkgver=$(date +0.7.0.%y%m%d%H%M)/" "$T/pb/PKGBUILD"; chown -R builder "$T/pb"; chmod 755 "$T"
su builder -c "cd '$T/pb' && SPUTNIK_STAGE='$T/stage' PKGEXT=.pkg.tar.zst makepkg -fd --nodeps" 2>&1 | tail -3
mkdir -p "$OUT"; cp "$T"/pb/*.pkg.tar.zst "$OUT/"; cp "$S/build/update.sh" "$OUT/update.sh"; (cd "$OUT" && sha256sum sputnik-desktop-*.pkg.tar.zst > SHA256SUMS); ls -la "$OUT"
