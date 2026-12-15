#!/usr/bin/env bash
# shellcheck disable=SC2034
iso_name="Sputnik_Zero_Gravity"
iso_label="SPUTNIK_ZG06"
iso_publisher="Sputnik OS"
iso_application="Sputnik OS Zero Gravity 0.7.0 live and install medium"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="sputnik"
bootmodes=('bios.syslinux' 'uefi.systemd-boot')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
# 256 KB blocks: each page that a full computer has to read again unpacks a whole block (with 1 MB a 2 GB machine stalled)
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' "${SPUTNIK_ZSTD:-18}" '-b' '256K')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/root"]="0:0:750"
  ["/usr/lib/sputnik-live/live-setup"]="0:0:755"
)
