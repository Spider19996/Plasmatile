// SPDX-License-Identifier: GPL-3.0-or-later
// Settings: what clicking and holding the time and the date in the panel does
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

GridLayout {
    id: grid
    columns: 3
    readonly property bool twoParts: (!Plasmoid.configuration.clockAnalog || Plasmoid.configuration.clockLarge) && Plasmoid.configuration.clockShowDate
    ClockActions { id: actions }

    component Choice: PlasmaComponents.ComboBox {
        required property string key
        Layout.fillWidth: true
        Layout.preferredWidth: Kirigami.Units.gridUnit * 9
        model: actions.list.map(a => a.text)
        currentIndex: Math.max(0, actions.list.findIndex(a => a.id === Plasmoid.configuration[key]))
        onActivated: i => Plasmoid.configuration[key] = actions.list[i].id
    }

    Item { implicitWidth: 1 }
    PlasmaComponents.Label { text: i18n("Left click") }
    PlasmaComponents.Label { text: i18n("Press and hold") }

    PlasmaComponents.Label { text: i18n("Time") }
    Choice { key: "clockClick" }
    Choice { key: "clockHold" }

    PlasmaComponents.Label { text: i18n("Date"); enabled: grid.twoParts }
    Choice { key: "dateClick"; enabled: grid.twoParts }
    Choice { key: "dateHold"; enabled: grid.twoParts }

    PlasmaComponents.Label { text: i18n("Hold time") }
    RowLayout {
        Layout.columnSpan: 2
        PlasmaComponents.Slider {
            Layout.fillWidth: true
            from: 150; to: 1500; stepSize: 50
            value: Plasmoid.configuration.clockHoldTime
            onMoved: Plasmoid.configuration.clockHoldTime = Math.round(value)
        }
        PlasmaComponents.Label { text: i18n("%1 ms", Plasmoid.configuration.clockHoldTime); font.features: ({ "tnum": 1 }) }
    }

    PlasmaComponents.CheckBox {
        Layout.columnSpan: 3
        text: i18n("The clock turns into the countdown while a timer is running")
        checked: Plasmoid.configuration.clockTimer
        onToggled: Plasmoid.configuration.clockTimer = checked
    }
}
