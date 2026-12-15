# Reference shells studied for 0.6

Read on 2026-12-11 from shallow clones (nothing from them is installed). Ideas were taken; **no source code was copied**.

| Project (commit) | Licence | What it does well | What Sputnik took |
|---|---|---|---|
| caelestia-dots/shell (795e435) — motion | GPL-3.0 | One progress value per panel drives position and opacity; content is loaded only while it is visible or closing; named motion types instead of loose numbers | Content unloads 320 ms after closing; every duration comes from one `Motion` object; "arrive" and "leave" curves differ |
| noctalia-dev/noctalia-shell (52bfe44) — glass, customisation | MIT | Version 5 is **no longer QML**: a C++ scene graph with a strict order of state → layout → paint, all images decoded off the main thread | State changes and painting are kept apart; pictures load asynchronously with a fixed decode size. Rewriting in C++ was not justified: our shell idles at about 1 % of a core |
| end-4/dots-hyprland (cbd6bd0) — interaction | GPL-3.0 | Dock items keyed by application id, so one new window does not rebuild the dock; `blur.xray` on | Same keyed model; cached ("xray") blur for panels in Balanced |
| AvengeMedia/DankMaterialShell (e473533) — system integration | MIT | Data services count their users and stop when nobody looks; a real right-to-left language service | Reference-counted `/proc` reader, extended with Freeze Behind; right-to-left as a property of the language, not of single widgets |
| mel-edo/awesome-setup (de3637e) | none stated | Small Quickshell bar and launcher | nothing: without a licence its code cannot be used |
