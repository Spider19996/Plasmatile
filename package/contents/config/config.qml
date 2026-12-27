// SPDX-License-Identifier: GPL-3.0-or-later
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("Backup")
        icon: "document-save"
        source: "config/ConfigBackup.qml"
    }
    ConfigCategory {
        name: i18n("Self-check")
        icon: "utilities-system-monitor"
        source: "config/ConfigDiagnostics.qml"
    }
}
