# Performance report — Zero Gravity 0.6, measured 2026-12-11

Host: Ryzen 5 PRO 4650U (Radeon graphics), VMware Workstation 26 on Windows 11 with Hyper-V active. 1.0 and 0.6 in the same VM settings.

## Animation: how late the picture is (time from submitting a frame to the host finishing it, 1920×1080, median / worst)
| First 500 ms of… | 1.0 | 0.6 Balanced | 0.6 Full Glass | 0.6 Ultra Lite |
|---|---|---|---|---|
| Launchpad open | 151–234 / 484 ms | 13 / 58 ms | 9–10 / 25 ms | 3 / 25 ms |
| Launchpad close | 155–167 / 529 ms | 26–35 / 72 ms | 11–12 / 21 ms | 3 / 12 ms |
| Quick settings open | 133–141 / 238 ms | 8–9 / 29 ms | 7–8 / 20 ms | 0.5–2.5 / 15 ms |
| Workspace switch | 223–290 / 367 ms | 14–16 / 30 ms | 9–12 / 19 ms | 3–4 / 14 ms |
| Terminal close | 235–291 / 421 ms | 14 / 24 ms | 10–11 / 18 ms | 3–4 / 10 ms |

Balanced was measured first, while the host was busier; it is not really slower than Full Glass.
Without the kernel's vblank switch (fallback pacing, as on VirtualBox): median 11–29 ms.

## Commands
Focus, workspace and key actions now reach the compositor through its socket: 2–6 ms. Before, each started a program: ~110 ms here.

## Idle
| | Target | Measured |
|---|---|---|
| Ultra Lite, 2 GB, 2 cores, no 3D: memory | 600–900 MB | **0.69 GB** |
| same: compositor CPU while idle | low | **7 % of a core** (1.0: **171 %**) |
| Balanced, 4 GB VM: memory, fresh start | 800–1300 MB | **0.98 GB** live, **0.99 GB** installed with the Welcome window open |
| Full Glass, 4 GB VM: memory | 1.3–1.8 GB | 1.15 GB |
| Idle CPU of the whole machine: Balanced / Full / Ultra Lite | 0–2 % | 1.4 / 1.4 / 0.9 % |

## Start-up (virtual machine)
| | 1.0 | 0.6 |
|---|---|---|
| Live, 4 cores, 3D | 18–20 s | 17.9 s |
| Live, 2 cores, no 3D, BIOS: graphical target | 51 s | 48 s (before two useless services were removed; not measured again) |
| Installed | 11.2 s | 42.6 s **while an ISO was being built on the same computer**: not comparable |

## Not measured
Frame rates on physical hardware · power use · 1 GB memory · application launch times · installed start-up on an idle host.

## Memory, 0.6.1 (measured 2026-12-11, dev image, `tests/ram.sh`, proportional set size)
| Machine (VMware) | State | Used (total − available) | Biggest programs |
|---|---|---|---|
| 4 GB, 3D | idle, Welcome open | 969 MiB | Quickshell 334 (shell 195 + Welcome 141), Hyprland 122, Xwayland 33 |
| 2 GB, no 3D (Ultra Lite) | idle, Welcome open | 696 MiB | Hyprland 205, Quickshell 195 |
| 2 GB, no 3D | idle, Welcome closed | 628 MiB | Hyprland 201, shell 134 |
| 2 GB, no 3D | terminal + Files + Firefox (start page) | 1211 MiB, 746 MiB still available, zram 2 MiB | Firefox 643 (10 processes), Hyprland 211, shell 128, terminal 22, Files 19 |

- Terminal: xfce4-terminal 22 MiB against foot's 7 MiB, only while open (foot cannot get a working title bar under Hyprland 0.57).
- `libapp-bridge.so` is 14 KB and runs no process of its own.
- Live session: packages pacman downloads no longer stay in RAM (hook tested: cache 0 files after an install).
- Firefox, tried and not shipped: its own software renderer (no change: it already avoids Mesa's), no spare content process
  (−25…35 MiB, but new tabs open slower). Shipped: `browser.tabs.unloadOnLowMemory`, which costs nothing until RAM runs low.
- Not changed: each Sputnik app is its own Quickshell process (~140 MiB while open, R15).

## Memory, 0.6.2 (measured 2026-12-12; VMware; `tests/mem.sh`; used = total − available)
Started like a flash drive (the image as a disk, not as a virtual DVD), 5 GB, 4 cores, 3D:
| State | 0.6.1 | 0.6.2 |
|---|---|---|
| Idle, Welcome open | 2258 MiB | **844 MiB** |
| Spotify (start page, no account) + Firefox with 4 websites | 4089 MiB | **2350 MiB** |
| of that: copy of the system image | 1281 | 0 |
| of that: files of the session | 713 | 362 (676 MiB of files) |
| Processor while idle / with both programs open | 0.3 % / 1.3 % | 0.4 % / 1.5 % |

Installed on a disk, 4 GB: idle with Welcome **855 MiB**; Spotify + Firefox **1949 MiB**.

| Shell memory after using every panel, 40 s later | MiB | processor time for the same actions |
|---|---|---|
| 0.6.1 (huge pages always) | 245 | 3.0 s |
| huge pages on request | 154–158 | 3.2 s |
| + jemalloc settings (shipped) | 145 | 3.2–3.4 s |

Tried, not shipped: protecting the shell from being swapped (`MemoryLow`), `lru_gen/min_ttl_ms`: no clear gain. Huge pages make no
difference for Firefox and Spotify.

### 2 GB, 2 cores, no 3D, live (the hardest case)
Idle: 769 → 643 MiB. With Spotify and Firefox (4 websites) both open the processor draws everything and is the limit:
| | 0.6.1 | 0.6.2 |
|---|---|---|
| Time the desktop needs to answer, 5 (0.6.1) and 12 (0.6.2) tries | 22.4, 89.3, 16.6, 0.4, 0.5 s | mostly 0.25–1.9 s; longest 8.8 s, in a second run 3.3 s |
One of the two programs at a time is comfortable; both at once works, with pauses while they start.

### Leak test (`tests/leak.sh`: every panel, theme, language, window, settings, again and again)
| | start | after the rounds | at rest |
|---|---|---|---|
| before the fix, 60 rounds | 1537 MiB | 3256 MiB | 3191 MiB |
| after it, 50 rounds | 1515 MiB | 1527 MiB | **1501 MiB** |
The leak was in Mesa's VMware driver (see ROOT_CAUSE_ANALYSIS.md), in graphics buffers that no program shows as its own.

Not measured: physical computers; Spotify with an account and music playing; 1 GB of memory; temperature.
