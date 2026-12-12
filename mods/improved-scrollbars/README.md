# Improved Scrollbars

Unified, visible, and ergonomic modern scrollbars across Ambxst panels and widgets with smooth wheel acceleration, delta accumulation, and interactive hover expansion.

## Features

- **Ergonomic Sizing**: Smooth interactive expansion (8px idle → 12px hover/drag).
- **Smooth Wheel Acceleration**: Boosts scroll step to 75px per notch with an intelligent delta accumulator so fast wheel spins accelerate smoothly instead of getting choked or dampened by easing animations.
- **Subtle Background Track**: Visible track trough (`Colors.surface` / `Colors.outline`) for clear scroll boundary awareness.
- **High Contrast Thumb**: High-contrast theme-aware pill (`Styling.srItem("overprimary")`) clearly visible on OLED and dark themes.
- **Unified Across Ambxst**:
  - Notes Tab (Results list, note list, Markdown editor, Markdown preview)
  - Launcher App Search Results
  - Clipboard Tab (Main history list & options list) & Clipboard Preview
  - Controls Panels (Theme variant scroller, Mods main flickable, Color picker view, Wi-Fi networks, Bluetooth devices)
  - Overview Window & Presets Popup
  - Emoji & Tmux Tabs
  - Wallpapers (Scheme selector & Filter bar)

## Installation

```bash
ambxst mods update negative.improved-scrollbars
ambxst reload
```
