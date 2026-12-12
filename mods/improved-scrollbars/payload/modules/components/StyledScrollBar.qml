pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import qs.config
import qs.modules.theme

ScrollBar {
    id: root

    // Sizing properties
    property real thickness: 8
    property real hoverThickness: 14
    readonly property real currentThickness: (root.hovered || root.pressed) ? hoverThickness : thickness

    // Padding to ensure breathing room from outer edges
    padding: 0
    topPadding: orientation === Qt.Vertical ? 4 : 0
    bottomPadding: orientation === Qt.Vertical ? 4 : 0
    leftPadding: orientation === Qt.Horizontal ? 4 : 1
    rightPadding: orientation === Qt.Horizontal ? 4 : 2

    // Color properties
    property color thumbColor: Colors.overSurface
    property color thumbHoverColor: Colors.primary
    property color trackColor: Colors.surfaceContainerHighest !== undefined ? Colors.surfaceContainerHighest : Colors.surface
    property color trackBorderColor: Colors.outlineVariant !== undefined ? Colors.outlineVariant : Colors.outline

    // Opacity tuning - clear visibility on OLED & dark themes
    property real restingOpacity: 0.70
    property real hoverOpacity: 0.95
    property real pressedOpacity: 1.0
    property real trackRestingOpacity: 0.18
    property real trackHoverOpacity: 0.35

    // Trackpad and wheel boost multipliers
    property bool boostScroll: true
    property real trackpadMultiplier: 3.0
    property real mouseStepSize: 100

    // Continuous gesture accumulation state
    property real targetPos: 0
    property bool isAccumulating: false

    hoverEnabled: true
    policy: ScrollBar.AsNeeded

    implicitWidth: orientation === Qt.Vertical ? currentThickness : (parent ? parent.width : 100)
    implicitHeight: orientation === Qt.Horizontal ? currentThickness : (parent ? parent.height : 100)

    onPressedChanged: {
        if (pressed) {
            root.isAccumulating = false;
        }
    }

    Timer {
        id: resetTimer
        interval: 220
        onTriggered: root.isAccumulating = false
    }

    contentItem: Rectangle {
        id: thumb
        implicitWidth: root.orientation === Qt.Vertical ? root.currentThickness : 100
        implicitHeight: root.orientation === Qt.Horizontal ? root.currentThickness : 100

        radius: Math.min(width, height) / 2
        color: (root.hovered || root.pressed) ? root.thumbHoverColor : root.thumbColor
        opacity: root.size >= 1.0 ? 0 : (root.pressed ? root.pressedOpacity : (root.hovered ? root.hoverOpacity : root.restingOpacity))

        Behavior on implicitWidth {
            enabled: Config.animDuration > 0
            NumberAnimation { duration: Config.animDuration > 0 ? Config.animDuration / 2 : 120 }
        }
        Behavior on implicitHeight {
            enabled: Config.animDuration > 0
            NumberAnimation { duration: Config.animDuration > 0 ? Config.animDuration / 2 : 120 }
        }
        Behavior on opacity {
            enabled: Config.animDuration > 0
            NumberAnimation { duration: Config.animDuration > 0 ? Config.animDuration / 2 : 120 }
        }
        Behavior on color {
            enabled: Config.animDuration > 0
            ColorAnimation { duration: Config.animDuration > 0 ? Config.animDuration / 2 : 120 }
        }
    }

    background: Rectangle {
        id: track
        implicitWidth: root.orientation === Qt.Vertical ? root.currentThickness : 100
        implicitHeight: root.orientation === Qt.Horizontal ? root.currentThickness : 100

        radius: Math.min(width, height) / 2
        color: root.trackColor
        border.width: root.hovered ? 1 : 0
        border.color: root.trackBorderColor
        opacity: root.size >= 1.0 ? 0 : (root.hovered || root.pressed ? root.trackHoverOpacity : root.trackRestingOpacity)

        Behavior on implicitWidth {
            enabled: Config.animDuration > 0
            NumberAnimation { duration: Config.animDuration > 0 ? Config.animDuration / 2 : 120 }
        }
        Behavior on implicitHeight {
            enabled: Config.animDuration > 0
            NumberAnimation { duration: Config.animDuration > 0 ? Config.animDuration / 2 : 120 }
        }
        Behavior on opacity {
            enabled: Config.animDuration > 0
            NumberAnimation { duration: Config.animDuration > 0 ? Config.animDuration / 2 : 120 }
        }
        Behavior on border.width {
            enabled: Config.animDuration > 0
            NumberAnimation { duration: Config.animDuration > 0 ? Config.animDuration / 2 : 120 }
        }
    }

    function handleScrollWheel(event: var) {
        const f = root.parent as Flickable;
        if (!f) return;

        const isHoriz = root.orientation === Qt.Horizontal;
        const currentPos = isHoriz ? f.contentX : f.contentY;
        const origin = isHoriz ? (f.originX !== undefined ? f.originX : 0) : (f.originY !== undefined ? f.originY : 0);
        const minPos = origin;
        const maxPos = isHoriz
            ? Math.max(minPos, origin + f.contentWidth - f.width)
            : Math.max(minPos, origin + f.contentHeight - f.height);

        if (maxPos <= minPos) return;

        const aX = event.angleDelta ? event.angleDelta.x : 0;
        const aY = event.angleDelta ? event.angleDelta.y : 0;
        const pX = event.pixelDelta ? event.pixelDelta.x : 0;
        const pY = event.pixelDelta ? event.pixelDelta.y : 0;

        const angleDelta = isHoriz ? (aX !== 0 ? aX : aY) : aY;
        const pixelDelta = isHoriz ? (pX !== 0 ? pX : pY) : pY;

        if (angleDelta === 0 && pixelDelta === 0) return;

        const isMouse = Math.abs(angleDelta) >= 120;
        let delta = 0;

        if (pixelDelta !== 0) {
            delta = -pixelDelta * root.trackpadMultiplier;
        } else if (!isMouse) {
            // Trackpad continuous angle delta on Wayland / libinput
            delta = -(angleDelta / 8) * (root.trackpadMultiplier * 9.5);
        } else {
            // Discrete mouse wheel notch (±120)
            delta = -(angleDelta / 120) * root.mouseStepSize;
        }

        const base = root.isAccumulating ? root.targetPos : currentPos;
        const nextPos = Math.max(minPos, Math.min(base + delta, maxPos));

        root.targetPos = nextPos;
        root.isAccumulating = true;
        resetTimer.restart();

        // Avoid animation fight if Flickable has a Behavior on contentY
        const hadAnim = f.enableScrollAnimation !== undefined ? f.enableScrollAnimation : undefined;
        if (hadAnim !== undefined) f.enableScrollAnimation = false;

        if (isHoriz) {
            f.contentX = nextPos;
        } else {
            f.contentY = nextPos;
        }

        if (hadAnim !== undefined) f.enableScrollAnimation = hadAnim;

        event.accepted = true;
    }

    Component {
        id: whComp
        WheelHandler {
            target: null
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            blocking: true
            orientation: root.orientation
            onWheel: event => root.handleScrollWheel(event)
        }
    }

    Component.onCompleted: {
        const f = root.parent as Flickable;
        if (f && root.boostScroll) {
            if (f.maximumFlickVelocity < 8000) f.maximumFlickVelocity = 8000;
            if (f.flickDeceleration > 2500) f.flickDeceleration = 2500;
            whComp.createObject(f);
        }
    }
}
