pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Widgets
import qs.config
import qs.modules.theme

ClippingRectangle {
    id: root

    clip: true
    antialiasing: true
    contentUnderBorder: true

    property Item backdrop: null
    property bool keepLive: false
    property real surfaceOpacity: 0.45
    property real borderOpacity: 0.14
    property bool highlighted: false
    property bool errorState: false
    property color tintColor: Colors.background

    property rect backdropRect: Qt.rect(0, 0, Math.max(1, width), Math.max(1, height))

    radius: Styling.radius(0)
    color: "transparent"

    function syncBackdropRect() {
        if (!root.backdrop || root.width <= 0 || root.height <= 0 || !root.visible)
            return;
        const tl = root.mapToItem(root.backdrop, 0, 0);
        const br = root.mapToItem(root.backdrop, root.width, root.height);
        const rx = Math.max(0, Math.min(root.backdrop.width - 1, tl.x));
        const ry = Math.max(0, Math.min(root.backdrop.height - 1, tl.y));
        const rw = Math.max(1, Math.min(root.backdrop.width - rx, br.x - tl.x));
        const rh = Math.max(1, Math.min(root.backdrop.height - ry, br.y - tl.y));
        root.backdropRect = Qt.rect(rx, ry, rw, rh);
    }

    onBackdropChanged: Qt.callLater(syncBackdropRect)
    onXChanged: Qt.callLater(syncBackdropRect)
    onYChanged: Qt.callLater(syncBackdropRect)
    onWidthChanged: Qt.callLater(syncBackdropRect)
    onHeightChanged: Qt.callLater(syncBackdropRect)
    onVisibleChanged: {
        if (visible)
            Qt.callLater(syncBackdropRect);
    }
    Component.onCompleted: Qt.callLater(syncBackdropRect)

    FrameAnimation {
        running: root.keepLive && root.visible && root.backdrop !== null
        onTriggered: root.syncBackdropRect()
    }

    Behavior on radius {
        enabled: Config.animDuration > 0
        NumberAnimation { duration: Config.animDuration / 4 }
    }

    // Vibrant frosted backdrop pass-through slice
    ShaderEffectSource {
        anchors.fill: parent
        visible: root.backdrop !== null && root.width > 0 && root.height > 0
        sourceItem: root.backdrop
        sourceRect: root.backdropRect
        live: true
        smooth: true
        hideSource: false
        recursive: false
    }

    // Translucent dark tint veil so foreground text/accents stay high-contrast
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: Qt.rgba(root.tintColor.r, root.tintColor.g, root.tintColor.b, root.surfaceOpacity)

        Behavior on color {
            enabled: Config.animDuration > 0
            ColorAnimation { duration: Config.animDuration / 2 }
        }
    }

    // Subtle specular glass sheen from top edge
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.07) }
            GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.015) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    // Crisp hairline border overlay (avoids ClippingRectangle edge artifacts)
    ClippingRectangle {
        z: 50
        anchors.fill: parent
        radius: root.radius
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        color: "transparent"
        border.width: 1
        border.color: {
            if (root.errorState)
                return Qt.rgba(Colors.error.r, Colors.error.g, Colors.error.b, 0.85);
            if (root.highlighted)
                return Qt.rgba(1, 1, 1, Math.min(0.32, root.borderOpacity + 0.14));
            return Qt.rgba(1, 1, 1, root.borderOpacity);
        }

        Behavior on border.color {
            enabled: Config.animDuration > 0
            ColorAnimation { duration: Config.animDuration / 2 }
        }
    }
}
