// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.mpris as Mpris
TrayModule {
    pluginName: "org.kde.plasma.mediacontroller"; title: i18n("Media player")
    popup: "applets/mediacontroller/MediaPopup.qml"
    readonly property var player: model.currentPlayer
    readonly property int playback: player ? player.playbackStatus : 0
    icon: playback === Mpris.PlaybackStatus.Playing ? "media-playback-playing-symbolic"
        : playback === Mpris.PlaybackStatus.Paused ? "media-playback-paused-symbolic" : "media-playback-stopped-symbolic"
    canAuto: true
    status: playback > Mpris.PlaybackStatus.Stopped ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.PassiveStatus
    readonly property var model: Mpris.Mpris2Model {}
    function middle() { if (!player) return; if (playback === Mpris.PlaybackStatus.Playing) player.Pause(); else player.Play() }
}
