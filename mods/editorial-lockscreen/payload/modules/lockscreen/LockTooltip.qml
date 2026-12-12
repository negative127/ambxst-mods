pragma ComponentBehavior: Bound
import QtQuick
import qs.config
import qs.modules.theme

LockSurface {
    id: tip

    property string tipText: ""
    property bool shown: false
    property real anchorCenterX: 0
    property real minX: -400
    property real maxRight: 0
    property real floatOffset: 5
    property bool pillShape: false

    property string displayedText: ""
    property bool trackMotion: false

    readonly property real targetWidth: Math.max(40, labelItem.implicitWidth + 24)
    readonly property real computedX: {
        const desired = anchorCenterX - (targetWidth / 2);
        return Math.max(minX, Math.min(maxRight - targetWidth, desired));
    }

    surfaceOpacity: 0.68
    keepLive: opacity > 0
    radius: pillShape ? 15 : Math.max(4, Styling.radius(-6))

    height: 30
    implicitHeight: 30
    width: targetWidth
    implicitWidth: targetWidth
    x: computedX

    opacity: (shown && displayedText !== "") ? 1 : 0
    visible: opacity > 0 && displayedText !== ""
    scale: (shown && displayedText !== "") ? 1.0 : 0.96

    onTipTextChanged: {
        if (tipText !== "")
            displayedText = tipText;
    }

    onShownChanged: {
        if (shown && tipText !== "") {
            displayedText = tipText;
            Qt.callLater(() => {
                if (tip.shown)
                    tip.trackMotion = true;
            });
        }
    }

    onOpacityChanged: {
        if (opacity <= 0 && !shown) {
            displayedText = "";
            trackMotion = false;
        }
    }

    transform: Translate {
        y: (tip.shown && tip.displayedText !== "") ? 0 : tip.floatOffset

        Behavior on y {
            enabled: Config.animDuration > 0
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
    }

    Behavior on opacity {
        enabled: Config.animDuration > 0
        NumberAnimation {
            duration: 150
            easing.type: Easing.OutCubic
        }
    }

    Behavior on scale {
        enabled: Config.animDuration > 0
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    Behavior on width {
        enabled: tip.trackMotion && tip.opacity > 0.05 && Config.animDuration > 0
        NumberAnimation {
            duration: 145
            easing.type: Easing.OutCubic
        }
    }

    Behavior on x {
        enabled: tip.trackMotion && tip.opacity > 0.05 && Config.animDuration > 0
        NumberAnimation {
            duration: 145
            easing.type: Easing.OutCubic
        }
    }

    Text {
        id: labelItem
        anchors.centerIn: parent
        text: tip.displayedText
        textFormat: Text.PlainText
        font.family: Config.theme.font
        font.pixelSize: Styling.fontSize(-2)
        font.bold: true
        color: Colors.overBackground
    }
}
