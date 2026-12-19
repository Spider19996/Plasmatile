// Modified for Plasmatile (2026).
/*
    SPDX-FileCopyrightText: 2014 Martin Gräßlin <mgraesslin@kde.org>
    SPDX-FileCopyrightText: 2014 Kai Uwe Broulik <kde@privat.broulik.de>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2 // For StackView
import QtQuick.Templates as T
import org.kde.plasma.core as PlasmaCore
import org.kde.ksvg as KSvg
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

import org.kde.plasma.private.clipboard as Private

Item {
    id: main
    property bool expanded: true
    readonly property bool hideOnWindowDeactivate: false
    readonly property bool isClipboardEmpty: historyModel.sourceCount === 0

    function clearHistory() { (dialogItem.clipboardMenu as Private.ClipboardMenu).clearHistory() }

    PlasmaCore.Action {
        id: clearAction
        text: i18nd("plasma_applet_org.kde.plasma.clipboard", "Clear History")
        icon.name: "edit-clear-history"
        visible: !main.isClipboardEmpty && !(dialogItem.clipboardMenu as Private.ClipboardMenu)?.editing
        onTriggered: main.clearHistory()
    }

    Private.KlipperInterface { id: klipper }
    Private.HistoryModel { id: historyModel }

    PlasmaExtras.Representation {
        id: dialogItem
        anchors.fill: parent
        collapseMarginsHint: true
        focus: true
        header: stack.currentItem.header

        readonly property var appletInterface: main
        readonly property alias clipboardMenu: stack.initialItem // Required to let the outside world access the property

        Keys.forwardTo: [stack.currentItem]

        Connections {
            target: main
            function onExpandedChanged(expanded) {
                if (expanded) {
                    ((stack.initialItem as Private.ClipboardMenu).view as ListView).currentIndex = -1;
                    ((stack.initialItem as Private.ClipboardMenu).view as ListView).positionViewAtBeginning();
                } else {
                    clipboardMenu.clearFilter();
                }
            }
        }

        QQC2.StackView {
            id: stack
            anchors.fill: parent
            initialItem: Private.ClipboardMenu {
                id: clipboardMenu
                expanded: main.expanded
                dialogItem: dialogItem
                model: historyModel
                showsClearHistoryButton: clearAction.visible
                barcodeType: "QRCode"
                showHeader: false

                onItemSelected: if (main.hideOnWindowDeactivate) {
                    main.expanded = false;
                }
            }
        }
    }
}
