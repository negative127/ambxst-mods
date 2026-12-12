pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Widgets
import qs.modules.theme
import qs.modules.components
import qs.modules.services
import qs.config
import "../../../../services/CalendarEventSelection.js" as CalendarEventSelection

Item {
    id: root

    property date nowDate: new Date()
    property var todayUpcoming: []
    property var todayPast: []
    property var upcomingGroups: []

    signal dateRequested(int day, int month, int year)
    signal editEventRequested(var eventData, int day, int month, int year)
    signal createTodayRequested()
    signal openCalendarSettings()

    readonly property var enabledCalendars: {
        const result = [];
        for (let i = 0; i < CalendarService.calendars.length; i++) {
            if (CalendarService.calendars[i].enabled !== false)
                result.push(CalendarService.calendars[i]);
        }
        return result;
    }

    function formatTimeRange(ev) {
        if (!ev)
            return "";
        if (ev.allDay)
            return "All day";
        const s = ev.start || "";
        const e = ev.end || "";
        const st = s.includes("T") ? s.split("T")[1].substring(0, 5) : "";
        const et = e.includes("T") ? e.split("T")[1].substring(0, 5) : "";
        return st + (et ? " – " + et : "");
    }

    function isEventLive(ev, now) {
        if (!ev || ev.allDay)
            return false;
        try {
            const s = new Date(ev.start);
            const e = new Date(ev.end || ev.start);
            return s <= now && now < e;
        } catch (err) {
            return false;
        }
    }

    function parseEventDate(ev) {
        if (!ev || !ev.start)
            return null;
        if (ev.allDay)
            return CalendarEventSelection.localDate(ev.start.substring(0, 10));
        const d = new Date(ev.start);
        return isNaN(d.getTime()) ? null : d;
    }

    function dateKey(d) {
        return d.getFullYear() + "-" +
            String(d.getMonth() + 1).padStart(2, "0") + "-" +
            String(d.getDate()).padStart(2, "0");
    }

    function formatUpcomingDayHeader(dt, tomorrowStart) {
        const dayMidnight = new Date(dt.getFullYear(), dt.getMonth(), dt.getDate(), 0, 0, 0, 0);
        if (dayMidnight.getTime() === tomorrowStart.getTime()) {
            return "Tomorrow · " + dayMidnight.toLocaleDateString(Qt.locale(), "ddd, MMM d");
        }
        return dayMidnight.toLocaleDateString(Qt.locale(), "ddd, MMM d");
    }

    function rebuildAgenda() {
        const now = root.nowDate;
        const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 0, 0, 0, 0);
        const tomorrowStart = new Date(todayStart.getTime());
        tomorrowStart.setDate(tomorrowStart.getDate() + 1);
        const tomorrowMs = tomorrowStart.getTime();

        // 1. Today's events (active/upcoming vs past)
        const todayAll = CalendarService.todayEvents() || [];
        const tUp = [];
        const tPast = [];
        for (let i = 0; i < todayAll.length; i++) {
            const ev = todayAll[i];
            if (!ev)
                continue;
            if (ev.allDay) {
                tUp.push(ev);
                continue;
            }
            try {
                const endDt = new Date(ev.end || ev.start);
                if (endDt >= now)
                    tUp.push(ev);
                else
                    tPast.push(ev);
            } catch (err) {
                tUp.push(ev);
            }
        }
        root.todayUpcoming = tUp;
        root.todayPast = tPast;

        // 2. Upcoming events starting tomorrow onwards (within cached horizon)
        const all = CalendarService.events || [];
        const futureItems = [];
        for (let i = 0; i < all.length; i++) {
            const ev = all[i];
            if (!ev || !ev.start)
                continue;
            let startDt = null;
            if (ev.allDay) {
                const range = CalendarEventSelection.allDayRange(ev);
                if (!range)
                    continue;
                startDt = range.start;
            } else {
                startDt = new Date(ev.start);
            }
            if (!startDt || isNaN(startDt.getTime()))
                continue;
            const ms = startDt.getTime();
            if (ms < tomorrowMs)
                continue;
            futureItems.push({
                event: ev,
                startMs: ms,
                dayDate: new Date(startDt.getFullYear(), startDt.getMonth(), startDt.getDate(), 0, 0, 0, 0)
            });
        }

        futureItems.sort((a, b) => a.startMs - b.startMs);

        const maxEvents = 25;
        const limited = futureItems.slice(0, maxEvents);
        const groups = [];
        const groupIndexByKey = ({});

        for (let i = 0; i < limited.length; i++) {
            const item = limited[i];
            const k = dateKey(item.dayDate);
            if (groupIndexByKey[k] === undefined) {
                groupIndexByKey[k] = groups.length;
                groups.push({
                    key: k,
                    label: formatUpcomingDayHeader(item.dayDate, tomorrowStart),
                    day: item.dayDate.getDate(),
                    month: item.dayDate.getMonth() + 1,
                    year: item.dayDate.getFullYear(),
                    events: []
                });
            }
            groups[groupIndexByKey[k]].events.push(item.event);
        }

        root.upcomingGroups = groups;
    }

    Component.onCompleted: rebuildAgenda()

    onVisibleChanged: {
        if (visible) {
            nowDate = new Date();
            rebuildAgenda();
        }
    }

    Timer {
        interval: 60000
        running: root.visible
        repeat: true
        onTriggered: {
            root.nowDate = new Date();
            root.rebuildAgenda();
        }
    }

    Connections {
        target: CalendarService
        function onEventsChanged() { root.rebuildAgenda(); }
        function onCalendarsChanged() { root.rebuildAgenda(); }
        function onAccountsChanged() { root.rebuildAgenda(); }
    }

    component AgendaEventCard: StyledRect {
        id: cardRoot
        required property var event
        property bool dimmed: false
        property bool showLiveBadge: false
        signal clicked()

        variant: cardMouse.containsMouse ? "focus" : "common"
        Layout.fillWidth: true
        implicitHeight: cardCol.implicitHeight + 14
        radius: Styling.radius(-2)
        opacity: dimmed ? 0.55 : 1.0

        RowLayout {
            anchors.fill: parent
            anchors.margins: 7
            spacing: 8

            Rectangle {
                Layout.preferredWidth: 3
                Layout.fillHeight: true
                Layout.topMargin: 1
                Layout.bottomMargin: 1
                radius: 2
                color: CalendarService.calendarColor(cardRoot.event.calendarId)
            }

            ColumnLayout {
                id: cardCol
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: cardRoot.event.title || "Untitled"
                        font.family: Config.defaultFont
                        font.pixelSize: Styling.fontSize(-2)
                        font.weight: Font.DemiBold
                        color: Colors.overSurface
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }

                    StyledRect {
                        visible: cardRoot.showLiveBadge
                        variant: "primary"
                        radius: Styling.radius(-6)
                        implicitWidth: liveLabel.implicitWidth + 8
                        implicitHeight: 16
                        Layout.alignment: Qt.AlignTop

                        Text {
                            id: liveLabel
                            anchors.centerIn: parent
                            text: "Now"
                            font.family: Config.defaultFont
                            font.pixelSize: Styling.fontSize(-4)
                            font.weight: Font.Bold
                            color: Styling.srItem("primary")
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: {
                        const parts = [];
                        const t = root.formatTimeRange(cardRoot.event);
                        if (t)
                            parts.push(t);
                        const calName = CalendarService.calendarName(cardRoot.event.calendarId);
                        if (calName)
                            parts.push(calName);
                        return parts.join(" · ");
                    }
                    font.family: Config.defaultFont
                    font.pixelSize: Styling.fontSize(-3)
                    color: Colors.outline
                    elide: Text.ElideRight
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    visible: (cardRoot.event.meetLink || "") !== "" || (cardRoot.event.location || "") !== ""

                    StyledRect {
                        visible: (cardRoot.event.meetLink || "") !== "" && cardRoot.event.meetLink !== "request"
                        variant: meetMouse.containsMouse ? "primaryfocus" : "primary"
                        implicitWidth: meetText.implicitWidth + 10
                        implicitHeight: 18
                        radius: Styling.radius(-4)

                        Text {
                            id: meetText
                            anchors.centerIn: parent
                            text: "Meet"
                            font.family: Config.defaultFont
                            font.pixelSize: Styling.fontSize(-4)
                            font.weight: Font.Medium
                            color: Styling.srItem("primary")
                        }

                        MouseArea {
                            id: meetMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const link = cardRoot.event.meetLink || "";
                                if (link.startsWith("https://"))
                                    Qt.openUrlExternally(link);
                            }
                        }
                    }

                    StyledRect {
                        visible: (cardRoot.event.location || "") !== ""
                        variant: locMouse.containsMouse ? "focus" : "internalbg"
                        implicitWidth: Math.min(locText.implicitWidth + 10, 140)
                        implicitHeight: 18
                        radius: Styling.radius(-4)

                        Text {
                            id: locText
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, 130)
                            text: (cardRoot.event.location || "").startsWith("http") ? "Link" : (cardRoot.event.location || "")
                            font.family: Config.defaultFont
                            font.pixelSize: Styling.fontSize(-4)
                            color: Colors.overSurface
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            id: locMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: (cardRoot.event.location || "").startsWith("http") ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                const loc = cardRoot.event.location || "";
                                if (loc.startsWith("http"))
                                    Qt.openUrlExternally(loc);
                                else
                                    cardRoot.clicked();
                            }
                        }
                    }
                }
            }
        }

        MouseArea {
            id: cardMouse
            anchors.fill: parent
            z: -1
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: cardRoot.clicked()
        }
    }

    StyledRect {
        id: agendaPane
        anchors.fill: parent
        variant: "pane"
        radius: Styling.radius(4)
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 4
            spacing: 4

            // Header bar
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.preferredHeight: 32
                Layout.minimumHeight: 32
                Layout.maximumHeight: 32
                spacing: 4

                StyledRect {
                    id: headerTitleRect
                    variant: "internalbg"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Styling.radius(0)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 6

                        Text {
                            text: "Agenda"
                            font.family: Config.defaultFont
                            font.pixelSize: Config.theme.fontSize
                            font.weight: Font.Bold
                            color: headerTitleRect.item
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.nowDate.toLocaleDateString(Qt.locale(), "ddd, MMM d")
                            font.family: Config.defaultFont
                            font.pixelSize: Styling.fontSize(-3)
                            color: Colors.outline
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }

                // Sync calendar button
                StyledRect {
                    id: syncButton
                    visible: CalendarService.hasAccounts
                    variant: syncMouse.containsMouse ? "focus" : "internalbg"
                    Layout.preferredWidth: 32
                    Layout.fillHeight: true
                    radius: Styling.radius(0)

                    Text {
                        id: syncIcon
                        anchors.centerIn: parent
                        text: Icons.sync
                        font.family: Icons.font
                        font.pixelSize: 16
                        color: CalendarService.syncing ? Colors.primary : Colors.overBackground

                        RotationAnimation on rotation {
                            running: CalendarService.syncing
                            loops: Animation.Infinite
                            from: 0
                            to: 360
                            duration: 1000
                        }
                    }

                    MouseArea {
                        id: syncMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: CalendarService.sync()

                        StyledToolTip {
                            visible: syncMouse.containsMouse
                            tooltipText: CalendarService.syncing ? "Syncing calendars…" : "Sync calendars"
                        }
                    }
                }

                // Add event today button
                StyledRect {
                    id: addTodayButton
                    visible: CalendarService.hasAccounts && root.enabledCalendars.length > 0
                    variant: addTodayMouse.containsMouse ? "primaryfocus" : "primary"
                    Layout.preferredWidth: 32
                    Layout.fillHeight: true
                    radius: Styling.radius(0)

                    Text {
                        anchors.centerIn: parent
                        text: Icons.plus
                        font.family: Icons.font
                        font.pixelSize: 16
                        color: Styling.srItem("primary")
                    }

                    MouseArea {
                        id: addTodayMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.createTodayRequested()

                        StyledToolTip {
                            visible: addTodayMouse.containsMouse
                            tooltipText: "New event today"
                        }
                    }
                }
            }

            // Agenda scroll container
            ClippingRectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "transparent"
                radius: Styling.radius(0)
                clip: true

                Flickable {
                    id: agendaFlickable
                    anchors.fill: parent
                    contentWidth: width
                    contentHeight: agendaCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: StyledScrollBar {}

                    ColumnLayout {
                        id: agendaCol
                        width: agendaFlickable.width
                        spacing: 6

                        // ── Today section ──
                        Text {
                            visible: root.todayUpcoming.length > 0 || root.todayPast.length > 0
                            Layout.fillWidth: true
                            Layout.topMargin: 2
                            Layout.leftMargin: 4
                            text: "Today"
                            font.family: Config.defaultFont
                            font.pixelSize: Styling.fontSize(-2)
                            font.weight: Font.Bold
                            color: Colors.primary
                        }

                        Repeater {
                            model: root.todayUpcoming
                            delegate: AgendaEventCard {
                                required property var modelData
                                event: modelData
                                showLiveBadge: root.isEventLive(modelData, root.nowDate)
                                onClicked: root.editEventRequested(
                                    modelData,
                                    root.nowDate.getDate(),
                                    root.nowDate.getMonth() + 1,
                                    root.nowDate.getFullYear()
                                )
                            }
                        }

                        Text {
                            visible: root.todayPast.length > 0
                            Layout.fillWidth: true
                            Layout.topMargin: root.todayUpcoming.length > 0 ? 2 : 0
                            Layout.leftMargin: 4
                            text: "Earlier today"
                            font.family: Config.defaultFont
                            font.pixelSize: Styling.fontSize(-3)
                            font.weight: Font.Medium
                            color: Colors.outline
                            opacity: 0.75
                        }

                        Repeater {
                            model: root.todayPast
                            delegate: AgendaEventCard {
                                required property var modelData
                                event: modelData
                                dimmed: true
                                onClicked: root.editEventRequested(
                                    modelData,
                                    root.nowDate.getDate(),
                                    root.nowDate.getMonth() + 1,
                                    root.nowDate.getFullYear()
                                )
                            }
                        }

                        // ── Upcoming section ──
                        Text {
                            visible: root.upcomingGroups.length > 0
                            Layout.fillWidth: true
                            Layout.topMargin: (root.todayUpcoming.length > 0 || root.todayPast.length > 0) ? 6 : 2
                            Layout.leftMargin: 4
                            text: "Upcoming"
                            font.family: Config.defaultFont
                            font.pixelSize: Styling.fontSize(-2)
                            font.weight: Font.Bold
                            color: Colors.overSurface
                        }

                        Repeater {
                            model: root.upcomingGroups
                            delegate: ColumnLayout {
                                id: dayGroupCol
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 4

                                StyledRect {
                                    variant: dayHeaderMouse.containsMouse ? "focus" : "transparent"
                                    Layout.fillWidth: true
                                    implicitHeight: 22
                                    radius: Styling.radius(-4)

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.leftMargin: 4
                                        anchors.right: parent.right
                                        anchors.rightMargin: 4
                                        text: dayGroupCol.modelData.label
                                        font.family: Config.defaultFont
                                        font.pixelSize: Styling.fontSize(-3)
                                        font.weight: Font.DemiBold
                                        color: Colors.outline
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: dayHeaderMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.dateRequested(
                                            dayGroupCol.modelData.day,
                                            dayGroupCol.modelData.month,
                                            dayGroupCol.modelData.year
                                        )
                                    }
                                }

                                Repeater {
                                    model: dayGroupCol.modelData.events
                                    delegate: AgendaEventCard {
                                        required property var modelData
                                        event: modelData
                                        onClicked: root.editEventRequested(
                                            modelData,
                                            dayGroupCol.modelData.day,
                                            dayGroupCol.modelData.month,
                                            dayGroupCol.modelData.year
                                        )
                                    }
                                }
                            }
                        }

                        Item {
                            Layout.preferredHeight: 4
                        }
                    }
                }

                // Empty / disconnected states
                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - 24
                    spacing: 10
                    visible: root.todayUpcoming.length === 0 && root.todayPast.length === 0 && root.upcomingGroups.length === 0

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Icons.calendarBlank
                        font.family: Icons.font
                        font.pixelSize: 32
                        color: Colors.outline
                        opacity: 0.45
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignHCenter
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: CalendarService.hasAccounts ? "No today or upcoming events" : "No calendar connected"
                        font.family: Config.defaultFont
                        font.pixelSize: Styling.fontSize(-2)
                        color: Colors.outline
                    }

                    StyledRect {
                        visible: !CalendarService.hasAccounts
                        Layout.alignment: Qt.AlignHCenter
                        variant: connectMouse.containsMouse ? "primaryfocus" : "primary"
                        implicitWidth: connectLabel.implicitWidth + 16
                        implicitHeight: 28
                        radius: Styling.radius(-2)

                        Text {
                            id: connectLabel
                            anchors.centerIn: parent
                            text: "Calendar Settings"
                            font.family: Config.defaultFont
                            font.pixelSize: Styling.fontSize(-3)
                            font.weight: Font.DemiBold
                            color: Styling.srItem("primary")
                        }

                        MouseArea {
                            id: connectMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openCalendarSettings()
                        }
                    }
                }
            }
        }
    }
}
