pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.theme
import qs.modules.services

LockSurface {
    id: root

    property var targetScreen: null
    property bool lockActive: true
    property bool pillShape: false

    property real osdValue: 0
    property bool osdMuted: false
    property string osdIndicator: "volume"
    property bool osdVisible: false

    surfaceOpacity: 0.52
    radius: root.pillShape ? 24 : Styling.radius(0)
    width: 248
    height: 48
    implicitWidth: 248
    implicitHeight: 48

    opacity: (root.osdVisible && root.lockActive) ? 1 : 0
    visible: opacity > 0 || (root.osdVisible && root.lockActive)
    scale: (root.osdVisible && root.lockActive) ? 1 : 0.94

    property real slideY: (root.osdVisible && root.lockActive) ? 0 : -14
    onSlideYChanged: root.syncBackdropRect()
    onScaleChanged: root.syncBackdropRect()
    transform: Translate {
        y: root.slideY
    }

    Behavior on opacity {
        enabled: Config.animDuration > 0
        NumberAnimation { duration: Config.animDuration; easing.type: Easing.OutQuart }
    }

    Behavior on scale {
        enabled: Config.animDuration > 0
        NumberAnimation { duration: Config.animDuration; easing.type: Easing.OutBack }
    }

    Behavior on slideY {
        enabled: Config.animDuration > 0
        NumberAnimation { duration: Config.animDuration; easing.type: Easing.OutExpo }
    }

    Timer {
        id: osdHideTimer
        interval: 2500
        onTriggered: root.osdVisible = false
    }

    Connections {
        target: Audio
        function onVolumeChanged(volume, muted, node) {
            if (!root.lockActive)
                return;
            root.osdValue = volume;
            root.osdMuted = muted;
            root.osdIndicator = "volume";
            root.osdVisible = true;
            osdHideTimer.restart();
        }
        function onMicVolumeChanged(volume, muted, node) {
            if (!root.lockActive)
                return;
            root.osdValue = volume;
            root.osdMuted = muted;
            root.osdIndicator = "mic";
            root.osdVisible = true;
            osdHideTimer.restart();
        }
    }

    Connections {
        target: Brightness
        function onBrightnessChanged(value, screen) {
            if (!root.lockActive)
                return;
            if (!screen || !root.targetScreen || screen.name === root.targetScreen.name || Brightness.syncBrightness) {
                root.osdValue = value;
                root.osdMuted = false;
                root.osdIndicator = "brightness";
                root.osdVisible = true;
                osdHideTimer.restart();
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 18
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        spacing: 12

        Text {
            text: {
                if (root.osdIndicator === "volume")
                    return Audio.volumeIcon(root.osdValue, root.osdMuted);
                if (root.osdIndicator === "mic")
                    return root.osdMuted ? Icons.micSlash : Icons.mic;
                return Icons.sun;
            }
            font.family: Icons.font
            font.pixelSize: 20
            color: root.osdMuted ? Colors.outline : Styling.srItem("overprimary")
            Layout.alignment: Qt.AlignVCenter

            rotation: root.osdIndicator === "brightness" ? (root.osdValue * 180) : 0
            scale: root.osdIndicator === "brightness" ? (0.82 + (root.osdValue * 0.18)) : 1

            Behavior on rotation {
                enabled: Config.animDuration > 0
                NumberAnimation { duration: Config.animDuration; easing.type: Easing.OutQuart }
            }

            Behavior on scale {
                enabled: Config.animDuration > 0
                NumberAnimation { duration: Config.animDuration; easing.type: Easing.OutQuart }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    text: {
                        if (root.osdIndicator === "volume")
                            return I18n.t("osd.volume");
                        if (root.osdIndicator === "mic")
                            return I18n.t("osd.mic");
                        if (root.osdIndicator === "brightness")
                            return I18n.t("osd.brightness");
                        return "";
                    }
                    font.family: Config.theme.font
                    font.pixelSize: Styling.fontSize(-1)
                    font.bold: true
                    color: Colors.overBackground
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: Math.round(root.osdValue * 100) + "%"
                    font.family: Config.theme.font
                    font.pixelSize: Styling.fontSize(-1)
                    font.bold: true
                    color: Colors.overBackground
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 6

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 4
                    radius: 2
                    color: Qt.rgba(1, 1, 1, 0.14)

                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, root.osdValue))
                        height: parent.height
                        radius: parent.radius
                        color: root.osdMuted ? Colors.outline : Styling.srItem("overprimary")

                        Behavior on width {
                            enabled: Config.animDuration > 0
                            NumberAnimation { duration: Math.max(80, Config.animDuration / 3); easing.type: Easing.OutCubic }
                        }
                    }
                }
            }
        }
    }
}
