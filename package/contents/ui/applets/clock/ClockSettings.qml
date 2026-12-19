// SPDX-License-Identifier: GPL-3.0-or-later
// Clock settings (selection like in KDE's settings pages)
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.workspace.calendar as PlasmaCalendar
import org.kde.plasma.private.digitalclock
import org.kde.kitemmodels as KItemModels
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: page
    signal done()

    PlasmaComponents.ToolButton { icon.name: "go-previous"; text: "Zurück zum Kalender"; onClicked: page.done() }

    GridLayout {
        columns: 2
        Layout.leftMargin: Kirigami.Units.largeSpacing
        PlasmaComponents.Label { text: "In der Leiste" }
        Row {
            PlasmaComponents.RadioButton { text: "Digital"; checked: !Plasmoid.configuration.clockAnalog; onToggled: Plasmoid.configuration.clockAnalog = false }
            PlasmaComponents.RadioButton { text: "Analog"; checked: Plasmoid.configuration.clockAnalog; onToggled: Plasmoid.configuration.clockAnalog = true }
        }
        Item { implicitWidth: 1 }
        PlasmaComponents.CheckBox { text: "Datum anzeigen"; enabled: !Plasmoid.configuration.clockAnalog; checked: Plasmoid.configuration.clockShowDate; onToggled: Plasmoid.configuration.clockShowDate = checked }
        Item { implicitWidth: 1 }
        PlasmaComponents.CheckBox { text: "Sekunden anzeigen"; checked: Plasmoid.configuration.clockSeconds; onToggled: Plasmoid.configuration.clockSeconds = checked }
        PlasmaComponents.Label { text: "Ausrichtung" }
        Row {
            enabled: !Plasmoid.configuration.clockAnalog
            Repeater {
                model: ["Linksbündig", "Zentriert", "Rechtsbündig"]
                delegate: PlasmaComponents.RadioButton {
                    required property string modelData
                    required property int index
                    text: modelData
                    checked: Plasmoid.configuration.clockAlign === index
                    onToggled: Plasmoid.configuration.clockAlign = index
                }
            }
        }
        PlasmaComponents.Label { text: "Kalender" }
        PlasmaComponents.CheckBox { text: "Wochennummern"; checked: Plasmoid.configuration.clockWeekNumbers; onToggled: Plasmoid.configuration.clockWeekNumbers = checked }
    }

    // Events: Plasma calendar plugins (holidays, moon phases, ...)
    PlasmaCalendar.EventPluginsManager {
        id: plugins
        Component.onCompleted: enabledPlugins = Plasmoid.configuration.clockPlugins
    }
    Flow {
        Layout.fillWidth: true
        Layout.leftMargin: Kirigami.Units.largeSpacing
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
    PlasmaComponents.Label { text: "Weitere Zeitzonen"; font.bold: true; Layout.leftMargin: Kirigami.Units.largeSpacing }
    PlasmaComponents.TextField { id: search; Layout.fillWidth: true; placeholderText: "Stadt suchen …" }
    TimeZoneModel {
        id: zones
        property bool ready: false   // read first, then write changes back
        Component.onCompleted: { selectedTimeZones = Plasmoid.configuration.clockTimeZones; ready = true }
        onSelectedTimeZonesChanged: if (ready) Plasmoid.configuration.clockTimeZones = selectedTimeZones
    }
    PlasmaComponents.ScrollView {
        Layout.fillWidth: true
        Layout.fillHeight: true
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
