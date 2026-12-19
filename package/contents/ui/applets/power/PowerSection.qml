// SPDX-License-Identifier: GPL-3.0-or-later
// Power section modelled on KDE's battery applet (powerdevil, LGPL-2.0-or-later):
// PowerProfileItem.qml, InhibitionItem.qml and InhibitionHint.qml are taken over unchanged,
// the data sources (PowerProfilesControl, InhibitionControl, BatteryControlModel) are the
// installed private Plasma modules. No other applet is hosted.
import QtQuick
import QtQuick.Layouts

import org.kde.plasma.private.batterymonitor
import org.kde.plasma.private.battery

ColumnLayout {
    id: sec
    spacing: 0
    property string mode: "profile"   // "profile" = Energieprofil, "inhibit" = Standby/Sperre blockieren

    PowerProfilesControl { id: powerProfilesControl }
    InhibitionControl { id: inhibitionControl }
    BatteryControlModel { id: batteryControl }

    PowerProfileItem {
        visible: sec.mode === "profile"
        Layout.fillWidth: true
        profilesInstalled: powerProfilesControl.isPowerProfileDaemonInstalled
        profilesAvailable: powerProfilesControl.profiles.length > 0
        activeProfile: powerProfilesControl.activeProfile
        activeProfileError: powerProfilesControl.profileError
        inhibitionReason: powerProfilesControl.inhibitionReason
        degradationReason: powerProfilesControl.degradationReason
        profileHolds: powerProfilesControl.profileHolds
        isTlpInstalled: powerProfilesControl.isTlpInstalled
        onActivateProfileRequested: profile => {
            powerProfilesControl.isSilent = true
            if (profile !== powerProfilesControl.activeProfile) powerProfilesControl.setProfile(profile)
        }
    }

    InhibitionItem {
        visible: sec.mode === "inhibit"
        Layout.fillWidth: true
        requestedInhibitions: inhibitionControl.requestedInhibitions
        isManuallyInhibited: inhibitionControl.isManuallyInhibited
        isManuallyInhibitedError: inhibitionControl.isManuallyInhibitedError
        inhibitsLidAction: inhibitionControl.isLidPresent && !inhibitionControl.triggersLidAction
        pluggedIn: batteryControl.pluggedIn
        onInhibitionChangeRequested: inhibit => {
            inhibitionControl.isSilent = true
            if (inhibit) inhibitionControl.inhibit(i18nd("plasma_applet_org.kde.plasma.battery", "Plasmatile has enabled suppressing sleep and screen locking"))
            else inhibitionControl.uninhibit()
        }
    }
    Item { Layout.fillHeight: true }
}
