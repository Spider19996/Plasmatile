// Modified for Plasmatile (2026).
/*
    SPDX-FileCopyrightText: 2014-2015 Harald Sitter <sitter@kde.org>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

import QtQuick

import org.kde.plasma.private.volume


ListItemBase {
    Accessible.onToggleAction: setAsDefault()
    Keys.onSpacePressed: setAsDefault()
    draggable: false
    // Plasmatile: always the device name (instead of only the port, like "Microphone", with the name on hover)
    label: ListView.view.count > 1 ? nodeName(model.PulseObject) : model.Description || nodeName(model.PulseObject)
}
