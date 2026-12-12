pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.config
import qs.modules.theme
import qs.modules.services

ColumnLayout {
    id: root

    property date currentTime: new Date()
    property bool showSeconds: false
    property bool showMetaChips: true
    property string clockFont: "theme"

    readonly property string resolvedFontFamily: {
        switch (clockFont) {
        case "roboto":
            return "Roboto";
        case "sans":
            return "Adwaita Sans";
        case "mono":
            return Config.theme.monoFont;
        default:
            return Config.theme.font;
        }
    }

    readonly property bool use12h: Config.bar?.use12hFormat ?? false
    readonly property string hoursStr: {
        if (use12h) {
            const h = currentTime.getHours() % 12 || 12;
            return h < 10 ? ("0" + h) : String(h);
        }
        return Qt.formatTime(currentTime, "hh");
    }
    readonly property string minutesStr: Qt.formatTime(currentTime, "mm")
    readonly property string secondsStr: Qt.formatTime(currentTime, "ss")
    readonly property string meridiemStr: use12h ? Qt.formatTime(currentTime, "ap").toUpperCase() : ""
    readonly property string dateStr: Qt.formatDate(currentTime, "ddd, MMM d")

    spacing: 4

    // Floating date + weather text with subtle contrast shadow (no enclosing pill)
    Item {
        visible: root.showMetaChips
        implicitWidth: metaRow.implicitWidth + 16
        implicitHeight: 28
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: 28
        Layout.alignment: Qt.AlignHCenter

        RowLayout {
            id: metaRow
            anchors.centerIn: parent
            spacing: 8

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 1
                shadowBlur: 0.30
                shadowColor: "#000000"
                shadowOpacity: 0.58
            }

            Text {
                text: root.dateStr
                font.family: Config.theme.font
                font.pixelSize: Styling.fontSize(2)
                font.bold: true
                color: Colors.overBackground
            }

            Rectangle {
                visible: WeatherService.dataAvailable
                width: 1
                height: 13
                color: Qt.rgba(Colors.overBackground.r, Colors.overBackground.g, Colors.overBackground.b, 0.38)
            }

            Item {
                visible: WeatherService.dataAvailable
                Layout.preferredWidth: weatherRow.implicitWidth
                Layout.preferredHeight: 24
                opacity: weatherHover.hovered ? 0.78 : 1.0

                Behavior on opacity {
                    enabled: Config.animDuration > 0
                    NumberAnimation { duration: Config.animDuration / 3 }
                }

                HoverHandler { id: weatherHover }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: WeatherService.updateWeather()
                }

                RowLayout {
                    id: weatherRow
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        text: WeatherService.effectiveWeatherSymbol
                        font.pixelSize: 15
                        visible: text !== ""
                    }

                    Text {
                        readonly property string unitSuffix: (Config.weather?.unit ?? "C") === "F" ? "°F" : "°C"
                        text: Math.round(WeatherService.currentTemp) + unitSuffix
                        font.family: Config.theme.font
                        font.pixelSize: Styling.fontSize(2)
                        font.bold: true
                        color: Colors.overBackground
                    }
                }
            }
        }
    }

    // Secondary monitor floating date text
    Item {
        visible: !root.showMetaChips
        implicitWidth: secDateText.implicitWidth + 16
        implicitHeight: 26
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: 26
        Layout.alignment: Qt.AlignHCenter

        Text {
            id: secDateText
            anchors.centerIn: parent
            text: root.dateStr
            font.family: Config.theme.font
            font.pixelSize: Styling.fontSize(2)
            font.bold: true
            color: Colors.overBackground

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 1
                shadowBlur: 0.30
                shadowColor: "#000000"
                shadowOpacity: 0.58
            }
        }
    }

    // Bold Centered Hero Clock matching Notch media title typeface with crisp contrast shadow
    Item {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: timeRow.implicitWidth + 24
        implicitHeight: timeRow.implicitHeight + 8

        RowLayout {
            id: timeRow
            anchors.centerIn: parent
            spacing: 8

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 2
                shadowBlur: 0.32
                shadowColor: "#000000"
                shadowOpacity: 0.56
            }

            Text {
                text: root.hoursStr + ":" + root.minutesStr
                font.family: root.resolvedFontFamily
                font.pixelSize: 120
                font.bold: true
                color: Colors.overBackground
                antialiasing: true
            }

            ColumnLayout {
                visible: root.use12h || root.showSeconds
                spacing: 2
                Layout.alignment: Qt.AlignBottom
                Layout.bottomMargin: 20

                Text {
                    visible: root.use12h
                    text: root.meridiemStr
                    font.family: root.resolvedFontFamily
                    font.pixelSize: 22
                    font.bold: true
                    font.letterSpacing: 1.0
                    color: Colors.overBackground
                    opacity: 0.92
                    antialiasing: true
                }

                Text {
                    visible: root.showSeconds
                    text: ":" + root.secondsStr
                    font.family: Config.theme.monoFont
                    font.pixelSize: Styling.monoFontSize(2)
                    font.bold: true
                    color: Colors.overBackground
                    opacity: 0.85
                    antialiasing: true
                }
            }
        }
    }
}
