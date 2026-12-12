pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import qs.modules.components
import qs.modules.theme
import qs.modules.services
import qs.modules.globals
import qs.config

Item {
    id: root

    required property var bar

    property bool vertical: bar.orientation === "vertical"
    property bool layerEnabled: true
    readonly property bool showValues: SystemStatsService.showValues

    property real radius: 0
    property real startRadius: radius
    property real endRadius: radius

    visible: SystemStatsService.hasVisibleStats

    function getStatValue(stat) {
        switch (stat) {
        case "cpu":  return SystemStatsService.cpuUsage;
        case "ram":  return SystemStatsService.ramUsage;
        case "swap": return SystemStatsService.swapUsage;
        default:     return 0;
        }
    }

    // Phosphor-Bold glyphs (same font family the rest of the shell uses)
    function getStatIcon(stat) {
        switch (stat) {
        case "cpu":  return Icons.cpu;     // ph-cpu
        case "ram":  return Icons.ram;     // ph-memory
        case "swap": return "\ue83c";      // ph-swap
        default:     return "";
        }
    }

    // Every option reads live theme singletons inside a binding, so the gauges
    // re-tint the moment matugen regenerates the palette after a wallpaper change.
    function getStatColor(stat) {
        switch (SystemStatsService.colorStyle) {
        case "accent":
            return Styling.srItem("overprimary");
        case "fixed":
            // Fixed semantic hues (same as Dashboard > Metrics); only lightly shifted by the wallpaper
            switch (stat) {
            case "cpu":  return Colors.red;
            case "ram":  return Colors.cyan;
            case "swap": return Colors.magenta;
            }
            return Colors.primary;
        default: // "wallpaper": Material You roles extracted from the wallpaper
            switch (stat) {
            case "cpu":  return Colors.primary;
            case "ram":  return Colors.tertiary;
            case "swap": return Colors.secondary;
            }
            return Colors.primary;
        }
    }

    // ── Ring gauge: faint tinted track, round-capped progress arc, icon inside ──
    component StatGauge: Item {
        id: gauge

        property real value: 0
        property color tint: "white"
        property string glyph: ""
        property real thickness: 2.5

        // Animated value so the ring glides between samples instead of jumping
        property real shown: Math.max(0, Math.min(100, value))
        Behavior on shown {
            enabled: (Config.animDuration ?? 0) > 0
            NumberAnimation {
                duration: Math.min(Config.animDuration ?? 0, 600)
                easing.type: Easing.OutCubic
            }
        }

        readonly property real arcRadius: (width - thickness) / 2

        implicitWidth: 26
        implicitHeight: 26

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            // Track
            ShapePath {
                strokeColor: Qt.rgba(gauge.tint.r, gauge.tint.g, gauge.tint.b, 0.2)
                strokeWidth: gauge.thickness
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: gauge.width / 2
                    centerY: gauge.height / 2
                    radiusX: gauge.arcRadius
                    radiusY: gauge.arcRadius
                    startAngle: -90
                    sweepAngle: 360
                }
            }

            // Progress
            ShapePath {
                strokeColor: gauge.shown >= 0.5 ? gauge.tint : "transparent"
                strokeWidth: gauge.thickness
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: gauge.width / 2
                    centerY: gauge.height / 2
                    radiusX: gauge.arcRadius
                    radiusY: gauge.arcRadius
                    startAngle: -90
                    sweepAngle: Math.min(359.9, gauge.shown / 100 * 360)
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: gauge.glyph
            font.family: Icons.font
            font.pixelSize: 12
            color: gauge.tint
        }
    }

    // Fixed slot width for the number ("100" is the widest case) so the pill doesn't jitter
    TextMetrics {
        id: valueMetrics
        text: "100"
        font.family: Config.theme.font
        font.pixelSize: Styling.fontSize(1)
        font.weight: Font.Bold
    }

    // ── Layout sizing ───────────────────────────────────────────────────
    Layout.preferredWidth: vertical ? 36 : bg.implicitWidth
    Layout.preferredHeight: vertical ? bg.implicitHeight : 36
    Layout.fillWidth: vertical
    Layout.fillHeight: !vertical

    implicitWidth: vertical ? 36 : bg.implicitWidth
    implicitHeight: vertical ? bg.implicitHeight : 36

    // ── Tooltip & Hover ─────────────────────────────────────────────────
    property bool isHovered: false
    HoverHandler { onHoveredChanged: root.isHovered = hovered }

    StyledToolTip {
        show: root.isHovered
        tooltipText: {
            let lines = [];
            let stats = SystemStatsService.visibleStats;
            for (let i = 0; i < stats.length; i++) {
                switch (stats[i]) {
                case "cpu":
                    lines.push("CPU: " + Math.round(SystemStatsService.cpuUsage) + "%");
                    break;
                case "ram":
                    lines.push("RAM: " + SystemStatsService.ramUsedGB.toFixed(1)
                        + " / " + SystemStatsService.ramTotalGB.toFixed(1)
                        + " GiB (" + Math.round(SystemStatsService.ramUsage) + "%)");
                    break;
                case "swap":
                    lines.push("Swap: " + SystemStatsService.swapUsedGB.toFixed(1)
                        + " / " + SystemStatsService.swapTotalGB.toFixed(1)
                        + " GiB (" + Math.round(SystemStatsService.swapUsage) + "%)");
                    break;
                }
            }
            lines.push("");
            lines.push("Left-click: Dashboard Metrics");
            lines.push("Right-click: System Monitor");
            return lines.join("\n");
        }
    }

    // ── Background pill ─────────────────────────────────────────────────
    StyledRect {
        id: bg
        variant: "bg"
        anchors.fill: parent
        enableShadow: root.layerEnabled && Config.showBackground

        implicitWidth: root.vertical ? 36 : (hRow.implicitWidth + (root.showValues ? 24 : 20))
        implicitHeight: root.vertical ? (vCol.implicitHeight + 16) : 36

        topLeftRadius: root.vertical ? root.startRadius : root.startRadius
        topRightRadius: root.vertical ? root.startRadius : root.endRadius
        bottomLeftRadius: root.vertical ? root.endRadius : root.startRadius
        bottomRightRadius: root.vertical ? root.endRadius : root.endRadius

        // Hover highlight overlay
        Rectangle {
            anchors.fill: parent
            color: Styling.srItem("overprimary")
            opacity: root.isHovered ? 0.25 : 0
            radius: parent.radius ?? 0
            Behavior on opacity {
                enabled: (Config.animDuration ?? 0) > 0
                NumberAnimation { duration: (Config.animDuration ?? 0) / 2 }
            }
        }

        // ── Horizontal bar content ──────────────────────────────────────
        Row {
            id: hRow
            anchors.centerIn: parent
            visible: !root.vertical
            spacing: root.showValues ? 10 : 8

            Repeater {
                model: SystemStatsService.visibleStats
                delegate: Row {
                    required property string modelData
                    required property int index
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5

                    StatGauge {
                        anchors.verticalCenter: parent.verticalCenter
                        value: root.getStatValue(modelData)
                        tint: root.getStatColor(modelData)
                        glyph: root.getStatIcon(modelData)
                    }

                    Text {
                        visible: root.showValues
                        anchors.verticalCenter: parent.verticalCenter
                        width: valueMetrics.width
                        horizontalAlignment: Text.AlignLeft
                        text: Math.round(root.getStatValue(modelData)).toString()
                        font.family: Config.theme.font
                        font.pixelSize: Styling.fontSize(1)
                        font.weight: Font.Bold
                        color: Colors.overBackground
                    }
                }
            }
        }

        // ── Vertical bar content ────────────────────────────────────────
        Column {
            id: vCol
            anchors.centerIn: parent
            visible: root.vertical
            spacing: root.showValues ? 8 : 6

            Repeater {
                model: SystemStatsService.visibleStats
                delegate: Column {
                    required property string modelData
                    required property int index
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 2

                    StatGauge {
                        anchors.horizontalCenter: parent.horizontalCenter
                        value: root.getStatValue(modelData)
                        tint: root.getStatColor(modelData)
                        glyph: root.getStatIcon(modelData)
                    }

                    Text {
                        visible: root.showValues
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Math.round(root.getStatValue(modelData)).toString()
                        font.family: Config.theme.font
                        font.pixelSize: Styling.fontSize(0)
                        font.weight: Font.Bold
                        color: Colors.overBackground
                    }
                }
            }
        }

        // ── Click interactions ──────────────────────────────────────────
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.LeftButton) {
                    if (GlobalStates.dashboardOpen && GlobalStates.dashboardCurrentTab === 2) {
                        Visibilities.setActiveModule("");
                    } else {
                        GlobalStates.dashboardCurrentTab = 2;
                        Visibilities.setActiveModule("dashboard");
                    }
                } else if (mouse.button === Qt.RightButton) {
                    Quickshell.execDetached(["plasma-systemmonitor"]);
                }
            }
        }
    }
}
