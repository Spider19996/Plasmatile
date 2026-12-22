// SPDX-License-Identifier: GPL-3.0-or-later
// Plasmatile: context menu of a tray icon
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras

QtObject {
    id: trayMenus
    required property Item root
    // ---- Context menu of a tray icon (dbusmenu) as a native menu: gets the Qt style like the original ----
    property var menuRef: null
    // Plasma's own QMenu wrapper. A fresh menu for every opening; every entry is owned by its menu,
    // otherwise the garbage collector may remove entries while the menu is shown
    property var trayMenu: null
    readonly property Component menuComp: Component { PlasmaExtras.Menu {} }
    readonly property Component menuItemComp: Component { PlasmaExtras.MenuItem {} }
    function fillMenu(menu, items) {
        for (const it of items) {
            if (it.separator) { menu.addMenuItem(menuItemComp.createObject(menu, { separator: true })); continue }
            const mi = menuItemComp.createObject(menu, { text: it.label, enabled: it.enabled,
                checkable: it.checkType !== "", checked: it.checked, icon: it.icon || "" })
            if (it.children.length > 0) {
                fillMenu(menuComp.createObject(mi, { visualParent: mi.action }), it.children)
            } else {
                const id = it.id
                mi.clicked.connect(() => root.backend.menuEvent(trayMenus.menuRef, id))
            }
            menu.addMenuItem(mi)
        }
    }
    function show(source, visualItem) {
        root.backend.fetchMenu(source, (items, ref) => {
            if (!items || items.length === 0) {   // app without dbusmenu: request its own ContextMenu
                const p = visualItem.mapToGlobal(0, 0); root.backend.sniAct(source, "ContextMenu", p.x, p.y); return
            }
            trayMenus.menuRef = ref
            if (trayMenu) trayMenu.destroy()
            trayMenu = menuComp.createObject(root, { visualParent: visualItem,
                placement: Plasmoid.location === PlasmaCore.Types.TopEdge ? PlasmaExtras.Menu.BottomPosedLeftAlignedPopup
                         : PlasmaExtras.Menu.TopPosedLeftAlignedPopup })
            fillMenu(trayMenu, items)
            trayMenu.openRelative()
        })
    }
}
