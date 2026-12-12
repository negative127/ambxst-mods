# Notifications Island

Expands the Dynamic Island / Notch into a dedicated spacious Notifications Center (`680×420`), keeping notifications readable with multi-line bodies, images, action buttons, and filtering.

## Features
- **Dedicated Notch Module (`notifications`):** Open/toggle via `ambxst run notifications` (bindable as a custom command in **Settings → Keybinds**).
- **Control Centre Integration:** Adds a Notifications bell button (with unread dot & DND indicator) to the left rail of the Dashboard above Settings, plus a context-aware Back button (`←`) to return straight to the Control Centre.
- **Notch Bell Fix:**
  - Left-click toggles the Notifications Island; Right-click or Middle-click toggles Do Not Disturb.
  - Fixes the Notch bell staying stuck on static `Colors.error` red when `trueMatugenIcons` is off—unread bells now follow `Colors.primary` dynamically with your wallpaper/palette, and DND uses `Colors.outline`.
- **Shortcuts Inside View:**
  - `Esc`: Clear filter (if non-empty) or dismiss
  - `Alt+Left` / `Backspace` (when not filtering): Back to Control Centre (if opened from there)
  - `Ctrl+F` or `/`: Focus notification filter
  - `Ctrl+D`: Toggle Do Not Disturb
  - `Ctrl+L`: Clear all notifications
