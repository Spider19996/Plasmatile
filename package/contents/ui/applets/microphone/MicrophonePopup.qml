// SPDX-License-Identifier: GPL-3.0-or-later
// Who is recording right now, and mute the microphone
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.private.volume
import org.kde.kirigami as Kirigami

Item {
    readonly property real popupHeight: column.implicitHeight + Kirigami.Units.largeSpacing * 2
    implicitHeight: popupHeight
    readonly property var source: PreferredDevice.source

    ColumnLayout {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Kirigami.Units.largeSpacing }
        Repeater {
            id: users
            model: PulseObjectFilterModel {
                filters: [ { role: "VirtualStream", value: false }, { role: "Corked", value: false } ]
                sourceModel: SourceOutputModel {}
            }
            delegate: RowLayout {
                required property var model
                Kirigami.Icon { source: "audio-input-microphone"; implicitWidth: Kirigami.Units.iconSizes.small; implicitHeight: implicitWidth }
                PlasmaComponents.Label {
                    text: model.Client ? model.Client.name : model.Name
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
        }
        PlasmaComponents.Label { visible: users.count === 0; text: "Kein Programm nimmt gerade auf."; opacity: 0.7 }
        PlasmaComponents.Button {
            enabled: !!source
            icon.name: source && source.muted ? "audio-input-microphone" : "microphone-sensitivity-muted"
            text: source && source.muted ? "Stummschaltung aufheben" : "Mikrofon stummschalten"
            onClicked: source.muted = !source.muted
        }
    }
}
