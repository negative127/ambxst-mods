pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.config
import qs.modules.theme
import qs.modules.components
import qs.modules.services

Item {
    id: root

    property var btDevices: []
    property bool lockActive: true
    property Item hoveredItem: null
    property string activeHoverTip: ""
    property real tipCenterX: root.width / 2
    property Item backdrop: null
    property real surfaceOpacity: 0.45
    property bool keepLive: false
    property bool pillShape: false

    function showTip(item, label) {
        tipCloseTimer.stop();
        root.hoveredItem = item;
        root.activeHoverTip = label;
        root.tipCenterX = item.mapToItem(root, item.width / 2, 0).x;
    }

    function hideTip(item) {
        if (root.hoveredItem === item)
            tipCloseTimer.restart();
    }

    Timer {
        id: tipCloseTimer
        interval: 65
        repeat: false
        onTriggered: {
            root.hoveredItem = null;
            root.activeHoverTip = "";
        }
    }

    readonly property var primaryBtDevice: btDevices.length > 0 ? btDevices[0] : null
    readonly property int notifCount: Notifications.list ? Notifications.list.length : 0

    readonly property string netIcon: {
        if (NetworkService.ethernet)
            return Icons.ethernet;
        if (!NetworkService.wifiEnabled || NetworkService.wifiStatus === "disconnected")
            return Icons.wifiOff;
        return NetworkService.wifiIconForStrength(NetworkService.networkStrength);
    }

    readonly property string netLabel: {
        if (NetworkService.ethernet)
            return "Wired";
        if (NetworkService.wifiEnabled && NetworkService.networkName !== "")
            return NetworkService.networkName;
        return "Offline";
    }

    readonly property bool netOnline: NetworkService.ethernet || (NetworkService.wifiEnabled && NetworkService.networkName !== "")

    function btIconForDevice(dev) {
        if (!dev)
            return BluetoothService.connected ? Icons.bluetoothConnected : Icons.bluetooth;
        const ic = (dev.icon || "").toLowerCase();
        if (ic.includes("head") || ic.includes("audio"))
            return Icons.headphones;
        if (ic.includes("mouse"))
            return Icons.mouse;
        if (ic.includes("keyboard"))
            return Icons.keyboard;
        if (ic.includes("phone"))
            return Icons.phone;
        if (ic.includes("gamepad") || ic.includes("input-gaming"))
            return Icons.gamepad;
        return Icons.bluetoothConnected;
    }

    function rampColor(percent) {
        if (percent <= 15)
            return Colors.red;
        if (percent >= 85)
            return Colors.green;
        const ratio = (percent - 15) / (85 - 15);
        return Qt.rgba(
            Colors.red.r + (Colors.green.r - Colors.red.r) * ratio,
            Colors.red.g + (Colors.green.g - Colors.red.g) * ratio,
            Colors.red.b + (Colors.green.b - Colors.red.b) * ratio,
            1
        );
    }

    function refreshBtDevices() {
        if (!btPollProc.running)
            btPollProc.running = true;
    }

    height: 36
    implicitHeight: 36
    implicitWidth: statusPill.implicitWidth
    width: statusPill.width

    Component.onCompleted: {
        BluetoothService.initialize();
        refreshBtDevices();
        if (!WeatherService.dataAvailable && !WeatherService.isLoading)
            WeatherService.updateWeather();
    }

    onLockActiveChanged: {
        if (lockActive)
            refreshBtDevices();
    }

    Connections {
        target: BluetoothService
        function onConnectedDevicesChanged() {
            root.refreshBtDevices();
        }
        function onEnabledChanged() {
            if (BluetoothService.enabled)
                root.refreshBtDevices();
            else
                root.btDevices = [];
        }
    }

    Timer {
        interval: 15000
        running: root.lockActive && BluetoothService.enabled
        repeat: true
        onTriggered: root.refreshBtDevices()
    }

    Process {
        id: btPollProc
        command: ["bash", "-c", "for addr in $(bluetoothctl devices Connected 2>/dev/null | sed 's/\\x1b\\[[0-9;]*[A-Za-z]//g' | awk '/^Device /{print $2}'); do echo \"===DEV $addr\"; bluetoothctl info \"$addr\" 2>/dev/null; done"]
        running: false
        environment: ({
            LANG: "C.UTF-8",
            LC_ALL: "C.UTF-8"
        })

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const out = [];
                let current = null;
                const flush = () => {
                    if (current && current.connected && current.address.length > 0)
                        out.push(current);
                };

                const lines = text.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim();
                    if (line.startsWith("===DEV ")) {
                        flush();
                        current = {
                            address: line.slice(7).trim(),
                            name: "Bluetooth",
                            icon: "bluetooth",
                            connected: false,
                            battery: -1,
                            batteryAvailable: false
                        };
                    } else if (current) {
                        if (line.startsWith("Name:")) {
                            const n = line.slice(5).trim();
                            if (n) current.name = n;
                        } else if (line.startsWith("Alias:") && current.name === "Bluetooth") {
                            const a = line.slice(6).trim();
                            if (a) current.name = a;
                        } else if (line.startsWith("Icon:")) {
                            current.icon = line.slice(5).trim() || "bluetooth";
                        } else if (line.startsWith("Connected:")) {
                            current.connected = line.includes("yes");
                        } else if (line.startsWith("Battery Percentage:")) {
                            const m = line.match(/\((\d+)\)/);
                            if (m) {
                                current.battery = parseInt(m[1], 10);
                                current.batteryAvailable = current.battery >= 0;
                            }
                        }
                    }
                }
                flush();
                out.sort((a, b) => {
                    if (a.batteryAvailable !== b.batteryAvailable)
                        return a.batteryAvailable ? -1 : 1;
                    if (a.batteryAvailable && b.batteryAvailable && a.battery !== b.battery)
                        return a.battery - b.battery;
                    return a.name.localeCompare(b.name);
                });
                root.btDevices = out;
            }
        }
    }

    // Gliding pass-through detail tooltip below statusPill
    LockTooltip {
        anchors.top: statusPill.bottom
        anchors.topMargin: 8
        backdrop: root.backdrop
        surfaceOpacity: Math.min(0.84, root.surfaceOpacity + 0.22)
        pillShape: root.pillShape
        tipText: root.activeHoverTip
        shown: root.activeHoverTip !== ""
        anchorCenterX: root.tipCenterX
        minX: -240
        maxRight: root.width
        floatOffset: -5
    }

    // Single compact 36px pass-through glass status container
    LockSurface {
        id: statusPill
        anchors.top: parent.top
        anchors.right: parent.right
        backdrop: root.backdrop
        surfaceOpacity: root.surfaceOpacity
        keepLive: root.keepLive
        radius: root.pillShape ? 18 : Styling.radius(-4)
        height: 36
        implicitHeight: 36
        implicitWidth: mainRow.implicitWidth + 24
        width: implicitWidth

        RowLayout {
            id: mainRow
            anchors.centerIn: parent
            spacing: 8

            // Night Light / Caffeine (shown only when active)
            Item {
                id: nightLightItem
                visible: NightLightClient.active
                Layout.preferredWidth: 16
                Layout.preferredHeight: 28

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered)
                            root.showTip(nightLightItem, "Night Light active");
                        else
                            root.hideTip(nightLightItem);
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: Icons.nightLight
                    font.family: Icons.font
                    font.pixelSize: 15
                    color: Styling.srItem("overprimary")
                }
            }

            Item {
                id: caffeineItem
                visible: CaffeineClient.inhibit
                Layout.preferredWidth: 16
                Layout.preferredHeight: 28

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered)
                            root.showTip(caffeineItem, "Caffeine active");
                        else
                            root.hideTip(caffeineItem);
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: Icons.caffeine
                    font.family: Icons.font
                    font.pixelSize: 15
                    color: Styling.srItem("overprimary")
                }
            }

            Separator {
                vert: true
                visible: NightLightClient.active || CaffeineClient.inhibit
            }

            // Notifications DND badge
            Item {
                id: notifItem
                Layout.preferredWidth: notifRow.implicitWidth
                Layout.preferredHeight: 28

                readonly property string tipText: Notifications.silent
                    ? ("Do Not Disturb (" + root.notifCount + ") · Click to unmute")
                    : (root.notifCount + " notification" + (root.notifCount === 1 ? "" : "s") + " · Click to mute")

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered)
                            root.showTip(notifItem, notifItem.tipText);
                        else
                            root.hideTip(notifItem);
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Notifications.silent = !Notifications.silent;
                        root.showTip(notifItem, notifItem.tipText);
                    }
                }

                RowLayout {
                    id: notifRow
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        text: Notifications.silent
                            ? Icons.bellZ
                            : (root.notifCount > 0 ? Icons.bellRinging : Icons.bell)
                        font.family: Icons.font
                        font.pixelSize: 15
                        color: {
                            if (Notifications.silent)
                                return Colors.outline;
                            if (root.notifCount > 0)
                                return Colors.error;
                            return Colors.overBackground;
                        }
                    }

                    Text {
                        text: String(root.notifCount)
                        font.family: Config.theme.font
                        font.pixelSize: Config.theme.fontSize
                        font.bold: true
                        color: Notifications.silent ? Colors.outline : Colors.overBackground
                    }
                }
            }

            Separator { vert: true }

            // Bluetooth (concise icon + %, full name on hover)
            Item {
                id: btItem
                visible: BluetoothService.enabled
                Layout.preferredWidth: btRow.implicitWidth
                Layout.preferredHeight: 28

                readonly property string btTip: {
                    if (root.btDevices.length === 0)
                        return BluetoothService.connected ? (BluetoothService.connectedDevices + " Bluetooth connected") : "Bluetooth On";
                    return root.btDevices.map(d => d.batteryAvailable ? (d.name + " · " + d.battery + "%") : d.name).join("  |  ");
                }

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered)
                            root.showTip(btItem, btItem.btTip);
                        else
                            root.hideTip(btItem);
                    }
                }

                RowLayout {
                    id: btRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: root.btIconForDevice(root.primaryBtDevice)
                        font.family: Icons.font
                        font.pixelSize: 15
                        color: {
                            const dev = root.primaryBtDevice;
                            if (dev && dev.batteryAvailable)
                                return root.rampColor(dev.battery);
                            return BluetoothService.connected ? Styling.srItem("overprimary") : Colors.outline;
                        }
                    }

                    Text {
                        visible: root.btDevices.length > 0 || BluetoothService.connected
                        text: {
                            const dev = root.primaryBtDevice;
                            if (dev && dev.batteryAvailable)
                                return dev.battery + "%";
                            if (dev)
                                return dev.name;
                            return String(BluetoothService.connectedDevices);
                        }
                        Layout.maximumWidth: 96
                        elide: Text.ElideRight
                        font.family: Config.theme.font
                        font.pixelSize: Config.theme.fontSize
                        font.bold: true
                        color: Colors.overBackground
                    }
                }
            }

            // Network (compact icon, details on hover)
            Item {
                id: netItem
                Layout.preferredWidth: 20
                Layout.preferredHeight: 28

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered)
                            root.showTip(netItem, "Network: " + root.netLabel);
                        else
                            root.hideTip(netItem);
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: root.netIcon
                    font.family: Icons.font
                    font.pixelSize: 16
                    color: root.netOnline ? Colors.overBackground : Colors.outline
                }
            }

            Separator {
                vert: true
                visible: Battery.available
            }

            // Circular Battery Gauge + %
            Item {
                id: batItem
                visible: Battery.available
                Layout.preferredWidth: batteryRow.implicitWidth
                Layout.preferredHeight: 28

                readonly property string batTip: {
                    if (Battery.isCharging)
                        return Battery.timeToFull ? ("Charging · " + Battery.timeToFull + " to full") : "Charging";
                    if (Battery.isPluggedIn)
                        return "Plugged in";
                    return Battery.timeToEmpty ? (Battery.timeToEmpty + " remaining") : (Math.round(Battery.percentage) + "% battery");
                }

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered)
                            root.showTip(batItem, batItem.batTip);
                        else
                            root.hideTip(batItem);
                    }
                }

                RowLayout {
                    id: batteryRow
                    anchors.centerIn: parent
                    spacing: 5

                    Item {
                        id: progressRing
                        Layout.preferredWidth: 26
                        Layout.preferredHeight: 26

                        readonly property real gapAngle: 45
                        readonly property real arcAngle: (Battery.percentage / 100) * (360 - 2 * gapAngle)

                        Canvas {
                            id: ringCanvas
                            anchors.fill: parent
                            antialiasing: true

                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.reset();
                                const cx = width / 2;
                                const cy = height / 2;
                                const r = 10;
                                const lw = 3.2;
                                ctx.lineCap = "round";

                                const startRad = (Math.PI / 2) + (progressRing.gapAngle * Math.PI / 180);
                                const progRad = progressRing.arcAngle * Math.PI / 180;
                                const totalRad = (360 - 2 * progressRing.gapAngle) * Math.PI / 180;

                                ctx.strokeStyle = Qt.rgba(Colors.overBackground.r, Colors.overBackground.g, Colors.overBackground.b, 0.24);
                                ctx.lineWidth = lw;
                                ctx.beginPath();
                                ctx.arc(cx, cy, r, startRad + progRad, startRad + totalRad, false);
                                ctx.stroke();

                                if (progressRing.arcAngle > 0) {
                                    ctx.strokeStyle = root.rampColor(Battery.percentage);
                                    ctx.lineWidth = lw;
                                    ctx.beginPath();
                                    ctx.arc(cx, cy, r, startRad, startRad + progRad, false);
                                    ctx.stroke();
                                }
                            }

                            Connections {
                                target: progressRing
                                function onArcAngleChanged() { ringCanvas.requestPaint(); }
                            }
                            Connections {
                                target: Battery
                                function onPercentageChanged() { ringCanvas.requestPaint(); }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: Battery.isPluggedIn ? Icons.plug : Icons.lightning
                            font.family: Icons.font
                            font.pixelSize: 11
                            color: root.rampColor(Battery.percentage)
                        }
                    }

                    Text {
                        text: Math.round(Battery.percentage) + "%"
                        font.family: Config.theme.font
                        font.pixelSize: Config.theme.fontSize
                        font.bold: true
                        color: Colors.overBackground
                    }
                }
            }
        }
    }
}
