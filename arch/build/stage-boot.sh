#!/bin/bash
# Boot menu picture for the BIOS menu. $1 = source, $2 = profile
set -e
cp "$1/assets/boot/syslinux-splash.png" "$2/syslinux/splash.png"
