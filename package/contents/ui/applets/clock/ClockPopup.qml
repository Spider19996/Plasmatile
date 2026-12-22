// SPDX-License-Identifier: GPL-3.0-or-later
// Calendar popup; the helper functions come from main.qml of KDE's "Digital Clock"
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.clock
import org.kde.plasma.private.digitalclock
import org.kde.kirigami as Kirigami

Item {
    id: root
    property bool settings: false
    property bool expanded: true
    readonly property bool sideColumn: !!view.item && (view.item.showAgenda || view.item.showClocks)
    readonly property real popupWidth: Kirigami.Units.gridUnit * (sideColumn && !settings ? 45 : 25)
    readonly property real popupHeight: Kirigami.Units.gridUnit * (settings ? 34 : 27)
    implicitHeight: popupHeight

    readonly property var currentTime: currentClock.dateTime
    readonly property string currentTimeZone: currentClock.timeZone
    Clock { id: currentClock }

    function formatTime(dateTime, showSeconds) {
        let text = Qt.locale().toString(dateTime, Qt.locale().timeFormat(showSeconds ? Locale.LongFormat : Locale.ShortFormat).replace(/\s*t+$/, ""))
        if (dateTime.getDay() !== currentClock.dateTime.getDay()) text += " " + Qt.locale().toString(dateTime, "dddd")
        return text
    }
    function formatOffset(dateTime) {
        const offset = Math.round((dateTime - currentClock.dateTime) / 60000)
        if (offset === 0) return ""
        const a = Math.abs(offset), h = Math.floor(a / 60), m = a % 60
        return " • " + (offset > 0 ? "+" : "−") + h + (m ? ":" + String(m).padStart(2, "0") : "") + " h"
    }
    function selectedTimeZonesDeduplicatingExplicitLocalTimeZone() {
        return TimeZoneUtils.sortedTimeZones(Plasmoid.configuration.clockTimeZones
            .filter(z => z === "Local" || z !== currentClock.timeZone))
    }

    // The calendar header expects a clock widget: configure button
    PlasmaCore.Action { id: configureAction; text: i18n("Configure clock and calendar"); icon.name: "configure"; onTriggered: root.settings = true }
    readonly property QtObject calendarHost: QtObject {
        readonly property QtObject configuration: QtObject {
            property bool pin: false
            Component.onCompleted: { pin = Plasmoid.configuration.clockPin; pinChanged.connect(() => Plasmoid.configuration.clockPin = pin) }
        }
        function internalAction(name) { return configureAction }
    }

    Loader {
        id: view
        anchors.fill: parent
        visible: !root.settings
        source: "CalendarView.qml"
    }
    Loader {
        anchors.fill: parent
        active: root.settings
        sourceComponent: ClockSettings { onDone: root.settings = false }
    }
}
