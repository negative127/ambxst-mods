import QtQuick
import qs.modules.services

QtObject {
    id: root

    readonly property string modId: "negative.editorial-lockscreen"

    property real blurAmount: 0.36
    property real dimOpacity: 0.28
    property real surfaceOpacity: 0.45
    property string clockFont: "theme"
    property string shapeStyle: "cards"
    property bool showSeconds: false
    property string mediaPosition: "stacked"
    property bool confirmPowerActions: true

    function applySetting(key, value) {
        switch (key) {
        case "blurAmount": {
            const parsed = Number(value);
            if (!isNaN(parsed))
                root.blurAmount = Math.max(0.0, Math.min(1.0, parsed));
            break;
        }
        case "dimOpacity": {
            const parsed = Number(value);
            if (!isNaN(parsed))
                root.dimOpacity = Math.max(0.0, Math.min(0.85, parsed));
            break;
        }
        case "surfaceOpacity": {
            const parsed = Number(value);
            if (!isNaN(parsed))
                root.surfaceOpacity = Math.max(0.15, Math.min(0.90, parsed));
            break;
        }
        case "clockFont": {
            const f = String(value || "theme");
            root.clockFont = ["theme", "roboto", "sans", "mono"].includes(f) ? f : "theme";
            break;
        }
        case "shapeStyle": {
            const s = String(value || "cards");
            root.shapeStyle = (s === "pills") ? "pills" : "cards";
            break;
        }
        case "showSeconds":
            root.showSeconds = Boolean(value);
            break;
        case "mediaPosition": {
            const mode = String(value || "stacked");
            root.mediaPosition = (mode === "corner") ? "corner" : "stacked";
            break;
        }
        case "confirmPowerActions":
            root.confirmPowerActions = Boolean(value);
            break;
        }
    }

    function applySettings(values) {
        if (!values)
            return;
        for (const k in values)
            root.applySetting(k, values[k]);
    }

    Component.onCompleted: {
        if (typeof ModsService !== "undefined" && typeof ModsService.getSettings === "function") {
            ModsService.getSettings(root.modId, (settings, error) => {
                if (!error && settings && settings.values)
                    root.applySettings(settings.values);
            });
        }
    }

    property Connections settingsConnections: Connections {
        target: (typeof ModsService !== "undefined") ? ModsService : null
        function onSettingChanged(id, key, value) {
            if (id === root.modId)
                root.applySetting(key, value);
        }
    }
}
