# ambxst-mods

just personal tweaks, fixes, and random stuff i made for my own [Ambxst](https://github.com/Axenide/Ambxst) setup. mostly keeping this here as a backup and so `ambxst mods` has somewhere clean to pull from. a lot of this assumes my config and other installed mods, so check the patches before using anything.

## mods

**fixes**
- [`notch-fixes`](mods/notch-fixes): notch fullscreen/hover state cleanup, shadow opacity gating, StackView/launcher sizing fixes, and quick-control active hover contrast
- [`capture-fixes`](mods/capture-fixes): fixes rapid screenshot / Google Lens re-trigger deadlocks and screenrecord focus leaks onto special workspaces
- [`clipboard-fix`](mods/clipboard-fix): clipboard click-to-copy fixes, preview open/drag actions, selection bounds, and list jitter
- [`skwd-wall-init`](mods/skwd-wall-init): forces `SkwdWall` init on startup so transitions work right away

**ui / utils**
- [`improved-launcher`](mods/improved-launcher): inline `qalc` math/units, calculator bridge, terminal run, and web search in the launcher
- [`improved-scrollbars`](mods/improved-scrollbars): styled scrollbars with smoother wheel/trackpad scrolling across panels
- [`editorial-lockscreen`](mods/editorial-lockscreen): custom lockscreen layout and unlock transition
- [`system-stats`](mods/system-stats): cpu / ram / swap pill in the bar
- [`notifications-island`](mods/notifications-island): notification center view in the notch (needs `drpezzer.roadie`)
- [`dashboard-calendar-agenda`](mods/dashboard-calendar-agenda): Control Centre calendar agenda panel (needs `community.calendar-integration`)
- [`notification-sound`](mods/notification-sound): plays a sound when notifications pop up
- [`audio-stream-follow`](mods/audio-stream-follow): moves active streams when switching the default audio device
- [`smooth-brightness`](mods/smooth-brightness): smoother brightness steps via `brightnessctl`
- [`lenovo-conservation`](mods/lenovo-conservation): battery conservation mode toggle in the bar battery menu (uses `~/.local/bin/bat-save`)
- [`zen-sync`](mods/zen-sync): syncs ambxst colors to Zen Browser's UI without modifying webpages

**personal**
- [`personal-tweaks`](mods/personal-tweaks): strips out the AI assistant sidebar/binds/settings, hides top-bar presets & tools buttons, lowers notification timeout to 2000ms

## install

```bash
ambxst mods install https://github.com/negative127/ambxst-mods/tree/main/mods/<name>
ambxst mods enable <id>
ambxst reload
```
