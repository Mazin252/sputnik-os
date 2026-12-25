#!/bin/bash
# Stages the sputnik-desktop files (as the package would install them) into a tarball, for quick tests in a running VM.
# Run inside the Arch build environment:  devstage.sh <source arch/ dir> <out.tar.gz>
set -e
T=$(mktemp -d /build/dev.XXXX); trap 'rm -rf "$T"' EXIT
cp -r "$1" "$T/src"; rm -rf "$T/src/SCREENSHOTS" "$T/src/DEMO_VIDEOS" "$T/src/assets/out"
grep -rIlZ $'\r$' "$T/src" 2>/dev/null | xargs -0r sed -i 's/\r$//' 
cp -r "$T/src/rootfs" "$T/stage"; bash "$T/src/build/stage-assets.sh" "$T/src" "$T/stage"
find "$T/stage" -type d -exec chmod 755 {} +; find "$T/stage" -type f -exec chmod 644 {} +
chmod 755 "$T"/stage/etc/grub.d/* "$T"/stage/usr/lib/NetworkManager/dispatcher.d/*
find "$T/stage/usr/bin" -type f -exec chmod 755 {} +; chmod 755 "$T"/stage/usr/lib/sputnik/*.so "$T/stage/usr/lib/sputnik/sputnik-bluetooth" "$T/stage/usr/lib/sputnik/pick-file"; grep -rlE '^#!' "$T/stage/usr/lib/sputnik" "$T/stage/usr/lib/initcpio" | xargs -r chmod 755
rm -rf "$T/stage/etc/skel"; tar -C "$T/stage" --owner=0 --group=0 -czf "$2" .
