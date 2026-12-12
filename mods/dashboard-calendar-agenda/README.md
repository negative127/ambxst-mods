# Dashboard Calendar Agenda

Dedicated Control Centre calendar workspace built on top of `community.calendar-integration`.

## Changes
- Removes `NotificationHistory` from the Control Centre right-hand pane (`WidgetsTab.qml`), replacing the default view (`calDay === 0`) with `CalendarAgendaPanel.qml` showing **Today** (live/upcoming + earlier today) and **Upcoming** events grouped by day.
- Removes the off-screen `todayEventsPanel` below the Calendar and sizes the Calendar grid cleanly (`Math.max(256, ...)`), eliminating unnecessary scrolling while keeping Quick Controls drawer expansion intact.
- Clicking any event in Agenda opens `EventDetailPanel` straight in edit mode; clicking an upcoming day header opens that day's detail panel; clicking the selected day in the Calendar toggles back to Agenda.
- Widens `DashboardView` from `900px` to `960px` to give the right-hand Calendar Agenda / Event Detail pane extra room while leaving the Media Player card unchanged.
