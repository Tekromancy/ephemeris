# Ephemeris — Observatory Dark Theme & Picture of the Day Plugin for Omarchy

[![Listed on Omarchy Theme Marketplace](https://themes.omarchy.org/badge-logo.svg)](https://themes.omarchy.org/themes/ephemeris)

**Ephemeris** (*Greek: "of the day" & astronomical daily sky table*) is an Observatory Dark desktop theme and native Quickshell bar widget for [Omarchy](https://omarchy.org) (4.5 / 4.6+ Quattro) that frames daily 4K/5K Earth, deep-space, and fine-art photography.

![Ephemeris Preview](preview.png)

## Quick Install (Theme + Top-Bar Widget)

Because `Tekromancy/ephemeris` includes both the declarative root theme assets (`colors.toml`, `backgrounds/`, `preview.png`) and the Omarchy 4.6+ Quickshell plugin contract (`manifest.json`, `BarWidget.qml`, `Panel.qml`), you can install either or both directly from this repository:

```bash
# 1. Install and activate the Observatory Dark theme (installs as 'ephemeris')
omarchy theme install https://github.com/Tekromancy/ephemeris
omarchy theme set ephemeris

# 2. Add and enable the Quickshell Picture-of-the-Day bar widget
omarchy plugin add https://github.com/Tekromancy/ephemeris --enable
```

### Full Desktop Integration (`bindings.lua`, `Super + Space` Menu & `systemd` Timers)

To also wire the `ephemeris` CLI into `~/.local/bin`, add Hyprland shortcuts to `~/.config/hypr/bindings.lua` (visible in `Super + K`), add **Style → Ephemeris** to `Super + Space`, and enable the daily `systemd --user` sync timer:

```bash
git clone https://github.com/Tekromancy/ephemeris.git
cd ephemeris
./install.sh
```

`./install.sh` prompts before touching user dotfiles (pass `--yes` for non-interactive setup, `--with-rotation` for 3-hour wallpaper cycling, and `--adapt-colors` for automatic Aether palette extraction).

## Daily Wallpaper Feeds (Zero API Keys Required)

Ordered so **Bing Picture of the Day** always leads `#1` when cycling via `Super + Ctrl + W` or the bar widget:

1. `bing` — **Bing Picture of the Day** (4K `_UHD.jpg` + photographer copyright)
2. `nasa_apod` — **NASA Astronomy Picture of the Day** (`science.nasa.gov` WP REST + RSS fallback; auto-skips video days)
3. `nasa_iotd` — **NASA Image of the Day** (official mission & telescope releases)
4. `nasa_earth` — **NASA Earth Observatory** (daily orbital satellite photography)
5. `wikimedia` — **Wikimedia Commons Picture of the Day** (4K rasterized even for TIFF/SVG originals)
6. `eso_webb` — **ESA/Webb & ESO Southern Observatory** deep-space releases
7. `artic` — **Art Institute of Chicago** Open Access daily landscape masterwork
8. `cma` — **Cleveland Museum of Art** Open Access CC0 4K landscape paintings
9. `spotlight` — **Windows Spotlight 4K** daily landscape photography
10. `wallhaven` *(optional)* — **Wallhaven Top-of-the-Day** (`16:9`/`16:10` 1440p+ SFW)

Oversized 8K–14K telescope and museum scans are normalized to `<= 5120px` single-frame `.webp` in `~/.config/omarchy/backgrounds/ephemeris/` to stay safely below Qt6's 6K WebP decode ceiling.

## Quickshell Bar Widget & Configure

- **Horizontal & Vertical Bars**: Displays `󰋩  <Source>: <Photo Title>` on horizontal bars and compact `󰋩` on vertical bars, adapting cleanly to transparent Omarchy 4.6 bars via `WidgetButton`.
- **Interactions**:
  - **Hover**: Full photo title, source, date, resolution, credit, and story excerpt.
  - **Left-click**: Opens the **Observatory & Favorites Popout Panel** (`Panel.qml`) with a 16:9 live local thumbnail, **Today / Favorites** tab switcher (one-click re-activation of any keeper saved in `~/Pictures/Ephemeris/`), keyboard hotkeys (`←`/`→`, `1`–`9`, `F`, `O`, `S`, `T`, `R`), and **Favorite**, **Story**, **Sync**, **Tint**, and **Reset Tint** controls.
  - **Middle-click or Scroll wheel**: Cycles next/previous Picture of the Day with desktop notifications.
  - **Right-click**: Toggles the native Omarchy `Style > Ephemeris` menu (or triggers an info notification).
- **Move bar section**:
  ```bash
  omarchy bar move com.tekromancy.ephemeris --section centerEnd
  ```

## Hyprland Keybindings (`~/.config/hypr/bindings.lua`)

| Shortcut | Action |
| :--- | :--- |
| `Super + Alt + E` | Open Ephemeris POTD menu (`Style > Ephemeris`) |
| `Super + Ctrl + Alt + W` | Next Picture of the Day |
| `Super + Ctrl + Alt + Shift + W` | Previous Picture of the Day |
| `Super + Alt + I` | Show active photo title, source & credit notification |
| `Super + Alt + O` | Open active photo's full story in browser |

## Palette Overview (`colors.toml`)

| Role | Hex | Description |
| :--- | :--- | :--- |
| `background` | `#0d1117` | Deep observatory slate |
| `darker_background` | `#05070a` | Obsidian frame chrome |
| `foreground` | `#d8dee9` | Crisp starlight text |
| `accent` / `cyan` | `#7dcfff` | Celestial airglow cyan |
| `blue` | `#7aa2f7` | Orbital cobalt |
| `magenta` | `#bb9af7` | Emission nebula violet |
| `green` | `#73daca` | Sub-polar aurora mint |
| `yellow` | `#e0af68` | Solar gold |
| `red` | `#f7768e` | Hydrogen-alpha rose |

Run `ephemeris adapt` anytime to dynamically extract `colors.toml` from the active photo via Omarchy's `aether` CLI, and `ephemeris reset-colors` to restore **Observatory Dark**.

## Dependencies

- Python 3.11+ (pre-installed on Arch Linux / Omarchy)
- Optional WebP encoders for 5K WebP downscaling (gracefully falls back to native JPEG/PNG if absent): `libwebp` (`cwebp`), `imagemagick` (`magick`), `python-pillow`, or `ffmpeg` (`omarchy-pkg-add libwebp imagemagick`).
- `libnotify` (`notify-send`, standard on Omarchy) for desktop notifications.

## Removal

```bash
omarchy plugin remove com.tekromancy.ephemeris
omarchy theme remove ephemeris
# If optional dotfiles/timers were installed via ./install.sh:
./uninstall.sh
```

## License

MIT — Copyright (c) 2026 Joshua Cox ([Tekromancy](https://github.com/Tekromancy))
