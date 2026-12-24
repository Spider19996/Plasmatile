// SPDX-License-Identifier: GPL-3.0-or-later
// Settings: how the clock looks in the panel. Only what applies to the chosen kind of clock is shown.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

GridLayout {
    id: grid
    columns: 2
    columnSpacing: Kirigami.Units.largeSpacing
    readonly property var cfg: Plasmoid.configuration
    readonly property bool large: cfg.clockAnalog && cfg.clockLarge
    readonly property bool small: cfg.clockAnalog && !cfg.clockLarge   // an icon: no date

    component Name: PlasmaComponents.Label { Layout.alignment: Qt.AlignRight | Qt.AlignVCenter }
    component Heading: PlasmaComponents.Label { Layout.columnSpan: 2; font.bold: true }
    component Choice: PlasmaComponents.ComboBox { Layout.fillWidth: true }
    component Toggle: PlasmaComponents.CheckBox {
        property string key
        Layout.columnSpan: 2
        checked: grid.cfg[key]
        onToggled: grid.cfg[key] = checked
    }

    Heading { text: i18nc("@title settings of the clock face", "Clock") }
    Name { text: i18nc("@label kind of clock", "Style") }
    Choice {
        model: [i18n("Digital"), i18n("Analog (small)"), i18n("Analog (large)")]
        currentIndex: !grid.cfg.clockAnalog ? 0 : grid.cfg.clockLarge ? 2 : 1
        onActivated: i => { if (i > 0) grid.cfg.clockLarge = i === 2; grid.cfg.clockAnalog = i > 0 }
    }
    Name { visible: grid.large; text: i18nc("@label shape of the dial", "Shape") }
    Choice {
        visible: grid.large
        model: [i18n("Rectangular"), i18n("Octagonal")]
        currentIndex: grid.cfg.clockOctagon ? 1 : 0
        onActivated: i => grid.cfg.clockOctagon = i === 1
    }
    Name { visible: !grid.cfg.clockAnalog; text: i18n("Alignment") }
    Choice {
        visible: !grid.cfg.clockAnalog
        model: [i18nc("@item alignment", "Left"), i18n("Centered"), i18nc("@item alignment", "Right")]
        currentIndex: grid.cfg.clockAlign
        onActivated: i => grid.cfg.clockAlign = i
    }
    Toggle { visible: grid.large; key: "clockFrame"; text: i18n("Frame") }
    Toggle { key: "clockSeconds"; text: i18n("Show seconds") }

    Heading { visible: !grid.small; Layout.topMargin: Kirigami.Units.largeSpacing; text: i18n("Date") }
    Toggle { visible: !grid.small; key: "clockShowDate"; text: i18n("Show date") }
    Name { visible: grid.large; enabled: grid.cfg.clockShowDate; text: i18nc("@label place of the date", "Position") }
    Choice {
        visible: grid.large
        enabled: grid.cfg.clockShowDate
        model: [i18n("In the dial"), i18n("Left of the dial"), i18n("Right of the dial")]
        currentIndex: grid.cfg.clockDatePlace
        onActivated: i => grid.cfg.clockDatePlace = i
    }
    Toggle { visible: !grid.small; enabled: grid.cfg.clockShowDate; key: "clockDateBold"; text: i18n("Bold date") }
}
