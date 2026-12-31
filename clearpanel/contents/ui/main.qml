// SPDX-License-Identifier: GPL-3.0-or-later
// Plasmatile Clear Panel: shows nothing, only makes the panel it sits in fully transparent, the
// same way Plasmatile does (package/contents/ui/main.qml). For panels without a Plasmatile.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: main
    // Hidden widgets take no room; in edit mode Plasma shows them, so it can be found and removed
    Plasmoid.status: PlasmaCore.Types.HiddenStatus
    preferredRepresentation: fullRepresentation
    fullRepresentation: Item {
        Layout.minimumWidth: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? 0 : Kirigami.Units.iconSizes.medium
        Layout.minimumHeight: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? Kirigami.Units.iconSizes.medium : 0
        Kirigami.Icon { anchors.fill: parent; source: Plasmoid.icon }
    }

    // ---- Plasmatile on the same monitor: its settings apply. All widgets run in the same engine,
    // so this is the very list in which the Plasmatile panels register (null = not installed).
    property var shared: null
    function findShared() {
        const dir = Qt.resolvedUrl("../../../io.github.spider.plasmatile/contents/ui/shared")
        try {
            return Qt.createQmlObject('import QtQml; import "' + dir + '"; QtObject { readonly property var list: SharedSettings }', main).list
        } catch (e) { return null }
    }
    readonly property var neighbours: shared ? shared.names.filter(n => n.screen && n.screen() === main.Screen.name) : []
    // A Plasmatile in this very panel already does the work itself
    readonly property bool managed: neighbours.some(n => n.window() === panelWindow)
    readonly property var settings: Plasmoid.configuration.followPlasmatile && neighbours.length > 0 ? neighbours[0].config : Plasmoid.configuration

    // ---- From here on as in Plasmatile
    readonly property var panelWindow: Window.window
    property var panelItem: null
    readonly property bool overWindow: !!panelItem && !!panelWindow && panelWindow.visibilityMode !== 0 && panelItem.touchingWindow
    readonly property bool clear: !managed && settings.panelClear && !(settings.panelClearFree && overWindow)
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
    Component.onCompleted: { shared = findShared(); Qt.callLater(attach) }
    Component.onDestruction: if (cleared) cleared.backgroundHints = hintsBefore

    Loader {
        readonly property bool lines: main.cleared !== null && main.settings.panelClearLines
        active: !main.managed && main.panelItem !== null && (lines || main.settings.panelClearFlip)
        sourceComponent: TaskStrips {
            panel: main.panelItem.containment; location: main.panelItem.containment.plasmoid.location
            lines: parent.lines; flip: main.settings.panelClearFlip
        }
    }

    // stays loaded while switched off: it then gives the panel its old thickness back
    Loader {
        active: main.panelItem !== null
        sourceComponent: PanelOutline {
            parent: main.panelItem; view: main.panelItem; window: main.panelWindow
            store: Plasmoid.configuration
            on: !main.managed && main.settings.panelOutline
            choice: main.settings.panelOutlineColor; line: main.settings.panelOutlineWidth
            strong: main.cleared !== null && main.settings.panelClearLines
        }
    }
}
