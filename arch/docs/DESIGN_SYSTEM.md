# Orbit Glass design system

- **Accent**: crimson `#e5384f` in the default theme, used for selection, active tiles, sliders and the star. Surfaces are not red.
- **Glass** (`ui/Glass.qml`): vertical gradient of elevated → surface at the theme's opacity (0.42–0.62), 1 px white border at 13 %,
  a light line along the top edge, compositor blur behind. Radius 18 (panels 24–28, widgets 20, cards 14, buttons 8–12).
- **Type**: Inter. 82/34/23/17/15/13/11 px, weights 450/540/620/640. Numbers in lists use tabular figures. JetBrains Mono for code.
- **Symbols**: Material Symbols Rounded (Apache-2.0), filled, weight 500, subset at build time to the glyphs in use.
- **App icons**: original rounded squares (`assets/gen/icons.py`), 112/128 px body, radius 29, top-lit edge.
- **Spacing**: 4 · 8 · 12 · 16 · 20 · 28. Widget padding 14–22.
- **Motion** (`common/Motion.qml`, `sputnik.lua`): arrive = fast start, long settle `(0.16, 1, 0.3, 1)`; leave `(0.4, 0, 0.7, 0.2)`.
  open 280 · close 200 · popup in 200 / out 160 · hover 130 · press 90 · workspace 320 · widget 230 · notification 210 · theme 340 ms.
  One setting scales all of it; "Reduce motion" turns it off.
- **Themes**: `rootfs/usr/share/sputnik/themes/themes.json`, ten themes, all tokens in one place.
- **Readability**: text is pushed lighter/darker until it reaches 5:1 on its surface (3.6:1 for secondary text).
