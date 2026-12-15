# Architecture

```
greetd ── greeter.qml (login)            systemd --user
   └─ sputnik-session ── Hyprland ──────── sputnik-session.target
        (env, vmwgfx shim)   │                 └─ sputnik-shell.service ── quickshell shell.qml   (ONE process: "Orbit")
                             │                         OnFailure → sputnik-shell-safe.service (safe.qml)
                             └─ sputnik.lua (motion, glass rules, keys, minimise)
applications: quickshell app-<name>.qml, one process per open window, none in the background
```
- `arch/iso/` archiso profile · `arch/rootfs/` files of the `sputnik-desktop` package · `arch/native/` C shim ·
  `arch/assets/` generated art (`gen/` scripts) · `arch/build/` build scripts.
- **Orbit shell** (`rootfs/usr/share/sputnik/shell`): `common/` singletons = the shared data model (one reader of `/proc`, one
  MPRIS/PipeWire/NetworkManager client, one notification server); `ui/` components; `bar/ dock/ desktop/ popups/ lock/`.
- **Settings**: `~/.config/sputnik/settings.json`, watched by the shell and by every app, so changes are live.
  `HyprSettings.qml` turns the compositor-related ones into `~/.config/sputnik/hypr.lua`.
- **User data** (notes, tasks, habits, shelf, constellations): `~/.local/share/sputnik/desktop.json`.
- **Blur**: compositor only. Widgets use *xray* (Hyprland's cached wallpaper blur). Panels blur what is really behind them.
- **Minimise**: Hyprland has no minimised state. Windows go to the hidden workspace `special:minimized`, remember their workspace,
  and come back through the dock. An app's own minimise button is dropped by Hyprland 0.57 (`CWindow::onUpdateState` reads only
  fullscreen and maximised), so `native/app-bridge.c` (LD_PRELOAD for session programs, set in sputnik.lua) sends it to
  `Sputnik.app_minimize(pid)` over Hyprland's socket. The same library hides `org_kde_kwin_server_decoration_manager` from
  programs: Hyprland offers server-side title bars and draws none, and GTK 3 believes the offer. Without it GTK draws its own.
- **Performance profile**: `Perf.qml` picks once per session: software rendering → Lite, under 3 GB RAM → Balanced, else Full.
- **Installed disk**: GPT with BIOS-boot + EFI + Btrfs (`@ @home @log @pkg @snapshots`), GRUB for both firmwares.
