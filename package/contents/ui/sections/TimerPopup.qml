// SPDX-License-Identifier: GPL-3.0-or-later
// Popup of the timer tile
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: page
    property var module: null
    readonly property real popupHeight: implicitHeight + Kirigami.Units.smallSpacing   // only as high as the content
    readonly property int chosen: hours.value * 3600 + minutes.value * 60 + seconds.value
    readonly property bool running: !!module && module.running
    spacing: Kirigami.Units.largeSpacing

    function show(s) { hours.value = Math.floor(s / 3600); minutes.value = Math.floor(s / 60) % 60; seconds.value = s % 60 }
    Component.onCompleted: show(Plasmoid.configuration.timerSeconds)
    function start() { Plasmoid.configuration.timerSeconds = chosen; module.start(chosen) }

    component Part: ColumnLayout {
        property alias value: box.value
        property alias to: box.to
        property alias text: label.text
        PlasmaComponents.SpinBox { id: box; editable: true; Layout.alignment: Qt.AlignHCenter }
        PlasmaComponents.Label { id: label; Layout.alignment: Qt.AlignHCenter }
    }

    PlasmaComponents.Label {
        visible: page.running
        Layout.alignment: Qt.AlignHCenter
        text: page.running ? module.clock(module.left) : ""
        font.pixelSize: Kirigami.Units.gridUnit * 3
        font.features: ({ "tnum": 1 })
    }
    RowLayout {
        visible: !page.running
        Layout.alignment: Qt.AlignHCenter
        Part { id: hours; to: 23; text: i18n("Hours") }
        Part { id: minutes; to: 59; text: i18n("Minutes") }
        Part { id: seconds; to: 59; text: i18n("Seconds") }
    }
    RowLayout {
        visible: !page.running
        Layout.alignment: Qt.AlignHCenter
        Repeater {
            model: [1, 5, 10, 15, 30]
            delegate: PlasmaComponents.Button {
                required property int modelData
                text: i18n("%1 min", modelData)
                onClicked: page.show(modelData * 60)
            }
        }
    }
    PlasmaComponents.Button {
        Layout.alignment: Qt.AlignHCenter
        text: page.running ? i18n("Stop") : i18n("Start")
        icon.name: page.running ? "media-playback-stop" : "media-playback-start"
        enabled: !!module && (page.running || page.chosen > 0)
        onClicked: page.running ? module.stop() : page.start()
    }
    PlasmaComponents.CheckBox {
        Layout.alignment: Qt.AlignHCenter
        text: i18n("Ring when finished")
        checked: Plasmoid.configuration.timerSound
        onToggled: Plasmoid.configuration.timerSound = checked
    }
}
