# Changelog
## 0.9.1 — 2026-12-26
Fixed
- Many Qt programs closed at once when started: Prism Launcher, Telegram, qBittorrent, KeePassXC and Shotcut (all five seen in a test).
  They load libwayland later and privately, where `native/app-bridge.c` did not find its functions. `tests/app-bridge-test.sh` now
  checks this case too.

## 0.9.0 — 2026-12-25
Privacy and safety
- Installer: the disk can be encrypted (LUKS2, new installations only) with a password and a recovery key that is shown once.
- Firewall (nftables) on from the start: nothing from outside gets in, one switch opens the door for LocalSend.
- Website lookups go encrypted through Quad9; networks that block this fall back to their own service, or never ("Always").
- Wi-Fi: another random address for each network.
- Control Center → Privacy: everything that goes online with a switch, what Flathub apps may use, traces on this computer.
- Updates of Sputnik are signed (Ed25519, the key is not on GitHub). A missing, wrong or foreign signature is refused.
- Boot menu → "Earlier versions": goes back to a restore point even when the desktop no longer starts. Home is not touched, and the
  state before going back is kept as a restore point too.
- Control Center → Report a problem: details without private data, shown first, never sent by itself.

Apps
- App Store: search in all of Flathub with a mark for apps from their own makers; a page for each app with pictures, size, licence and
  permissions; own list 51 → 102 apps; one button updates the system, Sputnik and Flathub apps together.
- Double click on .exe and .msi: Bottles, with a warning for files from the internet. AppImage: added to the apps and the dock.

Desktop
- A maximised window fills the whole screen; the bar and the dock wait at the edges. Programs without buttons of their own get them.
- Icons on the desktop: apps (dragged out of the launcher), files and folders; drag, rename, trash.
- Profile picture: 12 built in, or an own photo with cropping; on the login screen, the lock screen and in the Control Center.
- One page "Customise". Game Mode: no blur, animations or banners, full power.
- NVIDIA: the driver is offered when such a card is found. NOT TESTED on a real card.

Fixed
- Choosing a picture or folder (wallpaper, photo, Constellations…) never gave an answer: the helper left before the portal replied.
  After Cancel the button was dead for ten minutes. Rewritten in C (`native/pick-file.c`).
- The file chooser could open larger than the screen, with its buttons out of reach.
- The dock did not come back when the pointer touched the last pixels of the screen edge.
## 0.8.0 — 2026-12-23
Sound
- Microphone: the sound system runs with real-time priority again (`rtkit` was missing, which caused crackling), and a noise filter
  (RNNoise) takes fan, keyboard and room noise out of the voice. It can be switched off; new page in Quick Settings with a choice of
  microphones and a 5-second test. Measured with recorded fan noise in a VM: pauses from −39 dB to silence, the voice changes by 1 dB.
- Screen recordings contain the sound of games and programs and, if wanted, the microphone. The colors are no longer washed out,
  a still screen no longer shifts sound and picture, and a second recording can start at once.

New
- App Store: 51 checked apps from Arch and Flathub, installed with one click and placed on the dock.
- Snipping tool (Super + Shift + S or Print): rectangle, window, whole screen, free shape, delay, recording. Pictures are copied and saved.
- Terminal: Ctrl + V pastes; Ctrl + C copies when text is selected and stops the program otherwise.
- 12 more themes (24 in total), each with its own wallpaper.
- New versions of Sputnik come from GitHub: App Store → Updates, or `sputnik upgrade`. A restore point is made first.

Fixed
- The check for system updates never worked, because `fakeroot` was missing.
- The wallpaper could stay black when the screen changed its size right after a theme change.
## 0.7.0 — 2026-12-15
- 41 desktop shortcuts, all changeable. Shortcuts with Alt + Shift work now.
- Clipboard history with search, pins and pictures.
- Window snapping, snap layouts, a new Alt + Tab, remembered window places, spring animations.
- Appearance Studio: 12 themes, 5 icon styles, light and dark by time, glass per surface.
- 21 kinds of widgets with a gallery and layouts per workspace.
- Grouped notifications with rules per program; wider search; launcher folders; workspaces can be added, removed and renamed.
## 0.6.3 — 2026-12-12
Dual boot in the installer ("Keep Windows and install next to it")
- Uses only space that no partition occupies (15 GB or more), on GPT disks with an EFI partition, started in UEFI mode. Existing
  partitions are never resized, formatted or changed: their table entries are compared afterwards; a failed attempt is undone.
- Shrinking Windows is left to Windows itself; the installer explains the steps when there is no room.
- Boot menu with Sputnik and Windows (8 s). A BitLocker Windows is started by the firmware ("BootNext"), so that its TPM check sees the
  usual start. The clock is kept in local time, as Windows does.
- Erasing a disk that has something on it is never preselected. Disks in use are shown instead of hidden.
- Boot menu wider: entries were cut off and the fifth one was out of sight. Tutorial video: `arch/tutorial/`.
## 0.6.2 — 2026-12-12
Memory
- Started from a flash drive, the system image is no longer copied into RAM (`copytoram=n`): −1281 MiB. archiso did that by itself
  on computers with more than ~3.5 GB; test VMs start from a virtual DVD, where it does not, so it was never seen.
- Files written in the live session go to a compressed disk in memory (`sputnik-livespace`, zram + ext4) instead of a tmpfs.
- Huge pages only for programs that ask for them: the shell takes ~155 instead of ~245 MiB.
- Shell and Sputnik apps: jemalloc settings instead of glibc ones that had no effect (Quickshell uses jemalloc).
- Compressed swap up to the size of the RAM (at most 4 GB), no read-ahead, earlier use.
- Live session: Firefox disk cache 64 MB, Spotify cache 256 MB (they are memory there).
- `sputnik memory` and Mission Control → Resource Inspector show where the memory is; file cache is listed apart.
- The storage widget says "Live session (in memory)" when that is what it shows.

Wi-Fi
- The password prompt lived in a row of the network list, and every change of signal strength rebuilt all rows. It is now a dialog
  of its own (`popups/WifiDialog.qml`, `common/WifiJoin.qml`). Show/hide, real progress, clear errors, retry, WPA3, Arabic.
- Networks without support here (company logins, WEP) say so instead of asking for a password that cannot work.
- A network that could not be joined leaves no half-finished entry behind.

Bluetooth
- Pairing with codes works (keyboards, phones, cars): the shell had no pairing agent. New helper `native/bluetooth.c`, which runs only
  while something is paired.
- Paired devices are trusted and connected at once; before, headphones paired but stayed silent and never came back by themselves.
- An adapter or Bluetooth service that appears after the desktop is noticed (before: "No adapter" until the next login), and its
  on/off state is right. A blocked adapter (airplane switch) is unblocked when Bluetooth is switched on.
- Errors are explained; searching starts and stops with the list; battery level; devices can be removed.
## 0.6.1 — 2026-12-11
- Minimise buttons of apps work (GTK, Firefox, Qt, the terminal). Hyprland drops that request; `native/app-bridge.c`, preloaded
  into session programs (14 KB), hands it to `Sputnik.app_minimize`.
- Title bars: Hyprland offers to draw them (KDE server-decoration protocol) and draws none, so GTK 3 windows without a header
  bar had none. The bridge hides that offer; GTK draws its own title bar inside the window.
- Terminal: xfce4-terminal replaces foot. foot draws its title bar outside its window, where Hyprland 0.57 neither places nor
  clicks it right. Same night palette and font, no menu bar; 22 MiB against foot's 7 MiB, only while a terminal is open.
- The terminal is always English, window and programs (Apps.qml, sputnik.lua, ~/.bashrc): Arabic program messages came out
  broken, because a terminal cannot join Arabic letters.
- Keyboard: English + Arabic by default, Alt + Shift switches; the top bar shows EN / ع.
- Live session: packages pacman downloads no longer stay in RAM (pacman hook, removed by the installer).
- Microphones: alsa-firmware and alsa-utils added (kernel drivers, SOF firmware, UCM profiles and Bluetooth headset support
  were already there).
## 0.6 Zero Gravity — 2026-12-11
No more lag in VMware, English and Arabic, Control Center with performance profiles, new boot animation, Download Station 2.0. Fixes: KNOWN_BUGS.md.
## 1.0 Arch Reborn — 2026-12-11
- New base: Arch Linux, Hyprland 0.57 (Lua), Quickshell 0.3. Replaces Debian 13 + KDE Plasma.
- Orbit shell: bar, dock, launchpad, search, quick settings, notifications, overview, widgets, lock, polkit prompt.
- Ten themes with original wallpapers; Chromatic Engine.
- Apps: Personalization, Mission Control, Software, Download Station, Constellations, Parallel Reality, Welcome, Installer. `sputnik` CLI.
- System Time Machine on Btrfs.
- VMware: GPU clients work (native shim); automatic software rendering without 3D.
