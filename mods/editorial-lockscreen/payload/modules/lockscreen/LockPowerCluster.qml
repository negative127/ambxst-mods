pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.modules.theme
import qs.modules.components
import qs.modules.services

Item {
    id: root

    property bool confirmActions: true
    property string pendingActionId: ""
    property string pendingLabel: ""
    property string pendingCommand: ""
    property bool pendingDestructive: false
    property Item hoveredItem: null
    property string hoveredLabel: ""
    property real tipCenterX: root.width / 2

    property Item backdrop: null
    property real surfaceOpacity: 0.45
    property bool keepLive: false
    property bool pillShape: false

    readonly property real btnRadius: root.pillShape ? 16 : Math.max(4, pillBox.radius - 6)

    readonly property var actionsModel: [
        {
            id: "suspend",
            icon: Icons.suspend,
            label: I18n.t("powermenu.suspend"),
            command: "systemctl suspend",
            destructive: false
        },
        {
            id: "reboot",
            icon: Icons.reboot,
            label: I18n.t("powermenu.reboot"),
            command: "systemctl reboot",
            destructive: true
        },
        {
            id: "poweroff",
            icon: Icons.shutdown,
            label: I18n.t("powermenu.power_off"),
            command: "systemctl poweroff",
            destructive: true
        }
    ]

    height: 44
    implicitHeight: 44
    implicitWidth: pillBox.implicitWidth
    width: pillBox.width

    function clearTip() {
        tipCloseTimer.stop();
        root.hoveredItem = null;
        root.hoveredLabel = "";
    }

    function showTip(item, label) {
        tipCloseTimer.stop();
        root.hoveredItem = item;
        root.hoveredLabel = label;
        root.tipCenterX = item.mapToItem(root, item.width / 2, 0).x;
    }

    function hideTip(item) {
        if (root.hoveredItem === item)
            tipCloseTimer.restart();
    }

    function clearPending() {
        root.pendingActionId = "";
        root.pendingLabel = "";
        root.pendingCommand = "";
        root.pendingDestructive = false;
        confirmTimeout.stop();
        root.clearTip();
    }

    function executeCommand(cmd) {
        if (!cmd)
            return;
        Quickshell.execDetached(["bash", "-c", cmd]);
    }

    function triggerAction(action) {
        if (!root.confirmActions) {
            root.executeCommand(action.command);
            return;
        }
        if (root.pendingActionId === action.id) {
            const cmd = root.pendingCommand;
            root.clearPending();
            root.executeCommand(cmd);
            return;
        }
        root.clearTip();
        root.pendingActionId = action.id;
        root.pendingLabel = action.label;
        root.pendingCommand = action.command;
        root.pendingDestructive = action.destructive;
        confirmTimeout.restart();
    }

    Timer {
        id: tipCloseTimer
        interval: 65
        repeat: false
        onTriggered: {
            root.hoveredItem = null;
            root.hoveredLabel = "";
        }
    }

    Timer {
        id: confirmTimeout
        interval: 4000
        repeat: false
        onTriggered: root.clearPending()
    }

    // Gliding pass-through tooltip above pillBox
    LockTooltip {
        anchors.bottom: pillBox.top
        anchors.bottomMargin: 8
        backdrop: root.backdrop
        surfaceOpacity: Math.min(0.84, root.surfaceOpacity + 0.22)
        pillShape: root.pillShape
        tipText: root.hoveredLabel
        shown: root.hoveredLabel !== "" && root.pendingActionId === ""
        anchorCenterX: root.tipCenterX
        minX: -220
        maxRight: root.width
        floatOffset: 5
    }

    LockSurface {
        id: pillBox
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        backdrop: root.backdrop
        surfaceOpacity: root.surfaceOpacity
        keepLive: root.keepLive
        highlighted: pillHover.hovered || root.pendingActionId !== ""
        height: 44
        radius: root.pillShape ? 22 : Styling.radius(0)
        implicitHeight: 44
        implicitWidth: contentRow.implicitWidth + 12
        width: implicitWidth

        HoverHandler { id: pillHover }

        Behavior on implicitWidth {
            enabled: Config.animDuration > 0
            NumberAnimation {
                duration: Config.animDuration
                easing.type: Easing.OutExpo
            }
        }

        RowLayout {
            id: contentRow
            anchors.centerIn: parent
            spacing: 4

            Repeater {
                model: root.pendingActionId === "" ? root.actionsModel : []

                delegate: Rectangle {
                    id: btnRect
                    required property var modelData

                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    radius: root.btnRadius
                    color: btnHover.hovered
                        ? (modelData.destructive ? Colors.error : Colors.primary)
                        : Qt.rgba(1, 1, 1, 0.08)
                    border.width: btnHover.hovered ? 0 : 1
                    border.color: Qt.rgba(1, 1, 1, 0.08)

                    Behavior on color {
                        enabled: Config.animDuration > 0
                        ColorAnimation { duration: Config.animDuration / 3 }
                    }

                    HoverHandler {
                        id: btnHover
                        onHoveredChanged: {
                            if (hovered)
                                root.showTip(btnRect, btnRect.modelData.label);
                            else
                                root.hideTip(btnRect);
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: btnRect.modelData.icon
                        font.family: Icons.font
                        font.pixelSize: 16
                        color: btnHover.hovered
                            ? (btnRect.modelData.destructive ? Colors.overError : Colors.overPrimary)
                            : Colors.overBackground
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.triggerAction(btnRect.modelData)
                    }
                }
            }

            // Inline confirmation view
            RowLayout {
                visible: root.pendingActionId !== ""
                spacing: 6
                Layout.leftMargin: 6

                Text {
                    text: root.pendingLabel + "?"
                    font.family: Config.theme.font
                    font.pixelSize: Styling.fontSize(-1)
                    font.bold: true
                    color: Colors.overBackground
                }

                StyledRect {
                    id: confirmBtn
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    radius: root.btnRadius
                    variant: root.pendingDestructive
                        ? (confirmHover.hovered ? "errorfocus" : "error")
                        : (confirmHover.hovered ? "primaryfocus" : "primary")

                    HoverHandler { id: confirmHover }

                    Text {
                        anchors.centerIn: parent
                        text: Icons.accept
                        font.family: Icons.font
                        font.pixelSize: 15
                        color: confirmBtn.item
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const cmd = root.pendingCommand;
                            root.clearPending();
                            root.executeCommand(cmd);
                        }
                    }
                }

                Rectangle {
                    id: cancelBtn
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    radius: root.btnRadius
                    color: cancelHover.hovered ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.08)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.08)

                    HoverHandler { id: cancelHover }

                    Text {
                        anchors.centerIn: parent
                        text: Icons.cancel
                        font.family: Icons.font
                        font.pixelSize: 14
                        color: Colors.overBackground
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.clearPending()
                    }
                }
            }
        }
    }
}
