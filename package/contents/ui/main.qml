// SPDX-License-Identifier: GPL-3.0-or-later
// Plasmatile: replacement for the system tray (a containment like the original).
// The actual interface is in Shell.qml.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

ContainmentItem {
    id: main
    // The large analog clock uses the whole thickness of the panel, up to its edge (and outline)
    Plasmoid.constraintHints: Plasmoid.configuration.clockAnalog && Plasmoid.configuration.clockLarge
        ? Plasmoid.CanFillArea : Plasmoid.NoHint

    // Horizontal panel: width follows content; vertical panel: height follows content
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    Layout.minimumWidth: vertical ? 0 : shell.implicitWidth
    Layout.preferredWidth: vertical ? -1 : Layout.minimumWidth
    Layout.minimumHeight: vertical ? shell.implicitHeight : 0
    Layout.preferredHeight: vertical ? Layout.minimumHeight : -1

    // Fully transparent panel: the panel containment (not this widget) says it has no background,
    // Plasma then drops background, blur and shadow. Its own value comes back when switched off.
    readonly property var panelWindow: Window.window
    property var panelItem: null
    // Visibility mode 0 is "always visible": windows never lie under such a panel. In the other
    // modes touchingWindow says whether there is a window where the panel appears.
    readonly property bool overWindow: !!panelItem && !!panelWindow && panelWindow.visibilityMode !== 0 && panelItem.touchingWindow
    readonly property bool clear: Plasmoid.configuration.panelClear && !(Plasmoid.configuration.panelClearFree && overWindow)
    property var cleared: null
    property int hintsBefore: 0

    // Plasma's panel view (Panel.qml) is the ancestor that holds the panel containment
    function findPanelItem() {
        for (let item = main.parent; item; item = item.parent)
            if (item.panelMask !== undefined && item.containment) return item
        return null
    }
    function applyClear() {
        const panel = clear && panelItem ? panelItem.containment.plasmoid : null
        if (panel === cleared) return
        if (cleared) cleared.backgroundHints = hintsBefore
        cleared = panel
        if (!panel) return
        hintsBefore = panel.backgroundHints
        panel.backgroundHints = PlasmaCore.Types.NoBackground
    }
    onClearChanged: applyClear()
    function attach() { panelItem = findPanelItem(); applyClear() }
    onPanelWindowChanged: Qt.callLater(attach)
    Component.onCompleted: Qt.callLater(attach)
    Component.onDestruction: if (cleared) cleared.backgroundHints = hintsBefore

    Loader {
        readonly property bool lines: main.cleared !== null && Plasmoid.configuration.panelClearLines
        active: main.panelItem !== null && (lines || Plasmoid.configuration.panelClearFlip)
        sourceComponent: TaskStrips {
            panel: main.panelItem.containment; location: main.panelItem.containment.plasmoid.location
            lines: parent.lines; flip: Plasmoid.configuration.panelClearFlip
        }
    }

    // stays loaded while switched off: it then gives the panel its old thickness back
    Loader {
        active: main.panelItem !== null
        sourceComponent: PanelOutline {
            parent: main.panelItem; view: main.panelItem; window: main.panelWindow
            store: Plasmoid.configuration
            on: Plasmoid.configuration.panelOutline
            choice: Plasmoid.configuration.panelOutlineColor; line: Plasmoid.configuration.panelOutlineWidth
            strong: main.cleared !== null && Plasmoid.configuration.panelClearLines
        }
    }

    Shell {
        id: shell
        anchors.fill: parent
    }
}
