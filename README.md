# Sputnik OS

[العربية](README.ar.md)

**A lightweight, space-themed Linux desktop with a glass look, built on Arch Linux and Hyprland.**

![Sputnik OS desktop with widgets](screenshots/desktop.jpg)

> ⚠️ Early and experimental. Tested mostly in virtual machines. Back up your files before installing.

## Features

- App Store with a hand-picked start page and all of Flathub; Windows programs through Bottles, AppImage files with a double click
- Privacy: disk encryption, firewall, encrypted website lookups, one page with everything that goes online
- One button for every update, signed Sputnik updates, and earlier versions in the start menu
- Snipping tool and screen recording with sound
- Microphone with noise removal
- 24 themes, 5 icon styles, light and dark modes, and full control of glass, blur and colors
- Familiar shortcuts, window snapping and clipboard history
- 21 kinds of desktop widgets
- English and Arabic, with a full right-to-left layout
- About 0.8 GB of memory used when idle (measured in a virtual machine)
- Reduced effects for computers without 3D graphics
- Restore points with Time Machine
- Your own profile photo, icons on the desktop and a Game Mode
- No AI features

## Screenshots

| Appearance | Arabic |
|---|---|
| ![Appearance settings](screenshots/appearance.jpg) | ![Sputnik OS in Arabic](screenshots/arabic.jpg) |
| **App Store** | **Snipping tool** |
| ![App Store](screenshots/app-store.jpg) | ![Snipping tool](screenshots/snipping-tool.jpg) |
| **Emerald Nebula, microphone** | **Sakura** |
| ![Emerald Nebula theme with the microphone page](screenshots/emerald-nebula.jpg) | ![Sakura theme](screenshots/sakura.jpg) |
| **Widget gallery** | **Snap layouts** |
| ![Widget gallery](screenshots/widget-gallery.jpg) | ![Snap layouts](screenshots/snap-layouts.jpg) |

## Download

ISO files and installation steps are on the [Releases page](../../releases/latest).

**Already have Sputnik?** From 0.8 on, open App Store → Updates, or type `sputnik upgrade`. From 0.6 or 0.7, use the command on the [Releases page](../../releases/latest).

## Build it yourself

You need Windows 11 with WSL 2, a Debian WSL distribution and about 9 GB of free space. In PowerShell:

```powershell
.\arch\Build-Sputnik-ZeroGravity.ps1
```

The build uses its own Arch Linux environment inside WSL and puts the ISO in your Downloads folder.

| Folder | Contents |
|---|---|
| `arch/rootfs` | the desktop: shell, apps, session and tools |
| `arch/assets` | wallpapers, icons, boot pictures and the scripts that draw them |
| `arch/iso` | the live image |
| `arch/native` | small C and C++ helpers |
| `arch/build` | build and update scripts |
| `arch/tests` | source checks and desktop tests |
| `arch/docs` | [architecture](arch/docs/ARCHITECTURE.md), [changelog](arch/docs/CHANGELOG.md), [known bugs](arch/docs/KNOWN_BUGS.md) |

## Feedback

Found a bug? Open an issue with your computer model and graphics card. Running `sputnik doctor` in the terminal gives useful details to include.

## License

Sputnik's own code is licensed under [GPL-3.0-or-later](LICENSE). Included software and fonts keep their own licenses.
