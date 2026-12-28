// SPDX-License-Identifier: GPL-3.0-or-later
// On a transparent panel: of the frame the task manager draws behind each window only the
// line at the edge stays. The frame is the theme's own (widgets/tasks), so colour and states
// are the theme's; it is clipped to the line and drawn stronger. Under the pointer the whole frame shows as usual.
import QtQuick
import org.kde.plasma.core as PlasmaCore

Item {
    id: strips
    required property Item panel   // the panel containment
    required property int location
    readonly property int line: 3  // width of the line including its soft edge
    readonly property int strength: 4
    property bool flip: false      // line on the side towards the screen edge instead
    property var made: []

    Component {
        id: strip
        Item {
            id: cut
            required property Item frame
            readonly property bool hovered: String(frame.prefix).indexOf("hover") >= 0
            // the line is on the side of the task that faces the desktop
            readonly property bool vertical: strips.location === PlasmaCore.Types.LeftEdge || strips.location === PlasmaCore.Types.RightEdge
            readonly property real cutX: strips.location === PlasmaCore.Types.LeftEdge ? frame.width - strips.line : 0
            readonly property real cutY: strips.location === PlasmaCore.Types.TopEdge ? frame.height - strips.line : 0
            // flipped: the same cut, mirrored, at the opposite side
            x: frame.x + (strips.flip && vertical ? frame.width - width - cutX : cutX)
            y: frame.y + (strips.flip && !vertical ? frame.height - height - cutY : cutY)
            width: vertical ? strips.line : frame.width
            height: vertical ? frame.height : strips.line
            visible: !hovered && frame.visible
            // the theme draws the line very faint: laid on top of itself it gets stronger, same colour
            Repeater {
                model: strips.strength
                ShaderEffectSource {
                    anchors.fill: parent
                    sourceItem: cut.frame
                    sourceRect: Qt.rect(cut.cutX, cut.cutY, cut.width, cut.height)
                    hideSource: !cut.hovered
                    textureMirroring: !strips.flip ? ShaderEffectSource.NoMirroring
                        : cut.vertical ? ShaderEffectSource.MirrorHorizontally : ShaderEffectSource.MirrorVertically
                }
            }
        }
    }

    // windows come and go: look again every second
    function scan(item) {
        for (const child of item.children) {
            if (String(child.imagePath) === "widgets/tasks") {
                if (!made.some(s => s && s.frame === child)) {
                    const s = strip.createObject(child.parent, { frame: child })
                    made.push(s)
                }
            } else scan(child)
        }
    }
    Timer {
        interval: 1000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: { strips.made = strips.made.filter(s => s && s.frame); strips.scan(strips.panel) }
    }
    Component.onDestruction: { for (const s of made) if (s) s.destroy() }
}
