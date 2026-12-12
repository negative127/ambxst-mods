# System Stats Pill

Adds a configurable, native system stats pill to the Ambxst bar, placed to the left of the system tray.

## Features

- **Ring gauges**: a thin round-capped progress ring per metric with a tinted icon inside, in the same style as the battery indicator.
- **Live System Metrics**: Real-time CPU usage, RAM usage, and Swap memory usage parsed efficiently from `/proc/stat` and `/proc/meminfo`.
- **Configurable**:
  - Toggle individual stats (CPU, RAM, Swap) ON or OFF.
  - Choose display order (CPU -> RAM -> Swap, RAM -> CPU, Swap -> RAM -> CPU, or fully custom comma-separated order).
  - Configurable update interval (500ms - 10000ms).
  - **Show Usage Numbers**: turn the percentages off to keep only the icons (the pill shrinks to fit; exact values stay in the hover tooltip).
  - **Icon Colors**: wallpaper colors (default; primary/tertiary/secondary from the matugen palette, updating live on wallpaper change), a single wallpaper accent, or fixed red/cyan/magenta hues.
- **Interactive**:
  - Hover tooltip displays exact GiB and percentages.
  - Left-click opens/toggles the Dashboard Metrics tab.
  - Right-click launches system monitor (`plasma-systemmonitor`).
- **Responsive**: Adapts to horizontal and vertical bar layouts.

## Installation

```bash
ambxst mods install /home/negative/ambxst-mods/mods/system-stats
ambxst mods enable negative.system-stats
ambxst reload
```
