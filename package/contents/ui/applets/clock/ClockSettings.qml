// SPDX-License-Identifier: GPL-3.0-or-later
// All settings of clock and calendar; shown when the clock is selected while unlocked: one tab for the look, one for the behavior
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.workspace.calendar as PlasmaCalendar
import org.kde.plasma.private.digitalclock
import org.kde.kitemmodels as KItemModels
import org.kde.kirigami as Kirigami

ColumnLayout {
    spacing: Kirigami.Units.largeSpacing
    PlasmaComponents.TabBar {
        id: tabs
        Layout.fillWidth: true
        PlasmaComponents.TabButton { text: i18n("Appearance") }
        PlasmaComponents.TabButton { text: i18n("Behavior") }
    }
    ClockLook { visible: tabs.currentIndex === 0; Layout.fillWidth: true }
    ColumnLayout {
        visible: tabs.currentIndex === 1
        PlasmaComponents.Label { text: i18n("Clicks in the panel"); font.bold: true }
        ClockClicks { Layout.fillWidth: true }

        PlasmaComponents.Label { Layout.topMargin: Kirigami.Units.largeSpacing; text: i18n("Calendar"); font.bold: true }
        PlasmaComponents.CheckBox { text: i18n("Week numbers"); checked: Plasmoid.configuration.clockWeekNumbers; onToggled: Plasmoid.configuration.clockWeekNumbers = checked }

        // Events: Plasma calendar plugins (holidays, moon phases, ...)
        PlasmaCalendar.EventPluginsManager {
            id: plugins
            Component.onCompleted: enabledPlugins = Plasmoid.configuration.clockPlugins
        }
        Flow {
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            Repeater {
                model: plugins.model
                delegate: PlasmaComponents.CheckBox {
                    required property var model
                    text: model.display
                    checked: model.checked
                    onToggled: { model.checked = checked; Plasmoid.configuration.clockPlugins = plugins.enabledPlugins }
                }
            }
        }

        // Additional time zones next to the calendar
        PlasmaComponents.Label { Layout.topMargin: Kirigami.Units.largeSpacing; text: i18n("More time zones"); font.bold: true }
        PlasmaComponents.TextField { id: search; Layout.fillWidth: true; placeholderText: i18n("Search city …") }
        TimeZoneModel {
            id: zones
            property bool ready: false   // read first, then write changes back
            Component.onCompleted: { selectedTimeZones = Plasmoid.configuration.clockTimeZones; ready = true }
            onSelectedTimeZonesChanged: if (ready) Plasmoid.configuration.clockTimeZones = selectedTimeZones
        }
        PlasmaComponents.ScrollView {
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 9
            ListView {
                clip: true
                model: KItemModels.KSortFilterProxyModel {
                    sourceModel: zones
                    filterRoleName: "city"
                    filterString: search.text
                    filterCaseSensitivity: Qt.CaseInsensitive
                }
                delegate: PlasmaComponents.CheckDelegate {
                    required property var model
                    width: ListView.view.width
                    text: model.city
                    checked: model.checked
                    onToggled: model.checked = checked
                }
            }
        }
    }
}
