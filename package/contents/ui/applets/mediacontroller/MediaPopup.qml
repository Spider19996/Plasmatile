// Modified for Plasmatile (2026).
/*
    SPDX-FileCopyrightText: 2013 Sebastian Kügler <sebas@kde.org>
    SPDX-FileCopyrightText: 2014 Kai Uwe Broulik <kde@privat.broulik.de>
    SPDX-FileCopyrightText: 2020 Ismael Asensio <isma.af@gmail.com>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.mpris as Mpris
import org.kde.kirigami as Kirigami

Item {
    id: root
    property bool expanded: true
    readonly property int switchWidth: Kirigami.Units.gridUnit * 14
    readonly property int switchHeight: Kirigami.Units.gridUnit * 10
    readonly property bool inPanel: false
    readonly property bool compactInPanel: false
    QtObject { id: cfg }


    readonly property int volumePercentStep: config.volumeStep

    // BEGIN model properties
    readonly property string track: mpris2Model.currentPlayer?.track ?? ""
    readonly property string artist: mpris2Model.currentPlayer?.artist ?? ""
    readonly property string album: mpris2Model.currentPlayer?.album ?? ""
    readonly property string albumArt: mpris2Model.currentPlayer?.artUrl ?? ""
    readonly property string identity: mpris2Model.currentPlayer?.identity ?? ""
    readonly property bool canControl: mpris2Model.currentPlayer?.canControl ?? false
    readonly property bool canGoPrevious: mpris2Model.currentPlayer?.canGoPrevious ?? false
    readonly property bool canGoNext: mpris2Model.currentPlayer?.canGoNext ?? false
    readonly property bool canPlay: mpris2Model.currentPlayer?.canPlay ?? false
    readonly property bool canPause: mpris2Model.currentPlayer?.canPause ?? false
    readonly property bool canStop: mpris2Model.currentPlayer?.canStop ?? false
    readonly property int playbackStatus: mpris2Model.currentPlayer?.playbackStatus ?? 0
    readonly property bool isPlaying: root.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property bool canRaise: mpris2Model.currentPlayer?.canRaise ?? false
    readonly property bool canQuit: mpris2Model.currentPlayer?.canQuit ?? false
    readonly property int shuffle: mpris2Model.currentPlayer?.shuffle ?? 0
    readonly property int loopStatus: mpris2Model.currentPlayer?.loopStatus ?? 0
    readonly property real playbackRate: mpris2Model.currentPlayer?.rate ?? 1.0
    readonly property real minimumPlaybackRate: mpris2Model.currentPlayer?.minimumRate ?? 1.0
    readonly property real maximumPlaybackRate: mpris2Model.currentPlayer?.maximumRate ?? 1.0
    // END model properties


    ExpandedRepresentation { anchors.fill: parent }

    Component.onCompleted: if (expanded) mpris2Model.currentPlayer?.updatePosition() // Plasmatile: open from the start

    onExpandedChanged: {
        if (root.expanded) {
            mpris2Model.currentPlayer?.updatePosition();
        }
    }


    // Replaces GlobalConfig (C++ of the original): volume step like the original default
    QtObject { id: config; readonly property int volumeStep: 5 }

    readonly property list<PlasmaCore.Action> contextualActions: [
        PlasmaCore.Action {
            text: i18ndc("plasma_applet_org.kde.plasma.mediacontroller", "Open player window or bring it to the front if already open", "Open")
            icon.name: "go-up-symbolic"
            priority: PlasmaCore.Action.LowPriority
            visible: root.canRaise
            onTriggered: root.raise()
        },
        PlasmaCore.Action {
            text: i18ndc("plasma_applet_org.kde.plasma.mediacontroller", "Play previous track", "Previous Track")
            icon.name: Application.layoutDirection === Qt.RightToLeft ? "media-skip-forward" : "media-skip-backward"
            priority: PlasmaCore.Action.LowPriority
            visible: root.canControl
            enabled: root.canGoPrevious
            onTriggered: root.previous()
        },
        PlasmaCore.Action {
            text: i18ndc("plasma_applet_org.kde.plasma.mediacontroller", "Pause playback", "Pause")
            icon.name: "media-playback-pause"
            priority: PlasmaCore.Action.LowPriority
            visible: root.isPlaying && root.canPause
            enabled: visible
            onTriggered: root.pause()
        },
        PlasmaCore.Action {
            text: i18ndc("plasma_applet_org.kde.plasma.mediacontroller", "Start playback", "Play")
            icon.name: "media-playback-start"
            priority: PlasmaCore.Action.LowPriority
            visible: root.canControl && !root.isPlaying
            enabled: root.canPlay
            onTriggered: root.play()
        },
        PlasmaCore.Action {
            text: i18ndc("plasma_applet_org.kde.plasma.mediacontroller", "Play next track", "Next Track")
            icon.name: Application.layoutDirection === Qt.RightToLeft ? "media-skip-backward" : "media-skip-forward"
            priority: PlasmaCore.Action.LowPriority
            visible: root.canControl
            enabled: root.canGoNext
            onTriggered: root.next()
        },
        PlasmaCore.Action {
            text: i18ndc("plasma_applet_org.kde.plasma.mediacontroller", "Stop playback", "Stop")
            icon.name: "media-playback-stop"
            priority: PlasmaCore.Action.LowPriority
            visible: root.canControl
            enabled: root.canStop
            onTriggered: root.stop()
        },
        PlasmaCore.Action {
            isSeparator: true
            priority: PlasmaCore.Action.LowPriority
            visible: root.canQuit
        },
        PlasmaCore.Action {
            text: i18ndc("plasma_applet_org.kde.plasma.mediacontroller", "Quit player", "Quit")
            icon.name: "application-exit"
            priority: PlasmaCore.Action.LowPriority
            visible: root.canQuit
            onTriggered: root.quit()
        }
    ]

    function previous(): void {
        mpris2Model.currentPlayer.Previous();
    }
    function next(): void {
        mpris2Model.currentPlayer.Next();
    }
    function play(): void {
        mpris2Model.currentPlayer.Play();
    }
    function pause(): void {
        mpris2Model.currentPlayer.Pause();
    }
    function togglePlaying(): void {
        if (root.isPlaying) {
            mpris2Model.currentPlayer.Pause();
        } else {
            mpris2Model.currentPlayer.Play();
        }
    }
    function stop(): void {
        mpris2Model.currentPlayer.Stop();
    }
    function quit(): void {
        mpris2Model.currentPlayer.Quit();
    }
    function raise(): void {
        mpris2Model.currentPlayer.Raise();
    }

    Mpris.Mpris2Model {
        id: mpris2Model
    }


}
