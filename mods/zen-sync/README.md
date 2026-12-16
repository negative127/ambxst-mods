# Zen Browser Sync

Syncs Ambxst's active theme (`~/.cache/ambxst/pywalzen.css` and `~/.cache/ambxst/colors.json`) to Zen Browser's UI by maintaining an `Ambxst` mod inside your Zen profile (`zen-themes.json`, `chrome/zen-themes/ambxst/chrome.css`, `chrome/zen-themes.css`). Does not modify web page styling.

## Install watcher (optional, recommended)

Without the watcher, Zen reloads updated colors when you open a new window or restart Zen (no popup window flash).

To make open Zen windows update silently within ~1s of a theme change:

```bash
sudo sh /home/negative/ambxst-mods/mods/zen-sync/payload/zen/install.sh
```

Restart Zen once after running it. Re-run after Zen package updates overwrite `/opt/zen-browser-bin`. Pass `--remove` to uninstall.
