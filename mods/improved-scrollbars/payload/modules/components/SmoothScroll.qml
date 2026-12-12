pragma ComponentBehavior: Bound
import QtQuick

WheelHandler {
    id: root

    property Flickable flickable: parent as Flickable
    property real stepSize: 75
    property real touchpadMultiplier: 1.3
    property bool horizontal: false

    target: null
    enabled: flickable !== null
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

    property real targetPos: 0
    property bool isAccumulating: false

    Timer {
        id: resetTimer
        interval: 250
        onTriggered: root.isAccumulating = false
    }

    onWheel: event => {
        const f = root.flickable;
        if (!f) return;

        const isHoriz = root.horizontal;
        const currentPos = isHoriz ? f.contentX : f.contentY;
        const maxPos = isHoriz
            ? Math.max(0, f.contentWidth - f.width)
            : Math.max(0, f.contentHeight - f.height);

        if (maxPos <= 0) return;

        const hasPixelDelta = isHoriz ? (event.pixelDelta.x !== 0) : (event.pixelDelta.y !== 0);
        let delta = 0;

        if (hasPixelDelta) {
            const pDelta = isHoriz ? event.pixelDelta.x : event.pixelDelta.y;
            delta = -pDelta * root.touchpadMultiplier;
        } else {
            const aDelta = isHoriz
                ? (event.angleDelta.x !== 0 ? event.angleDelta.x : event.angleDelta.y)
                : event.angleDelta.y;
            if (aDelta === 0) return;
            delta = -(aDelta / 120) * root.stepSize;
        }

        const base = root.isAccumulating ? root.targetPos : currentPos;
        const nextPos = Math.max(0, Math.min(base + delta, maxPos));

        root.targetPos = nextPos;
        root.isAccumulating = true;
        resetTimer.restart();

        if (isHoriz) {
            f.contentX = nextPos;
        } else {
            f.contentY = nextPos;
        }

        event.accepted = true;
    }
}
