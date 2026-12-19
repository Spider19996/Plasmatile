// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.workspace.keyboardlayout as Keyboards
TrayModule {
    pluginName: "org.kde.plasma.keyboardlayout"; title: i18n("Keyboard layout")
    popup: ""
    readonly property var kb: Keyboards.KeyboardLayout {}
    readonly property bool multiple: kb.layoutsList.length > 1
    icon: "input-keyboard-symbolic"
    status: multiple ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus
    function activate() { kb.switchToNextLayout() }   // as in the original: click = next layout
    function wheel(delta) { kb.switchToNextLayout() }
}
