pragma Singleton

import QtQuick
import Quickshell
import qs.modules.services

Singleton {
    id: root

    readonly property string modId: "negative.notification-sound"

    property bool enabled: true
    property string soundPreset: "kde-theme"
    property string customSoundPath: ""
    property bool skipCalendar: true
    property bool playOnInternal: false

    function playFor(notif, isInternal, silent) {
        if (!root.enabled || silent)
            return;
        if (isInternal && !root.playOnInternal)
            return;

        const appName = notif?.appName ?? "";
        if (root.skipCalendar && appName === "Ambxst Calendar")
            return;

        const u = String(notif?.urgency ?? "").toLowerCase();
        const isCritical = (u === "2" || u === "critical");

        Quickshell.execDetached([
            "bash",
            Quickshell.shellDir + "/scripts/play-notification-sound.sh",
            root.soundPreset,
            root.customSoundPath,
            isCritical ? "1" : "0"
        ]);
    }

    function applySetting(key, value) {
        switch (key) {
        case "enabled":         root.enabled         = Boolean(value); break;
        case "soundPreset":     root.soundPreset     = String(value || "kde-theme"); break;
        case "customSoundPath": root.customSoundPath = String(value || ""); break;
        case "skipCalendar":    root.skipCalendar    = Boolean(value); break;
        case "playOnInternal":  root.playOnInternal  = Boolean(value); break;
        }
    }

    function applySettings(values) {
        if (!values) return;
        for (let k in values) root.applySetting(k, values[k]);
    }

    Component.onCompleted: {
        if (typeof ModsService !== "undefined" && typeof ModsService.getSettings === "function") {
            ModsService.getSettings(root.modId, (settings, error) => {
                if (!error && settings && settings.values)
                    root.applySettings(settings.values);
            });
        }
    }

    Connections {
        target: (typeof ModsService !== "undefined") ? ModsService : null
        function onSettingChanged(id, key, value) {
            if (id === root.modId) root.applySetting(key, value);
        }
    }
}
