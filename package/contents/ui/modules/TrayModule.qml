// SPDX-License-Identifier: GPL-3.0-or-later
// Base of a tray module: replaces the former hosting of the original applets.
// Every module provides icon, status and popup file; icon/status logic comes from the original applets (KDE v6.7.4).
import QtQuick
import org.kde.plasma.core as PlasmaCore

QtObject {
    property string pluginName
    property string title
    property string icon: ""
    property int status: PlasmaCore.Types.ActiveStatus
    property bool canAuto: false       // status turns passive at times: "only when needed" has an effect
    property string popup: ""          // relative to ui/
    property string view: ""           // like popup, but never an own section
    property bool opensView: false     // a click shows "view" instead of calling activate()
    property string badge: ""          // short text over the panel icon
    property string face: ""           // own representation in the panel instead of an icon
    // Tile (top of the overview): label, state and quick action; default = open popup
    property string tileLabel: ""
    property bool tileOn: false
    property var tileAction: null      // function() or null
    property var tileAlt: null         // Right click on the tile: function() or null (= popup)
    property bool highlight: false     // Mark the panel icon as active
    property string tint: ""           // Colour the icon itself: "accent" or "negative" (red)
    property string tip: ""            // Text shown while hovering the panel icon
    property bool activateOnDrag: false // Dragging over the panel icon triggers it
    function wheel(delta) {}           // Mouse wheel on the panel icon
    function activate() {}             // Left click if there is no popup
    function middle() {}               // Middle click on the panel icon
}
