# Known bugs and limits — 0.6
| ID | Problem | Status |
|---|---|---|
| R2 | Arch's Quickshell was built for Qt 6.12.0, Arch ships 6.12.1. It warns about crashes; the only crashes seen were our own bug (fixed) | upstream |
| R3 | `native/vm-graphics.c` works around Hyprland + VMware (dma-buf handles) | workaround |
| R4 | Arch is rolling: an update can break the Lua config or QML. Make a Time Machine snapshot first | by design |
| R7 | Without 3D the compositor crashes once at start and is restarted with software rendering; the screen is black for that moment | by design |
| R8 | In VMware, Ctrl+Alt (which frees the mouse) may stay "held" in the guest; letters then act as shortcuts. Press Ctrl and Alt once | VMware |
| R9 | On a software renderer rounded pictures have square corners, and animations are off | by design |
| R10 | xdg-desktop-portal-hyprland crashes when the login screen closes; no effect seen | upstream |
| R11 | VMware runs slower while Windows "Memory Integrity" (Hyper-V) is on | Windows setting |
| R12 | Arabic texts were not reviewed by a second speaker | open |

## Fixed in 0.6
Lag in VMware · blur without a GPU · keyboard lost after clicking the desktop · duplicate app windows · boot animation and boot menu
pictures destroyed by the build · live package keyring · black desktop after a fast re-login · English-only interface (R6).

## Fixed in 0.6.1
Minimise buttons of apps did nothing · the terminal and other GTK windows without a header bar had no title bar (no buttons,
could not be dragged) · Arabic program messages broken in the terminal · no Alt + Shift switch to Arabic by default · packages
downloaded in the live session stayed in RAM.

## Known in 0.6.1
| ID | Problem | Status |
|---|---|---|
| R13 | Ctrl + Alt + Shift + arrow (move a window to the next workspace) also switches the keyboard layout, because Alt + Shift is held. Tested in the VM | fixed in 0.7 |
| R14 | Programs that draw their title bar outside their window get no usable one under Hyprland 0.57 (tested: foot; libdecor and winit apps draw theirs the same way: NOT TESTED). Super + drag moves them | upstream |
| R15 | Every Sputnik app (Welcome, Control Center, ...) is a Quickshell process of its own: ~45 MiB more each while open since 0.6.2 (before: ~140) | open |

## Fixed in 0.6.2
10 GB of memory used in the live session · Wi-Fi password prompt closing while typing · Bluetooth pairing with codes, headphones not
connecting or returning, late adapters · graphics memory lost with each panel in VMware · window title running into the clock on
narrow screens · faint line across large Sputnik stars.

## Known in 0.6.3
| ID | Problem | Status |
|---|---|---|
| R21 | Dual boot needs UEFI + GPT + free space made in Windows. Other Linux systems stay bootable from the firmware's boot menu only | by design |
| R22 | A big Windows update can put Windows first again: choose Sputnik in the firmware's boot menu (F12) or order | Windows |

## Known in 0.6.2
| ID | Problem | Status |
|---|---|---|
| R16 | The live session needs the flash drive to stay plugged in (the system is no longer copied into memory). `copytoram=y` in the boot menu brings the old way back | by design |
| R17 | Files of the live session still live in memory, compressed, and are gone after shutting down. Installing ends that | by design |
| R18 | Wi-Fi with a company login (802.1X) or WEP cannot be set up in the dialog; `nmtui` in the terminal can | open |
| R19 | NetworkManager stores Wi-Fi passwords in files only root can read, as on every Linux desktop; the disk is not encrypted | by design |
| R20 | `native/vm-context.c` works around Mesa's VMware driver | workaround |

## Known in 0.8.0
| ID | Problem | Status |
|---|---|---|
| R30 | The microphone filter and the recorder were tested in virtual machines with a simulated microphone, NOT on real laptops or headsets | needs reports |
| R31 | Updates of Sputnik were protected by HTTPS and a checksum only | fixed in 0.9.0 (signed) |
| R32 | Of the 51 apps in the store, all were checked to exist; only a few were installed and started (FileZilla, Disks, LocalSend). Games: NOT TESTED | needs reports |
| R33 | Apps from Flathub bring their own libraries: the first one downloads several hundred MB | by design |
| R34 | Android Studio, Steam and other large programs need far more free space than a small Sputnik partition has | by design |

## Known in 0.9.0
| ID | Problem | Status |
|---|---|---|
| R40 | The NVIDIA driver offer was only tested with a made-up card: NOT TESTED on real hardware. Cards before GTX 16 / RTX 20 are not supported by Arch's driver | needs reports |
| R41 | The random Wi-Fi address was NOT TESTED: virtual machines have no Wi-Fi | needs reports |
| R42 | The report of 1.5 to 2 GB memory could not be reproduced in a VM (0.8.0: about 820 MB idle). "Report a problem" lists what uses it | needs the report of that computer |
| R43 | With the firewall on, a hotspot made with NetworkManager gives other devices no address: switch the firewall off for it | open |
| R44 | The start screen for the disk password only knows the English keyboard | by design |
| R45 | Encryption can only be chosen while installing; /boot itself is not encrypted | by design |
| R46 | Going back from the boot menu needs Btrfs and a restore point; systems with /boot on its own partition keep only a few kernels | by design |
| R47 | Windows programs: Bottles does not run everything (Photoshop, Office, games with strict cheat protection) | by design |
