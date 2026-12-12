# Smooth Brightness Implementation Guide

This guide walks through creating and installing the **Smooth Brightness** mod for the [Ambxst Desktop Environment](https://github.com/Axenide/Ambxst), as well as implementing the same smooth step logic via standalone window manager keybindings.

---

## 1. Overview & How It Works

By default, Ambxst adjusts brightness in instantaneous 5% jumps (`±0.05`). 

This mod intercepts brightness adjustment calls in Ambxst's `Brightness.qml` service:
- **Internal / Non-DDC Screens:** Instead of a single 5% step, it spawns a quick background subshell that steps brightness by 1% five times with a 10ms (`sleep 0.01`) delay:
  ```bash
  for i in 1 2 3 4 5; do brightnessctl -q s 1%+; sleep 0.01; done
  ```
  Total duration is ~50ms across 5 micro-increments, providing a fluid hardware fade.
- **State Synchronization:** Once the loop completes, it triggers `monitor.silentRefresh()` to sync Ambxst's UI slider/OSD with the actual hardware value.
- **DDC / External Screens:** Kept at standard 5% jumps to avoid saturating high-latency I2C/DDC communication buses.

---

## 2. Prerequisites

Ensure `brightnessctl` is installed on your Linux system and your user has permissions to modify backlight:

```bash
# Arch Linux
sudo pacman -S brightnessctl

# Fedora
sudo dnf install brightnessctl

# Ubuntu / Debian
sudo apt install brightnessctl

# Ensure your user belongs to the video or input group (if required by your distro)
sudo usermod -aG video $USER
```

---

## 3. Ambxst Mod Implementation (Recommended)

### Step 3.1: Create Directory Structure

Create a directory for the mod:

```bash
mkdir -p smooth-brightness/patches
cd smooth-brightness
```

### Step 3.2: Create Mod Manifest (`ambxst.mod.json`)

Create `ambxst.mod.json`:

```json
{
  "$schema": "https://raw.githubusercontent.com/Axenide/Ambxst/dev/docs/mods/manifest.schema.json",
  "manifestVersion": 1,
  "id": "user.smooth-brightness",
  "name": "Smooth Brightness",
  "version": "1.0.0",
  "description": "Makes brightness adjustments smooth and fluid when using brightnessctl.",
  "license": "MIT",
  "author": "YourName",
  "compatibility": {
    "api": 1,
    "ambxst": ">=1.0.0"
  },
  "operations": [
    {
      "type": "patch",
      "source": "patches/brightness.patch"
    },
    {
      "type": "patch",
      "source": "patches/lockscreen-osd.patch"
    }
  ]
}
```

*(Replace `"id"` and `"author"` with your own identifier if desired).*

### Step 3.3: Create the Patches

#### 1. Brightness Service Patch (`patches/brightness.patch`)

Create `patches/brightness.patch`:

```diff
--- a/modules/services/Brightness.qml
+++ b/modules/services/Brightness.qml
@@ -63,21 +63,21 @@
         const focusedName = AxctlService.focusedMonitor.name;
         const monitor = monitors.find(m => focusedName === m.screen.name);
         if (monitor)
-            monitor.setBrightness(monitor.brightness + 0.05);
+            monitor.adjustSmooth(true);
     }
 
     function decreaseBrightness(): void {
         const focusedName = AxctlService.focusedMonitor.name;
         const monitor = monitors.find(m => focusedName === m.screen.name);
         if (monitor)
-            monitor.setBrightness(monitor.brightness - 0.05);
+            monitor.adjustSmooth(false);
     }
 
     function increaseAll(): void {
         for (let i = 0; i < monitors.length; i++) {
             const mon = monitors[i];
             if (mon && mon.ready)
-                mon.setBrightness(mon.brightness + 0.05);
+                mon.adjustSmooth(true);
         }
     }
 
@@ -85,7 +85,7 @@
         for (let i = 0; i < monitors.length; i++) {
             const mon = monitors[i];
             if (mon && mon.ready)
-                mon.setBrightness(mon.brightness - 0.05);
+                mon.adjustSmooth(false);
         }
     }
 
@@ -248,6 +248,20 @@
             if (monitor.ready) {
                 root.brightnessChanged(monitor.brightness, monitor.screen);
             }
+        }
+
+        readonly property Process smoothProc: Process {
+            onExited: monitor.silentRefresh()
+        }
+
+        function adjustSmooth(up: bool): void {
+            if (isDdc) {
+                setBrightness(brightness + (up ? 0.05 : -0.05));
+                return;
+            }
+            const sign = up ? "1%+" : "1%-";
+            smoothProc.command = ["sh", "-c", "for i in 1 2 3 4 5; do brightnessctl -q s " + sign + "; sleep 0.01; done"];
+            smoothProc.running = true;
         }
 
         function initialize() {
@@ -512,8 +526,12 @@
             for (let i = 0; i < targets.length; ++i) {
                 const mon = targets[i];
                 if (!mon || !mon.ready) continue;
-                const target = Math.max(0.01, Math.min(1, mon.brightness + delta));
-                mon.setBrightness(target);
+                if (!mon.isDdc && (delta === 0.05 || delta === -0.05)) {
+                    mon.adjustSmooth(delta > 0);
+                } else {
+                    const target = Math.max(0.01, Math.min(1, mon.brightness + delta));
+                    mon.setBrightness(target);
+                }
             }
         }
 
```

#### 2. Lockscreen OSD Overlay Patch (`patches/lockscreen-osd.patch`)

Under Wayland (`ext-session-lock-v1`), normal desktop layer-shell overlay windows are suppressed while locked. To display on-screen indicators when adjusting brightness or volume while the screen is locked, `LockScreen.qml` embeds an OSD popup listening to `Brightness` and `Audio` signals:

Create `patches/lockscreen-osd.patch`:

```diff
--- a/modules/lockscreen/LockScreen.qml
+++ b/modules/lockscreen/LockScreen.qml
@@ -14,6 +14,7 @@
 import qs.modules.widgets.dashboard.widgets
+import qs.modules.services
 import qs.config
 
 // Lock surface UI - shown on each screen when locked
 WlSessionLockSurface {
     id: root
 
     property bool startAnim: false
     property bool authenticating: false
     property string errorMessage: ""
     property int failLockSecondsLeft: 0
+
+    // Lockscreen OSD Overlay
+    property real osdValue: 0
+    property bool osdMuted: false
+    property string osdIndicator: "volume"
+    property bool osdVisible: false
+
+    Timer {
+        id: osdHideTimer
+        interval: 2500
+        onTriggered: root.osdVisible = false
+    }
+
+    Connections {
+        target: Audio
+        function onVolumeChanged(volume, muted, node) {
+            root.osdValue = volume;
+            root.osdMuted = muted;
+            root.osdIndicator = "volume";
+            root.osdVisible = true;
+            osdHideTimer.restart();
+        }
+        function onMicVolumeChanged(volume, muted, node) {
+            root.osdValue = volume;
+            root.osdMuted = muted;
+            root.osdIndicator = "mic";
+            root.osdVisible = true;
+            osdHideTimer.restart();
+        }
+    }
+
+    Connections {
+        target: Brightness
+        function onBrightnessChanged(value, screen) {
+            if (!screen || !root.screen || screen.name === root.screen.name || Brightness.syncBrightness) {
+                root.osdValue = value;
+                root.osdMuted = false;
+                root.osdIndicator = "brightness";
+                root.osdVisible = true;
+                osdHideTimer.restart();
+            }
+        }
+    }
@@ -792,6 +837,137 @@
         corner: RoundCorner.CornerEnum.BottomRight
         z: 100
     }
+
+    // Lockscreen OSD Display
+    StyledRect {
+        id: lockscreenOsdRect
+        variant: "popup"
+        z: 150
+        anchors.horizontalCenter: parent.horizontalCenter
+        anchors.bottom: parent.bottom
+        anchors.bottomMargin: Config.lockscreen.position === "top" ? 100 : 148
+        implicitWidth: 220
+        implicitHeight: 52
+        radius: Styling.radius(16)
+
+        opacity: root.osdVisible ? 1 : 0
+        visible: root.osdVisible || opacity > 0
+        scale: root.osdVisible ? 1 : 0.95
+
+        Behavior on opacity {
+            enabled: Config.animDuration > 0
+            NumberAnimation {
+                duration: Config.animDuration
+                easing.type: Easing.OutQuart
+            }
+        }
+
+        Behavior on scale {
+            enabled: Config.animDuration > 0
+            NumberAnimation {
+                duration: Config.animDuration
+                easing.type: Easing.OutBack
+            }
+        }
+
+        RowLayout {
+            anchors.fill: parent
+            anchors.leftMargin: 12
+            anchors.rightMargin: 24
+            anchors.topMargin: 8
+            anchors.bottomMargin: 8
+            spacing: 14
+
+            Text {
+                id: osdIconText
+                text: {
+                    if (root.osdIndicator === "volume") {
+                        return Audio.volumeIcon(root.osdValue, root.osdMuted);
+                    } else if (root.osdIndicator === "mic") {
+                        return root.osdMuted ? Icons.micSlash : Icons.mic;
+                    } else {
+                        return Icons.sun;
+                    }
+                }
+                font.family: Icons.font
+                font.pixelSize: 22
+                color: Colors.overBackground
+                Layout.alignment: Qt.AlignVCenter
+
+                rotation: root.osdIndicator === "brightness" ? (root.osdValue * 180) : 0
+                scale: root.osdIndicator === "brightness" ? (0.8 + (root.osdValue * 0.2)) : 1
+
+                Behavior on rotation {
+                    enabled: Config.animDuration > 0
+                    NumberAnimation {
+                        duration: Config.animDuration
+                        easing.type: Easing.OutQuart
+                    }
+                }
+
+                Behavior on scale {
+                    enabled: Config.animDuration > 0
+                    NumberAnimation {
+                        duration: Config.animDuration
+                        easing.type: Easing.OutQuart
+                    }
+                }
+            }
+
+            ColumnLayout {
+                Layout.fillWidth: true
+                Layout.alignment: Qt.AlignVCenter
+                spacing: 0
+
+                RowLayout {
+                    Layout.fillWidth: true
+                    spacing: 0
+
+                    Text {
+                        text: {
+                            if (root.osdIndicator === "volume")
+                                return I18n.t("osd.volume");
+                            if (root.osdIndicator === "mic")
+                                return I18n.t("osd.mic");
+                            if (root.osdIndicator === "brightness")
+                                return I18n.t("osd.brightness");
+                            return "";
+                        }
+                        font.family: Config.theme.font
+                        font.pixelSize: 15
+                        font.bold: false
+                        color: Colors.overBackground
+                        Layout.alignment: Qt.AlignBottom
+                    }
+
+                    Item {
+                        Layout.fillWidth: true
+                    }
+
+                    Text {
+                        text: Math.round(root.osdValue * 100)
+                        font.family: Config.theme.font
+                        font.pixelSize: 15
+                        font.bold: false
+                        color: Colors.overBackground
+                        Layout.alignment: Qt.AlignBottom
+                    }
+                }
+
+                StyledSlider {
+                    Layout.fillWidth: true
+                    Layout.preferredHeight: 12
+                    value: root.osdValue
+                    wavy: false
+                    enabled: false
+                    thickness: 3
+                    handleSpacing: 0
+                    progressColor: root.osdMuted ? Colors.outline : Styling.srItem("overprimary")
+                    backgroundColor: Qt.rgba(Colors.overBackground.r, Colors.overBackground.g, Colors.overBackground.b, 0.2)
+                }
+            }
+        }
+    }
 
     // Initialize when component is created (when lock becomes active)

### Step 3.4: Install & Enable the Mod

From the `smooth-brightness` directory (or pointing to its path):

```bash
# 1. Install the mod package
ambxst mods install .

# 2. Enable the mod
ambxst mods enable user.smooth-brightness

# 3. Reload Ambxst to apply changes
ambxst reload
```

---

## 4. Standalone Shell Script Implementation (Alternative)

If you want the same behavior mapped directly to your window manager keybinds (e.g. Hyprland, Sway, or i3) without Ambxst:

### Step 4.1: Create `smooth-brightness.sh`

Place this script in `~/.local/bin/smooth-brightness.sh`:

```bash
#!/usr/bin/env bash
action="$1"

for ((i = 0; i < 5; i++)); do
  if [ "$action" = "up" ]; then
    brightnessctl -q s 1%+
  elif [ "$action" = "down" ]; then
    brightnessctl -q s 1%-
  fi
  sleep 0.01
done
```

Make it executable:
```bash
chmod +x ~/.local/bin/smooth-brightness.sh
```

### Step 4.2: Bind to Keys

#### In Hyprland (`~/.config/hypr/hyprland.conf`):
```ini
bindle = , XF86MonBrightnessUp,   exec, ~/.local/bin/smooth-brightness.sh up
bindle = , XF86MonBrightnessDown, exec, ~/.local/bin/smooth-brightness.sh down
```

#### In Sway / i3 (`~/.config/sway/config`):
```ini
bindsym --locked XF86MonBrightnessUp   exec ~/.local/bin/smooth-brightness.sh up
bindsym --locked XF86MonBrightnessDown exec ~/.local/bin/smooth-brightness.sh down
```

---

## 5. Summary of Key Elements

| Component | Purpose |
| :--- | :--- |
| `for i in 1..5; sleep 0.01` | Micro-stepping (1% per 10ms) creates perceptual smoothness without noticeable latency. |
| `!monitor.isDdc` | Protects external monitors on slow I2C buses from command saturation. |
| `monitor.silentRefresh()` | Queries current hardware state back into Ambxst's QML UI model without resetting control state. |
| `destroy()` | Cleans up the dynamic `Quickshell.Io.Process` QML object immediately upon exit. |
