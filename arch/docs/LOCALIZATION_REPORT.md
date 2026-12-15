# Localization report — 0.6

- **Texts:** 784 of 784 interface texts are in Arabic (`i18n/ar.txt`). The build stops if one is missing.
- **How:** Qt's own translation system. Texts are `qsTr("…")`; `i18n/make.py` builds a `.qm` file with `lrelease`; the 50-line C++ module
  `Sputnik.Native` loads it and switches the language live (QML alone cannot install a translator).
- **Right to left:** the whole layout mirrors (bar, dock, widgets, windows, sliders' labels, arrows). Transport buttons and progress of
  media keep their direction, as is usual.
- **Mixed text:** sizes such as "1.9 GB" inside Arabic sentences are isolated with Unicode marks so that they keep their order.
- **Dates:** Arabic month and day names; Latin digits by default, Arabic-Indic digits as an option.
- **Switching:** language button in the top bar, Control Center → Language and fonts, first-run window, login screen, installer, or
  `sputnik language ar`. Programs take the new language when they are opened next (`LANG=ar_BH.UTF-8`, generated in the image).
- **Keyboard:** English + Arabic, switched with Alt+Shift (or Caps Lock).
- **Fonts:** Inter + Noto Sans Arabic by default, IBM Plex Sans Arabic optional, JetBrains Mono for code. Only the weights in use are
  shipped (8 files), with their licences.

## Tested
Desktop, launchpad, quick settings, Control Center, Mission Control and Download Station in Arabic (screenshots); live switching both ways.

## Limits
- The translation was written by the developer, not reviewed by a second Arabic speaker.
- Firefox has its Arabic language pack; Thunar, Mousepad and the other programs use their own upstream translations.
- The terminal, command-line tools, boot menu and text-mode messages stay English on purpose.
- The text-mode emergency login is English.
