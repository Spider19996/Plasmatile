// Modified for Plasmatile (2026).
/*
    SPDX-FileCopyrightText: 2023 Fushan Wen <qydwhotmail@gmail.com>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.pipewire.monitor as Monitor

Item {
    id: root
    property bool expanded: true
    readonly property int switchWidth: Kirigami.Units.gridUnit * 20
    readonly property int switchHeight: Kirigami.Units.gridUnit * 14
    readonly property string icon: !monitor.detectionAvailable ? "network-disconnect-symbolic"
        : monitor.runningCount > 0 ? "camera-on-symbolic"
        : monitor.idleCount > 0 ? "camera-ready-symbolic" : "camera-off-symbolic"
    readonly property string toolTipSubText: !monitor.detectionAvailable
        ? i18ndc("plasma_applet_org.kde.plasma.cameraindicator", "@info:tooltip", "Camera indicator is unavailable")
        : monitor.runningCount
            ? i18ndcp("plasma_applet_org.kde.plasma.cameraindicator", "@info:tooltip", "A camera is in use", "%1 cameras are in use", monitor.runningCount)
            : i18ndc("plasma_applet_org.kde.plasma.cameraindicator", "@info:tooltip", "No camera is in use")

    Monitor.MediaMonitor {
        id: monitor
        role: Monitor.MediaRole.Camera
    }

    FullRepresentation { anchors.fill: parent }
}
