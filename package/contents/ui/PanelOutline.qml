// SPDX-License-Identifier: GPL-3.0-or-later
// Line (color: see OutlineColors.qml) around the panel's background, on the sides that do not lie on
// the screen edge (a floating panel gets it all around, a panel over the full width only towards the
// desktop). It grows outwards: a floating panel has room around its background; a panel lying on the
// screen edge gets thicker by the width of the line, and longer by it at every end that is free. Its
// content keeps the room it had.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

Item {
    id: outline
    required property Item view    // Plasma's panel view (Panel.qml), this item's parent
    required property var window   // the panel window
    required property var store    // configuration of this widget: remembers how much the panel was made thicker
    property bool on: false
    property string choice: ""
    property int line: 1
    property bool strong: false
    OutlineColors { id: colors; strong: outline.strong }
    readonly property int radius: Kirigami.Units.cornerRadius

    readonly property bool floating: !!view && view.floating
    readonly property int grow: on && !floating ? line : 0

    // ---- along the panel: lengthMode 0 = full width, 1 = fit content, 2 = own length
    readonly property Item content: view ? view.containment : null
    readonly property bool vertical: !!content && content.plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property int mode: window ? window.lengthMode : 0
    readonly property real preferred: !content ? 0 : vertical ? content.Layout.preferredHeight : content.Layout.preferredWidth
    readonly property bool fills: !!content && (vertical ? content.Layout.fillHeight : content.Layout.fillWidth)
    readonly property real room: !window ? 0 : vertical ? window.screenGeometry.height : window.screenGeometry.width
    // the length without the line: from what is set, not from where the window is, so it cannot swing
    readonly property real bare: !window ? 0 : mode === 2 ? window.maximumLength - store.panelOutlineLonger : preferred
    readonly property bool shorter: on && !floating && (mode === 2 || (mode === 1 && !fills)) && bare + 2 * line < room
    readonly property int before: shorter && !(window.alignment === Qt.AlignLeft && window.offset === 0) ? line : 0
    readonly property int after: shorter && !(window.alignment === Qt.AlignRight && window.offset === 0) ? line : 0

    function resize() {
        if (!view || !window || !content) return
        const thicker = grow - store.panelOutlineAdded
        if (thicker !== 0) {
            window.thickness += thicker
            store.panelOutlineAdded = grow
        }
        // own length: minimum and maximum are stored by Plasma, so remember what was added
        const longer = (mode === 2 ? before + after : 0) - store.panelOutlineLonger
        if (longer !== 0) {
            const min = window.minimumLength, max = window.maximumLength
            store.panelOutlineLonger += longer
            if (longer > 0) { window.maximumLength = max + longer; window.minimumLength = min + longer }
            else { window.minimumLength = min + longer; window.maximumLength = max + longer }
        }
        fit()
        inset()
    }
    // fit content: Plasma sets the length to the content's again with every change of it
    property bool fitted: false
    function fit() {
        if (!window || mode !== 1 || fills || (!fitted && before + after === 0)) return
        const wanted = preferred + before + after
        fitted = before + after > 0
        if (window.length !== wanted) window.length = wanted
    }
    Connections {
        target: outline.window
        function onLengthChanged() { Qt.callLater(outline.fit) }
    }
    onPreferredChanged: Qt.callLater(fit)
    // the content stays out of the added strips
    function inset(off) {
        if (!content) return
        const at = content.plasmoid.location, by = off ? 0 : grow, a = off ? 0 : before, b = off ? 0 : after
        content.anchors.topMargin = vertical ? a : at === PlasmaCore.Types.BottomEdge ? by : 0
        content.anchors.bottomMargin = vertical ? b : at === PlasmaCore.Types.TopEdge ? by : 0
        content.anchors.leftMargin = !vertical ? a : at === PlasmaCore.Types.RightEdge ? by : 0
        content.anchors.rightMargin = !vertical ? b : at === PlasmaCore.Types.LeftEdge ? by : 0
    }
    onGrowChanged: Qt.callLater(resize)
    onBeforeChanged: Qt.callLater(resize)
    onAfterChanged: Qt.callLater(resize)
    Component.onCompleted: Qt.callLater(resize)
    // the panel stays as thick: this also runs when Plasma quits
    Component.onDestruction: inset(true)

    // where the background is within the view: the same values Plasma's C++ panel view reads
    // view and window are already gone while the panel is being taken down
    readonly property int out: floating ? line : 0
    visible: on
    x: view ? view.floatingTranslucentItemOffset.x - out : 0
    y: view ? view.floatingTranslucentItemOffset.y - out : 0
    width: view ? view.width + view.rightShadowMargin + out - x : 0
    height: view ? view.height + view.bottomShadowMargin + out - y : 0
    z: 1000
    clip: true

    readonly property var screen: window ? window.screenGeometry : null
    readonly property bool atLeft: !!screen && window.x + x + out <= screen.x + 1
    readonly property bool atTop: !!screen && window.y + y + out <= screen.y + 1
    readonly property bool atRight: !!screen && window.x + x + width - out >= screen.x + screen.width - 1
    readonly property bool atBottom: !!screen && window.y + y + height - out >= screen.y + screen.height - 1

    // a side on the screen edge is pushed out of the clipped area, with its corners
    Rectangle {
        readonly property int beyond: outline.radius + outline.line
        anchors.fill: parent
        anchors.leftMargin: outline.atLeft ? -beyond : 0
        anchors.topMargin: outline.atTop ? -beyond : 0
        anchors.rightMargin: outline.atRight ? -beyond : 0
        anchors.bottomMargin: outline.atBottom ? -beyond : 0
        color: "transparent"
        border.color: colors.color(outline.choice, Kirigami.Theme)
        border.width: outline.line
        radius: outline.radius + outline.out
    }
}
