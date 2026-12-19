// SPDX-License-Identifier: GPL-3.0-or-later
// Media player without cover image: one flat row of player selection, title and buttons
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQml.Models
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.private.mpris as Mpris
import org.kde.kirigami as Kirigami

RowLayout {
    id: bar
    required property var model        // Mpris2Model of the media module
    // if the chosen player is stopped, the row shows the first one playing or paused
    readonly property var player: {
        const cur = model.currentPlayer
        if (cur && cur.playbackStatus > Mpris.PlaybackStatus.Stopped) return cur
        let paused = null
        for (let i = 0; i < players.count; i++) {
            const c = players.objectAt(i)?.container
            if (c?.playbackStatus === Mpris.PlaybackStatus.Playing) return c
            if (c?.playbackStatus === Mpris.PlaybackStatus.Paused) paused = paused || c
        }
        return paused
    }
    readonly property bool playing: !!player && player.playbackStatus === Mpris.PlaybackStatus.Playing
    spacing: 0

    PlasmaComponents.ToolButton {
        id: playerButton
        readonly property var current: (players.count, players.objectAt(bar.model.currentIndex))
        icon.name: !current?.iconName || current.iconName === "emblem-favorite" ? "tools-wizard" : current.iconName
        display: PlasmaComponents.AbstractButton.IconOnly
        text: i18n("Choose media player")
        enabled: players.count > 1
        onClicked: menu.popup(playerButton, 0, -menu.implicitHeight)
        QQC2.Menu {
            id: menu
            Instantiator {
                id: players
                model: bar.model
                delegate: QQC2.MenuItem {
                    required property string iconName
                    required property bool isMultiplexer
                    required property string identity
                    required property int index
                    required property var container
                    // only players that are playing or paused
                    readonly property bool active: isMultiplexer || (container?.playbackStatus ?? 0) > Mpris.PlaybackStatus.Stopped
                    visible: active
                    height: active ? implicitHeight : 0
                    text: isMultiplexer ? i18n("Automatic") : identity
                    icon.name: isMultiplexer ? "tools-wizard" : iconName
                    checkable: true
                    checked: bar.model.currentIndex === index
                    onTriggered: bar.model.currentIndex = index
                }
                onObjectAdded: (i, item) => menu.insertItem(i, item)
                onObjectRemoved: (i, item) => menu.removeItem(item)
            }
        }
    }
    PlasmaComponents.Label {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.leftMargin: Kirigami.Units.smallSpacing
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
        text: !bar.player || !bar.player.track ? i18n("Nothing playing")
              : bar.player.artist ? bar.player.track + " – " + bar.player.artist : bar.player.track
    }
    PlasmaComponents.ToolButton {
        icon.name: "media-skip-backward"
        enabled: !!bar.player && bar.player.canGoPrevious
        onClicked: bar.player.Previous()
    }
    PlasmaComponents.ToolButton {
        icon.name: bar.playing ? "media-playback-pause" : "media-playback-start"
        enabled: !!bar.player && (bar.playing ? bar.player.canPause : bar.player.canPlay)
        onClicked: bar.playing ? bar.player.Pause() : bar.player.Play()
    }
    PlasmaComponents.ToolButton {
        icon.name: "media-skip-forward"
        enabled: !!bar.player && bar.player.canGoNext
        onClicked: bar.player.Next()
    }
}
