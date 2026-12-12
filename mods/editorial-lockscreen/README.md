# Editorial Lockscreen

A **Centered Hero** lockscreen for Ambxst featuring macOS-style frosted pass-through glass (`LockSurface`), an open-glass auth bar, floating date & weather typography, gliding tooltips, focus-safe keyboard recovery, and blackout-free unlock transitions (`v1.5.0`).

## Features

- **Unified Concentric Shapes (`shapeStyle`):** Switch live in **Settings > Mods** between **Soft-Cornered Cards** (default — `20px`/`16px`/`12px` soft-cornered cards with concentric rounded-square thumbnails, avatars, and buttons) and **Full Stadium Pills** (half-height capsules with circular controls across every widget).
- **Floating Date & Weather Header (`LockClock`):** Clean date + clickable weather text floating over the bold `120px` hero clock with subtle drop shadow (no lock icon or enclosing pill), plus `clockFont` selector (`theme` / `roboto` / `sans` / `mono`).
- **Focus-Leading Frosted Auth Card (`LockAuthCard`):** `424×70` open-glass bar with deeper frosted dim hierarchy (`surfaceOpacity + 0.12`), bare `50×50` shell avatar (`~/.face.icon?${GlobalStates.avatarCacheBuster}`), open-glass password input, translucent `CAPS` chip, reveal toggle, `50×50` submit button, plus blank-click & keystroke focus recovery.
- **Balanced Media Card (`LockMediaCard`):** `320×62` frosted pass-through card with `42×42` artwork, hover play/pause, centered metadata + `3px` pill seek track, and `28×28` translucent transport buttons—toggleable between **Stacked Above Auth (Center)** and **Bottom-Left Corner**.
- **Gliding Pass-Through Tooltips (`LockTooltip`):** Center-anchored tooltips in `LockStatusStrip` and `LockPowerCluster` that smoothly morph width, glide horizontally between adjacent controls without right-edge snapping, and fade gently over `65ms` hover grace.
- **Blackout-Free Session <-> Lock Transitions:** Smooth unblur, unzoom (`1.04 -> 1.0`), and dim-lift unlock with snappy UI fade-out—eliminating fade-to-black flashes.
- **Transient Top-Center OSD (`LockOsd`):** Drops in cleanly on volume, mic mute, or brightness changes (absorbed from `negative.smooth-brightness`).
