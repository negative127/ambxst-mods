pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.config
import qs.modules.theme
import qs.modules.components
import qs.modules.services

LockSurface {
    id: root

    property bool pillShape: false

    readonly property var player: MprisController.activePlayer
    readonly property bool isPlaying: player?.playbackState === MprisPlaybackState.Playing
    readonly property real position: player?.position ?? 0.0
    readonly property real length: player?.length ?? 1.0
    readonly property string artUrl: player?.trackArtUrl ?? ""

    readonly property real artRadius: root.pillShape ? 21 : Math.max(4, root.radius - 10)
    readonly property real btnRadius: root.pillShape ? 14 : Math.max(4, root.radius - 10)

    property real progressRatio: length > 0 ? Math.max(0, Math.min(1, position / length)) : 0
    property bool isSeeking: false

    visible: player !== null
    width: 320
    height: 62
    implicitWidth: 320
    implicitHeight: 62
    radius: root.pillShape ? Math.round(height / 2) : Styling.radius(4)

    function getPlayerIcon(p) {
        if (!p)
            return Icons.player;
        const dbusName = (p.dbusName || "").toLowerCase();
        const desktopEntry = (p.desktopEntry || "").toLowerCase();
        const identity = (p.identity || "").toLowerCase();

        if (dbusName.includes("spotify") || desktopEntry.includes("spotify") || identity.includes("spotify"))
            return Icons.spotify;
        if (dbusName.includes("chromium") || dbusName.includes("chrome") || desktopEntry.includes("chromium") || desktopEntry.includes("chrome"))
            return Icons.chromium;
        if (dbusName.includes("firefox") || desktopEntry.includes("firefox"))
            return Icons.firefox;
        if (dbusName.includes("telegram") || desktopEntry.includes("telegram") || identity.includes("telegram"))
            return Icons.telegram;
        return Icons.player;
    }

    // Subtle album artwork glow blended into the frosted pass-through surface
    ClippingRectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        visible: root.artUrl !== ""

        Image {
            id: bgArt
            anchors.fill: parent
            sourceSize: Qt.size(64, 64)
            source: root.artUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
        }

        MultiEffect {
            anchors.fill: parent
            source: bgArt
            blurEnabled: root.visible && root.artUrl !== ""
            blurMax: 32
            blur: 0.9
            opacity: 0.12
        }
    }

    Timer {
        running: root.isPlaying && root.visible
        interval: 1000
        repeat: true
        onTriggered: {
            if (!root.isSeeking)
                root.progressRatio = root.length > 0 ? Math.max(0, Math.min(1, root.position / root.length)) : 0;
            if (root.player)
                root.player.positionChanged();
        }
    }

    Connections {
        target: root.player
        function onPositionChanged() {
            if (!root.isSeeking && root.player)
                root.progressRatio = root.length > 0 ? Math.max(0, Math.min(1, root.position / root.length)) : 0;
        }
    }

    Connections {
        target: MprisController
        function onActivePlayerChanged() {
            if (!MprisController.activePlayer)
                root.progressRatio = 0;
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10

        // Concentric 42x42 album artwork + hover play/pause overlay
        Item {
            Layout.preferredWidth: 42
            Layout.preferredHeight: 42
            Layout.alignment: Qt.AlignVCenter

            ClippingRectangle {
                id: albumArtClip
                anchors.fill: parent
                radius: root.artRadius
                color: Qt.rgba(1, 1, 1, 0.08)

                Image {
                    id: albumArt
                    anchors.fill: parent
                    mipmap: true
                    sourceSize: Qt.size(96, 96)
                    source: root.artUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready && !artHover.hovered
                }

                MultiEffect {
                    anchors.fill: parent
                    source: albumArt
                    blurEnabled: artHover.hovered && albumArt.status === Image.Ready
                    blurMax: 24
                    blur: 0.65
                    visible: artHover.hovered && albumArt.status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: albumArt.status !== Image.Ready
                    text: Icons.player
                    font.family: Icons.font
                    font.pixelSize: 18
                    color: Styling.srItem("overprimary")
                }

                Rectangle {
                    anchors.fill: parent
                    color: Colors.background
                    opacity: artHover.hovered ? 0.52 : 0.0
                    radius: albumArtClip.radius

                    Behavior on opacity {
                        enabled: Config.animDuration > 0
                        NumberAnimation { duration: Config.animDuration / 2 }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.isPlaying ? Icons.pause : Icons.play
                font.family: Icons.font
                font.pixelSize: 18
                color: Styling.srItem("overprimary")
                opacity: (artHover.hovered || albumArt.status !== Image.Ready) ? 1.0 : 0.0
                visible: MprisController.canTogglePlaying

                Behavior on opacity {
                    enabled: Config.animDuration > 0
                    NumberAnimation { duration: Config.animDuration / 2 }
                }
            }

            HoverHandler { id: artHover }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                enabled: MprisController.canTogglePlaying
                onClicked: MprisController.togglePlaying()
            }
        }

        // Vertically centered title, artist, and clean 3px seek bar
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: root.player?.trackTitle || "Nothing playing"
                textFormat: Text.PlainText
                font.family: Config.theme.font
                font.pixelSize: Styling.fontSize(-1)
                font.bold: true
                color: Colors.overBackground
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                Layout.fillWidth: true
                text: root.player?.trackArtist ?? ""
                textFormat: Text.PlainText
                visible: text !== ""
                font.family: Config.theme.font
                font.pixelSize: Styling.fontSize(-2)
                color: Qt.rgba(Colors.overBackground.r, Colors.overBackground.g, Colors.overBackground.b, 0.72)
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Item {
                id: seekBarArea
                Layout.fillWidth: true
                Layout.preferredHeight: 6

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 3
                    radius: 1.5
                    color: Qt.rgba(1, 1, 1, 0.16)

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: Math.max(0, Math.min(parent.width, parent.width * root.progressRatio))
                        radius: 1.5
                        color: Styling.srItem("overprimary")
                    }
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0, Math.min(seekBarArea.width - width, seekBarArea.width * root.progressRatio - width / 2))
                    width: seekHover.hovered || root.isSeeking ? 8 : 0
                    height: width
                    radius: width / 2
                    color: Colors.overBackground
                    visible: width > 0

                    Behavior on width {
                        enabled: Config.animDuration > 0
                        NumberAnimation { duration: Config.animDuration / 3 }
                    }
                }

                HoverHandler { id: seekHover }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: (root.player && root.player.canSeek) ? Qt.PointingHandCursor : Qt.ArrowCursor
                    enabled: root.player && root.player.canSeek

                    function updateSeek(mouseX) {
                        const r = Math.max(0, Math.min(1, mouseX / Math.max(1, width)));
                        root.progressRatio = r;
                    }

                    onPressed: mouse => {
                        root.isSeeking = true;
                        updateSeek(mouse.x);
                    }
                    onPositionChanged: mouse => {
                        if (pressed)
                            updateSeek(mouse.x);
                    }
                    onReleased: mouse => {
                        updateSeek(mouse.x);
                        if (root.player && root.player.canSeek && root.length > 0)
                            root.player.position = root.progressRatio * root.length;
                        root.isSeeking = false;
                    }
                }
            }
        }

        // Concentric 28x28 translucent transport controls
        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 5

            Rectangle {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: root.btnRadius
                color: (prevHover.hovered && MprisController.canGoPrevious) ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.08)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.08)
                opacity: MprisController.canGoPrevious ? 1.0 : 0.35

                Behavior on color {
                    enabled: Config.animDuration > 0
                    ColorAnimation { duration: Config.animDuration / 3 }
                }

                HoverHandler { id: prevHover }

                Text {
                    anchors.centerIn: parent
                    text: Icons.previous
                    textFormat: Text.PlainText
                    font.family: Icons.font
                    font.pixelSize: 14
                    color: prevHover.hovered ? Styling.srItem("overprimary") : Colors.overBackground
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    enabled: MprisController.canGoPrevious
                    onClicked: MprisController.previous()
                }
            }

            Rectangle {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: root.btnRadius
                color: (nextHover.hovered && MprisController.canGoNext) ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.08)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.08)
                opacity: MprisController.canGoNext ? 1.0 : 0.35

                Behavior on color {
                    enabled: Config.animDuration > 0
                    ColorAnimation { duration: Config.animDuration / 3 }
                }

                HoverHandler { id: nextHover }

                Text {
                    anchors.centerIn: parent
                    text: Icons.next
                    textFormat: Text.PlainText
                    font.family: Icons.font
                    font.pixelSize: 14
                    color: nextHover.hovered ? Styling.srItem("overprimary") : Colors.overBackground
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    enabled: MprisController.canGoNext
                    onClicked: MprisController.next()
                }
            }

            Rectangle {
                id: playerBtn
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: root.btnRadius
                color: playerBtnHover.hovered ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.08)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.08)

                Behavior on color {
                    enabled: Config.animDuration > 0
                    ColorAnimation { duration: Config.animDuration / 3 }
                }

                HoverHandler { id: playerBtnHover }

                Text {
                    anchors.centerIn: parent
                    text: root.getPlayerIcon(root.player)
                    textFormat: Text.RichText
                    font.family: Icons.font
                    font.pixelSize: 14
                    color: playerBtnHover.hovered ? Styling.srItem("overprimary") : Colors.overBackground
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton) {
                            MprisController.cyclePlayer(1);
                        } else if (mouse.button === Qt.RightButton && MprisController.filteredPlayers.length > 0) {
                            playersMenu.updateMenuItems();
                            playersMenu.popup(playerBtn);
                        }
                    }
                }

                OptionsMenu {
                    id: playersMenu

                    function updateMenuItems() {
                        const players = MprisController.filteredPlayers;
                        const menuItems = [];
                        for (let i = 0; i < players.length; i++) {
                            const p = players[i];
                            menuItems.push({
                                text: p.trackTitle || p.identity || "Unknown Player",
                                icon: root.getPlayerIcon(p),
                                highlightColor: Styling.srItem("overprimary"),
                                textColor: Colors.overPrimary,
                                onTriggered: () => {
                                    MprisController.setActivePlayer(p);
                                    playersMenu.close();
                                }
                            });
                        }
                        playersMenu.items = menuItems;
                    }
                }
            }
        }
    }
}
