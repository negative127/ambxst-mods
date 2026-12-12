pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import qs.modules.theme
import qs.modules.components
import qs.modules.services
import qs.modules.globals
import qs.config
import "./NotificationGroup.qml"

Item {
    id: root

    implicitWidth: 680
    implicitHeight: 420
    focus: true

    property var cascadeItems: []
    property int cascadeIndex: -1
    property bool allExpanded: true
    property string filterText: ""

    signal setAllExpanded(bool expanded)

    readonly property var filteredAppNames: {
        const apps = Notifications.appNameList || [];
        const q = filterText.trim().toLowerCase();
        if (q === "")
            return apps;
        const result = [];
        for (let i = 0; i < apps.length; i++) {
            const appName = apps[i];
            if (appName.toLowerCase().includes(q)) {
                result.push(appName);
                continue;
            }
            const group = Notifications.groupsByAppName[appName];
            const notifs = group?.notifications ?? [];
            let matched = false;
            for (let j = 0; j < notifs.length; j++) {
                const n = notifs[j];
                if (!n)
                    continue;
                const summary = (n.summary || "").toLowerCase();
                const body = (n.body || "").toLowerCase();
                if (summary.includes(q) || body.includes(q)) {
                    matched = true;
                    break;
                }
            }
            if (matched)
                result.push(appName);
        }
        return result;
    }

    Connections {
        target: GlobalStates
        function onNotificationsOpenChanged() {
            if (GlobalStates.notificationsOpen) {
                Notifications.hideAllPopups();
                Qt.callLater(() => root.forceActiveFocus());
            } else {
                root.filterText = "";
                filterField.focus = false;
            }
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            if (root.filterText !== "") {
                root.filterText = "";
                filterField.focus = false;
                root.forceActiveFocus();
            } else {
                GlobalStates.notificationsOpenedFromDashboard = false;
                Visibilities.setActiveModule("");
            }
            event.accepted = true;
        } else if ((event.key === Qt.Key_Backspace && !filterField.activeFocus) || (event.key === Qt.Key_Left && (event.modifiers & Qt.AltModifier))) {
            if (GlobalStates.notificationsOpenedFromDashboard) {
                GlobalStates.notificationsOpenedFromDashboard = false;
                Visibilities.setActiveModule("dashboard");
                event.accepted = true;
            }
        } else if ((event.key === Qt.Key_F && (event.modifiers & Qt.ControlModifier)) || (event.key === Qt.Key_Slash && !filterField.activeFocus)) {
            if (Notifications.list.length > 0 || root.filterText !== "") {
                filterField.forceActiveFocus();
                event.accepted = true;
            }
        } else if (event.key === Qt.Key_D && (event.modifiers & Qt.ControlModifier)) {
            Notifications.silent = !Notifications.silent;
            event.accepted = true;
        }
    }

    Shortcut {
        sequence: "Ctrl+L"
        enabled: GlobalStates.notificationsOpen
        onActivated: root.discardAllWithAnimation()
    }

    function goBackOrDashboard() {
        GlobalStates.notificationsOpenedFromDashboard = false;
        Visibilities.setActiveModule("dashboard");
    }

    function discardAllWithAnimation() {
        if (Notifications.list.length === 0)
            return;

        const children = notificationList.contentItem.children;
        if (children.length === 0) {
            Notifications.discardAllNotifications();
            return;
        }

        cascadeItems = [];
        for (let i = 0; i < children.length; i++) {
            if (children[i] && children[i].destroyWithAnimation) {
                cascadeItems.push(children[i]);
            }
        }

        if (cascadeItems.length === 0) {
            Notifications.discardAllNotifications();
            return;
        }

        cascadeIndex = cascadeItems.length - 1;
        cascadeTimer.restart();
    }

    Timer {
        id: cascadeTimer
        interval: 60
        repeat: true
        onTriggered: {
            if (root.cascadeIndex >= 0) {
                const item = root.cascadeItems[root.cascadeIndex];
                if (item && item.destroyWithAnimation) {
                    item.destroyWithAnimation(true);
                }
                root.cascadeIndex--;
            } else {
                stop();
                root.cascadeItems = [];
                discardAllTimer.interval = Config.animDuration + 50;
                discardAllTimer.restart();
            }
        }
    }

    Timer {
        id: discardAllTimer
        interval: Config.animDuration + 50
        repeat: false
        onTriggered: Notifications.discardAllNotifications()
    }

    StyledRect {
        id: mainPane
        anchors.fill: parent
        variant: "pane"
        radius: Styling.radius(4)
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 6
            spacing: 6

            // Header bar
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.preferredHeight: 36
                Layout.minimumHeight: 36
                Layout.maximumHeight: 36
                spacing: 4

                // Back to Control Centre (or jump to Control Centre)
                StyledRect {
                    id: backButton
                    variant: backMouse.pressed ? "primary" : (backMouse.containsMouse ? "focus" : "internalbg")
                    Layout.preferredWidth: 36
                    Layout.fillHeight: true
                    radius: Styling.radius(0)

                    Text {
                        anchors.centerIn: parent
                        text: GlobalStates.notificationsOpenedFromDashboard ? Icons.arrowLeft : Icons.widgets
                        font.family: Icons.font
                        font.pixelSize: 18
                        color: backMouse.pressed ? backButton.itemColor : Colors.overBackground
                    }

                    MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.goBackOrDashboard()

                        StyledToolTip {
                            visible: backMouse.containsMouse
                            tooltipText: GlobalStates.notificationsOpenedFromDashboard ? "Back to Control Centre" : "Open Control Centre"
                        }
                    }
                }

                // Title & status pill
                StyledRect {
                    id: titleRect
                    variant: "internalbg"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Styling.radius(0)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Text {
                            text: I18n.t("notifications.panel_title")
                            font.family: Config.defaultFont
                            font.pixelSize: Config.theme.fontSize
                            font.weight: Font.Bold
                            color: titleRect.item
                        }

                        // Count pill
                        StyledRect {
                            visible: Notifications.list.length > 0
                            variant: "primary"
                            radius: Styling.radius(-4)
                            implicitWidth: countText.implicitWidth + 12
                            implicitHeight: 20

                            Text {
                                id: countText
                                anchors.centerIn: parent
                                text: root.filterText.trim() !== "" ? (root.filteredAppNames.length + "/" + Notifications.appNameList.length) : String(Notifications.list.length)
                                font.family: Config.defaultFont
                                font.pixelSize: Styling.fontSize(-3)
                                font.weight: Font.Bold
                                color: Styling.srItem("primary")
                            }
                        }

                        // DND active pill
                        StyledRect {
                            visible: Notifications.silent
                            variant: "focus"
                            radius: Styling.radius(-4)
                            implicitWidth: dndPillText.implicitWidth + 12
                            implicitHeight: 20

                            Text {
                                id: dndPillText
                                anchors.centerIn: parent
                                text: "DND"
                                font.family: Config.defaultFont
                                font.pixelSize: Styling.fontSize(-3)
                                font.weight: Font.Bold
                                color: Colors.outline
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }
                    }
                }

                // Expand / Collapse all groups
                StyledRect {
                    id: expandAllButton
                    visible: Notifications.appNameList.length > 0
                    variant: expandAllMouse.containsMouse ? "focus" : "internalbg"
                    Layout.preferredWidth: 36
                    Layout.fillHeight: true
                    radius: Styling.radius(0)

                    Text {
                        anchors.centerIn: parent
                        text: root.allExpanded ? Icons.caretDoubleUp : Icons.caretDoubleDown
                        font.family: Icons.font
                        font.pixelSize: 16
                        color: Colors.overBackground
                    }

                    MouseArea {
                        id: expandAllMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.allExpanded = !root.allExpanded;
                            root.setAllExpanded(root.allExpanded);
                        }

                        StyledToolTip {
                            visible: expandAllMouse.containsMouse
                            tooltipText: root.allExpanded ? "Collapse all groups" : "Expand all groups"
                        }
                    }
                }

                // Do Not Disturb toggle
                StyledRect {
                    id: dndToggle
                    variant: Notifications.silent ? "primary" : (dndHover.containsMouse ? "focus" : "internalbg")
                    Layout.preferredWidth: 36
                    Layout.fillHeight: true
                    radius: Notifications.silent ? Styling.radius(-4) : Styling.radius(0)

                    readonly property color dndItem: Notifications.silent ? itemColor : Colors.primary

                    Text {
                        anchors.centerIn: parent
                        text: Notifications.silent ? Icons.bellZ : Icons.bell
                        font.family: Icons.font
                        font.pixelSize: 18
                        color: dndToggle.dndItem
                    }

                    MouseArea {
                        id: dndHover
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        hoverEnabled: true
                        onClicked: Notifications.silent = !Notifications.silent

                        StyledToolTip {
                            visible: dndHover.containsMouse
                            tooltipText: Notifications.silent ? "Do Not Disturb: On (Ctrl+D)" : "Do Not Disturb: Off (Ctrl+D)"
                        }
                    }
                }

                // Clear all button
                StyledRect {
                    id: clearButton
                    readonly property string accent: "tertiary"
                    readonly property bool hasItems: Notifications.list.length > 0
                    variant: (hasItems && broomHover.pressed) ? accent : ((hasItems && broomHover.containsMouse) ? "focus" : "internalbg")
                    Layout.preferredWidth: 36
                    Layout.fillHeight: true
                    radius: Styling.radius(0)
                    opacity: hasItems ? 1.0 : 0.4

                    readonly property color clearItem: (hasItems && broomHover.pressed) ? itemColor : (hasItems ? Colors.tertiary : Colors.outline)

                    Text {
                        anchors.centerIn: parent
                        text: Icons.broom
                        font.family: Icons.font
                        font.pixelSize: 18
                        color: clearButton.clearItem
                    }

                    MouseArea {
                        id: broomHover
                        anchors.fill: parent
                        enabled: clearButton.hasItems
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        hoverEnabled: true
                        onClicked: root.discardAllWithAnimation()

                        StyledToolTip {
                            visible: broomHover.containsMouse && clearButton.hasItems
                            tooltipText: "Clear all notifications (Ctrl+L)"
                        }
                    }
                }
            }

            // Filter bar (shown when notifications exist or filter has text)
            StyledRect {
                id: filterContainer
                visible: Notifications.list.length > 0 || root.filterText !== ""
                variant: filterField.activeFocus ? "focus" : "internalbg"
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.preferredHeight: 34
                Layout.minimumHeight: 34
                Layout.maximumHeight: 34
                radius: Styling.radius(0)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 8
                    spacing: 8

                    Text {
                        text: Icons.info
                        visible: false
                    }

                    TextInput {
                        id: filterField
                        Layout.fillWidth: true
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: Config.defaultFont
                        font.pixelSize: Styling.fontSize(-1)
                        color: Colors.overBackground
                        selectionColor: Colors.primary
                        selectedTextColor: Styling.srItem("primary")
                        clip: true
                        text: root.filterText
                        onTextChanged: root.filterText = text

                        Keys.onEscapePressed: event => {
                            if (text !== "") {
                                text = "";
                                root.forceActiveFocus();
                            } else {
                                GlobalStates.notificationsOpenedFromDashboard = false;
                                Visibilities.setActiveModule("");
                            }
                            event.accepted = true;
                        }

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: "Filter by app, title, or message… (Ctrl+F)"
                            font.family: Config.defaultFont
                            font.pixelSize: Styling.fontSize(-1)
                            color: Colors.outline
                            visible: filterField.text === "" && !filterField.activeFocus
                        }
                    }

                    StyledRect {
                        visible: root.filterText !== ""
                        variant: clearFilterMouse.containsMouse ? "focus" : "transparent"
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        radius: Styling.radius(-4)

                        Text {
                            anchors.centerIn: parent
                            text: Icons.cancel
                            font.family: Icons.font
                            font.pixelSize: 12
                            color: Colors.outline
                        }

                        MouseArea {
                            id: clearFilterMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                filterField.text = "";
                                root.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            // Notifications list clipped cleanly inside rounded card
            ClippingRectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "transparent"
                radius: Styling.radius(0)
                clip: true

                Flickable {
                    id: listFlickable
                    anchors.fill: parent
                    contentWidth: width
                    contentHeight: notificationList.contentHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: StyledScrollBar {}

                    ListView {
                        id: notificationList
                        width: listFlickable.width
                        height: contentHeight
                        spacing: 6
                        model: root.filteredAppNames
                        interactive: false
                        cacheBuffer: 400
                        reuseItems: false

                        delegate: NotificationGroup {
                            required property int index
                            required property string modelData
                            width: notificationList.width
                            notificationGroup: Notifications.groupsByAppName[modelData]
                            popup: false

                            Component.onCompleted: {
                                expanded = root.allExpanded;
                            }

                            Connections {
                                target: root
                                function onSetAllExpanded(val) {
                                    expanded = val;
                                }
                            }
                        }
                    }
                }

                // Empty state
                Column {
                    anchors.centerIn: parent
                    spacing: 12
                    visible: root.filteredAppNames.length === 0

                    Image {
                        mipmap: true
                        source: Qt.resolvedUrl("../../assets/ambxst/ambxst-logo.svg")
                        opacity: 0.25
                        sourceSize.width: 72
                        sourceSize.height: 72
                        fillMode: Image.PreserveAspectFit
                        anchors.horizontalCenter: parent.horizontalCenter
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            brightness: 1.0
                            colorization: 1.0
                            colorizationColor: Styling.srItem("pane")
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: {
                            if (Notifications.list.length > 0 && root.filterText.trim() !== "")
                                return "No matching notifications";
                            return Notifications.silent ? "No notifications · Do Not Disturb is on" : "No notifications";
                        }
                        font.family: Config.defaultFont
                        font.pixelSize: Styling.fontSize(-1)
                        color: Colors.outline
                    }
                }
            }
        }
    }
}
