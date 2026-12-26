// SPDX-License-Identifier: GPL-3.0-or-later
// Where and how notification popups appear: a sample popup is dragged there or put on one of 25 fixed points, and the
// animation is chosen in a card next to it. Everything lies in a window over the whole free area: a window that follows
// the pointer itself would jitter on Wayland. It has the role of a notification, because a fullscreen window would make
// the popups move to another screen.
import QtQuick
import QtQuick.Layouts
import org.kde.ksvg as KSvg
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "native" as Notifications
import "global" as NotifGlobals

Notifications.PlaceWindow {
    id: overlay
    title: "plasmatile-place"   // tools/notification-effect.sh leaves this window alone
    readonly property var globals: NotifGlobals.Globals
    // the monitor being set up; places chosen on the others are kept until "Apply"
    readonly property var screens: Array.from(Qt.application.screens)
    property string screenName   // set once: the screen of the popups changes when a fullscreen window opens or closes
    readonly property var screen_: screens.find(s => s.name === screenName) || screens[0]
    readonly property rect area: globals.areaOf(Qt.rect(screen_.virtualX, screen_.virtualY, screen_.width, screen_.height))
    property var chosen: ({})
    property bool moved: false   // the sample was moved on this monitor
    readonly property string domain: "plasma_applet_io.github.spider.plasmatile"   // loaded by a singleton: no translations of the widget by default
    property var slide: 0       // of the monitor being set up: a number or the name of an effect, see Globals
    readonly property bool usesEffect: typeof slide === "string"
    // choices of the animation: [value, text, usual duration, brings settings]
    property var effects: []
    readonly property var kinds: [[0, i18nd(domain, "As set in KDE")], [1, i18nd(domain, "Slide"), 0, true], [4, i18nd(domain, "Fade only")]].concat(effects, missing)
    // the chosen effect until the list is there, or if it is not installed any more
    readonly property var missing: usesEffect && !effects.some(e => e[0] === slide)
        ? [[slide, known[slide] || slide.replace(/^kwin\d_effect_/, "").replace(/_/g, " ").replace(/\b\w/g, c => c.toUpperCase()), 0, false]] : []
    readonly property int kindIndex: Math.max(0, kinds.findIndex(k => k[0] === (moves ? 1 : slide)))
    readonly property var kind: kinds[kindIndex]
    readonly property bool moves: globals.isMove(slide)
    readonly property var directions: [[1, i18nd(domain, "From the nearer side")], [5, i18nd(domain, "From the left")], [6, i18nd(domain, "From the right")],
        [2, i18nd(domain, "From above")], [3, i18nd(domain, "From below")]]
    // same order as "curves" in Globals
    readonly property var motions: [i18nd(domain, "Slowing down"), i18nd(domain, "Speeding up"), i18nd(domain, "Speeding up, then slowing down"), i18nd(domain, "Steady"),
        i18nd(domain, "Overshooting"), i18nd(domain, "Springy"), i18nd(domain, "Bouncing")]
    // the animations of KWin itself come first; the names of all others are their own
    readonly property var known: ({ scale: i18nd(domain, "Scale"), kde_tilt: i18nd(domain, "Tilt"), kde_sheet: i18nd(domain, "Sheet"),
        kde_squash: i18nd(domain, "Squash"), kde_lamp: i18nd(domain, "Magic lamp"), kde_fallapart: i18nd(domain, "Fall apart") })
    property int slideTime: 300
    property var chosenSlide: ({})
    property var chosenTime: ({})
    property int curve: 0
    property var chosenCurve: ({})
    property var picked: null   // exact fractions of the chosen fixed point; null after dragging
    readonly property bool upwards: sample.y + sample.height / 2 > area.height / 2   // further popups stack this way

    function pick(fx, fy) {
        sample.x = globals.placed(fx, 0, area.width, sample.width)
        sample.y = globals.placed(fy, 0, area.height, sample.height)
        picked = Qt.point(fx, fy)
    }
    // the sample as chosen or saved for this monitor
    function load() {
        const p = (screenName in chosen ? chosen[screenName] : globals.placeFor(screenName)).split(",").map(Number)
        const at = p.length === 2 ? Qt.point(p[0], p[1]) : Qt.point(0.5, 0)
        pick(at.x, at.y)
        moved = false
        slide = screenName in chosenSlide ? chosenSlide[screenName] : globals.slideFor(screenName)
        slideTime = screenName in chosenTime ? chosenTime[screenName] : globals.slideTimeFor(screenName)
        curve = screenName in chosenCurve ? chosenCurve[screenName] : globals.slideCurveFor(screenName)
    }
    function order(id) { const i = Object.keys(known).indexOf(id); return i < 0 ? 99 : i }
    function keep() {
        chosenSlide[screenName] = slide
        chosenTime[screenName] = slideTime
        chosenCurve[screenName] = curve
        if (moved)
            chosen[screenName] = picked ? picked.x + "," + picked.y : globals.fractionOf(sample.x, 0, area.width, sample.width) + ","
                + globals.fractionOf(sample.y, 0, area.height, sample.height)
    }
    function show_(name) {
        keep()
        endPreview()
        // shown anew: a visible window would keep the size it had on the other monitor
        visible = false
        screenName = name
        load()
        Qt.callLater(() => { visible = true; requestActivate() })
    }
    // arrow keys: to the next fixed point
    function step(dx, dy) {
        const near = f => Math.max(0, Math.min(4, Math.round(f * 4)))
        const next = (f, d) => Math.max(0, Math.min(4, near(f) + d)) / 4
        moved = true
        pick(next(globals.fractionOf(sample.x, 0, area.width, sample.width), dx),
             next(globals.fractionOf(sample.y, 0, area.height, sample.height), dy))
    }
    function preview() {
        endPreview()
        if (usesEffect) {
            loading = true
            const run = ++previews
            // the effect only works on a real window
            globals.runEffect(globals.effectCommand(slide, slideTime) + options.pairs(slide, options.changed), () => {
                if (run !== previews)
                    return   // changed again meanwhile
                tried = true
                loading = false
                if (usesEffect) {
                    sample.opacity = 0
                    real.visible = true
                    showReal.restart()
                }
            })
            return
        }
        const from = globals.slideFrom(slide, sample.x + sample.width / 2, Qt.rect(0, 0, area.width, area.height))
        away = from
        move.x = from.x
        move.y = from.y
        sample.opacity = 0
        remaining = 1
        show.restart()
    }
    // the preview runs like a real popup: comes in, stays for the time set in KDE, fades out
    property int stays: 5000   // KDE's setting, written with "Apply"
    property real remaining: 1
    property point away
    property bool loading: false
    property int previews: 0
    property bool tried: false   // KWin has the effect of a preview
    function endPreview() {
        show.stop()
        showReal.stop()
        real.visible = false
        move.x = 0
        move.y = 0
        sample.opacity = 1
        remaining = 1
    }
    function finish(apply) {
        if (apply) {
            keep()
            globals.setPlaces(chosen)
            globals.setSlides(chosenSlide, chosenTime, chosenCurve)
            if (stays !== globals.notificationSettings.popupTimeout) {
                globals.notificationSettings.popupTimeout = stays
                globals.notificationSettings.save()
            }
        }
        options.finish(apply)
        if (tried)
            globals.syncEffect()
        globals.cleanEffects()
        globals.placing = false
    }
    x: area.x
    y: area.y
    width: area.width
    height: area.height
    visible: false
    Component.onCompleted: {
        screenName = globals.screenName(globals.placingScreen) || globals.screenName(globals.targetScreen) || screens[0].name
        load()
        stays = globals.notificationSettings.popupTimeout
        globals.runEffect("list", out => effects = out.trim().split("\n").filter(l => l !== "").map(l => l.split("\t"))
            .map(e => [e[0], known[e[0]] || e[1].replace(/ \[.*\]$/, ""), Number(e[2]), e[3] === "1"])
            .sort((a, b) => order(a[0]) - order(b[0]) || a[1].localeCompare(b[1])))
        visible = true
        requestActivate()
    }

    SequentialAnimation {
        id: show
        ParallelAnimation {
            NumberAnimation { target: move; properties: "x,y"; to: 0; duration: overlay.slideTime; easing.type: overlay.globals.curves[overlay.curve][0] }
            NumberAnimation { target: sample; property: "opacity"; from: 0; to: 1; duration: 150 }
        }
        NumberAnimation { target: overlay; property: "remaining"; from: 1; to: 0; duration: overlay.stays }
        // out the way it came
        ParallelAnimation {
            NumberAnimation { target: move; property: "x"; to: overlay.away.x; duration: overlay.moves ? overlay.slideTime : 0; easing.type: overlay.globals.curves[overlay.curve][1] }
            NumberAnimation { target: move; property: "y"; to: overlay.away.y; duration: overlay.moves ? overlay.slideTime : 0; easing.type: overlay.globals.curves[overlay.curve][1] }
        }
        NumberAnimation { target: sample; property: "opacity"; to: 0; duration: 600 }
        PauseAnimation { duration: 500 }
        ScriptAction { script: { move.x = 0; move.y = 0; sample.opacity = 1; overlay.remaining = 1 } }
    }

    SequentialAnimation {
        id: showReal
        PauseAnimation { duration: overlay.slideTime }
        NumberAnimation { target: overlay; property: "remaining"; from: 1; to: 0; duration: overlay.stays }
        ScriptAction { script: real.visible = false }
        PauseAnimation { duration: overlay.slideTime + 500 }
        ScriptAction { script: overlay.endPreview() }
    }
    Notifications.NotificationWindow {
        id: real
        isCritical: true   // above this window
        visible: false
        x: overlay.area.x + sample.x
        y: overlay.area.y + sample.y
        width: sample.width
        height: sample.height
        mainItem: Loader {
            sourceComponent: noteContent
            TapHandler { onTapped: overlay.endPreview() }
        }
    }

    Component {
        id: noteContent
        ColumnLayout {
            RowLayout {
                PlasmaComponents.Label { Layout.fillWidth: true; text: "Plasmatile"; opacity: 0.7 }
                Kirigami.Icon { source: "window-close-symbolic"; implicitWidth: Kirigami.Units.iconSizes.small; implicitHeight: implicitWidth; opacity: 0.7 }
            }
            Item {
                Layout.fillWidth: true
                implicitHeight: 2
                Rectangle { width: parent.width * overlay.remaining; height: 2; color: Kirigami.Theme.highlightColor }
            }
            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                ColumnLayout {
                    spacing: 0
                    PlasmaComponents.Label { Layout.fillWidth: true; text: i18nd(overlay.domain, "Sample notification"); font.bold: true; elide: Text.ElideRight }
                    PlasmaComponents.Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: i18nd(overlay.domain, "Drag me anywhere or click a point") }
                }
                Kirigami.Icon { source: "preferences-desktop-notification"; implicitWidth: Kirigami.Units.iconSizes.large; implicitHeight: implicitWidth }
            }
        }
    }

    // background of a popup of the Plasma theme
    component Sheet: KSvg.FrameSvgItem { imagePath: "dialogs/background" }

    Rectangle {
        // not "anchors.fill: parent": the content item keeps the old size when the window moves to a smaller monitor
        width: overlay.area.width
        height: overlay.area.height
        color: Qt.rgba(0, 0, 0, 0.55)
        focus: true
        Keys.onEscapePressed: overlay.finish(false)
        Keys.onReturnPressed: overlay.finish(true)
        Keys.onEnterPressed: overlay.finish(true)
        Keys.onLeftPressed: overlay.step(-1, 0)
        Keys.onRightPressed: overlay.step(1, 0)
        Keys.onUpPressed: overlay.step(0, -1)
        Keys.onDownPressed: overlay.step(0, 1)

        Repeater {
            model: 25
            delegate: MouseArea {
                id: point
                required property int index
                readonly property real fx: index % 5 / 4
                readonly property real fy: Math.floor(index / 5) / 4
                width: Kirigami.Units.gridUnit * 3
                height: width
                x: overlay.globals.placed(fx, 0, overlay.area.width, sample.width) + (sample.width - width) / 2
                y: overlay.globals.placed(fy, 0, overlay.area.height, sample.height) + (sample.height - height) / 2
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button
                Accessible.name: i18nd(overlay.domain, "%1 % from the left, %2 % from the top", fx * 100, fy * 100)
                Accessible.onPressAction: { overlay.pick(fx, fy); overlay.moved = true }
                onClicked: { overlay.pick(fx, fy); overlay.moved = true }
                Rectangle {
                    anchors.centerIn: parent
                    width: Kirigami.Units.gridUnit * (point.containsMouse ? 3 : 1.6)
                    height: Kirigami.Units.gridUnit * (point.containsMouse ? 1.4 : 0.5)
                    radius: height / 2
                    color: point.containsMouse ? Kirigami.Theme.highlightColor : Qt.rgba(1, 1, 1, 0.45)
                    Behavior on width { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                    Behavior on height { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                }
            }
        }

        // where the next popups will go
        Repeater {
            model: 2
            delegate: Rectangle {
                required property int index
                readonly property real step: (index + 1) * (sample.height + Kirigami.Units.gridUnit)
                x: sample.x
                y: sample.y + (overlay.upwards ? -step : step)
                width: sample.width
                height: sample.height
                radius: Kirigami.Units.cornerRadius
                color: Qt.rgba(1, 1, 1, 0.12 - index * 0.05)
                border.color: Qt.rgba(1, 1, 1, 0.3 - index * 0.12)
            }
        }

        Sheet {
            id: sample
            width: Kirigami.Units.gridUnit * 18 + margins.left + margins.right
            height: note.implicitHeight + margins.top + margins.bottom
            transform: Translate { id: move }
            Behavior on x { enabled: !drag.drag.active && overlay.visible; NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: !drag.drag.active && overlay.visible; NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
            MouseArea {
                id: drag
                anchors.fill: parent
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: overlay.endPreview()
                drag { target: sample; threshold: 0; minimumX: 0; minimumY: 0
                    maximumX: overlay.area.width - sample.width; maximumY: overlay.area.height - sample.height }
                onPositionChanged: if (drag.active) { overlay.picked = null; overlay.moved = true }
            }
            Loader {
                id: note
                anchors { left: parent.left; right: parent.right; top: parent.top
                    leftMargin: sample.margins.left; rightMargin: sample.margins.right; topMargin: sample.margins.top }
                sourceComponent: noteContent
            }
        }

        // settings: in the half of the screen the sample is not in
        Sheet {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            // the upper edge stays where it is while the settings of an effect make the card higher or lower
            y: Math.max(0, Math.min(parent.height - height - Kirigami.Units.gridUnit, Math.round(parent.height * (overlay.upwards ? 0.12 : 0.45))))
            width: form.implicitWidth + margins.left + margins.right + Kirigami.Units.gridUnit * 2
            height: form.implicitHeight + margins.top + margins.bottom + Kirigami.Units.gridUnit * 2
            Behavior on y { enabled: overlay.visible; NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent }   // clicks do not reach the points behind the card
            ColumnLayout {
                id: form
                anchors.centerIn: parent
                spacing: Kirigami.Units.largeSpacing
                Kirigami.Heading { level: 2; Layout.alignment: Qt.AlignHCenter; text: i18nd(overlay.domain, "Notification popups") }
                PlasmaComponents.Label {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 24
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    opacity: 0.8
                    visible: overlay.globals.externalPopups
                    text: i18nd(overlay.domain, "The original notifications widget is set up and shows the popups; this setting has no effect.")
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    visible: overlay.screens.length > 1
                    Repeater {
                        model: overlay.screens
                        delegate: PlasmaComponents.Button {
                            required property var modelData
                            icon.name: "video-display"
                            text: modelData.name + "  (" + modelData.width + "×" + modelData.height + ")"
                            checked: overlay.screenName === modelData.name
                            onClicked: overlay.show_(modelData.name)
                        }
                    }
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    PlasmaComponents.Label { text: i18nd(overlay.domain, "Animation") }
                    PlasmaComponents.ComboBox {
                        implicitWidth: Kirigami.Units.gridUnit * 11
                        model: overlay.kinds.map(k => k[1])
                        currentIndex: overlay.kindIndex
                        // a new list puts the box back to its first entry
                        onModelChanged: currentIndex = Qt.binding(() => overlay.kindIndex)
                        onActivated: i => {
                            const kind = overlay.kinds[i]
                            if (i === overlay.kindIndex)
                                return overlay.preview()
                            overlay.slideTime = kind[2] || (overlay.usesEffect ? 300 : overlay.slideTime)
                            overlay.slide = kind[0]
                            overlay.preview()
                        }
                    }
                    PlasmaComponents.SpinBox {
                        // duration of the animation, counted in tenths of a second
                        enabled: overlay.usesEffect || overlay.moves
                        from: 1
                        to: 50
                        value: Math.round(overlay.slideTime / 100)
                        textFromValue: (value, locale) => i18nd(overlay.domain, "%1 s", Number(value / 10).toLocaleString(locale, "f", 1))
                        valueFromText: (text, locale) => Math.round(parseFloat(text.replace(",", ".")) * 10) || value
                        onValueModified: { overlay.slideTime = value * 100; overlay.preview() }
                    }
                    PlasmaComponents.Button { icon.name: "media-playback-start"; text: i18nd(overlay.domain, "Preview"); enabled: !overlay.loading; onClicked: overlay.preview() }
                    PlasmaComponents.Button {
                        id: more
                        visible: overlay.kind[3] === true
                        checkable: true
                        icon.name: checked ? "arrow-up" : "arrow-down"
                        text: overlay.moves ? i18nd(overlay.domain, "Direction and speed") : i18nd(overlay.domain, "Effect settings")
                    }
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    visible: more.checked && overlay.moves
                    PlasmaComponents.Label { text: i18nd(overlay.domain, "Direction") }
                    PlasmaComponents.ComboBox {
                        implicitWidth: Kirigami.Units.gridUnit * 10
                        model: overlay.directions.map(d => d[1])
                        currentIndex: overlay.directions.findIndex(d => d[0] === overlay.slide)
                        onActivated: i => { overlay.slide = overlay.directions[i][0]; overlay.preview() }
                    }
                    Item { implicitWidth: Kirigami.Units.largeSpacing }
                    PlasmaComponents.Label { text: i18nd(overlay.domain, "Speed") }
                    PlasmaComponents.ComboBox {
                        implicitWidth: Kirigami.Units.gridUnit * 14
                        model: overlay.motions
                        currentIndex: overlay.curve
                        onActivated: i => { overlay.curve = i; overlay.preview() }
                    }
                }
                Flickable {
                    id: scroll
                    readonly property bool tooHigh: contentHeight > height + 1
                    Layout.fillWidth: true
                    Layout.preferredWidth: options.implicitWidth
                    // as high as the effect needs, but the buttons below stay on the screen
                    Layout.preferredHeight: Math.min(options.implicitHeight, Math.max(Kirigami.Units.gridUnit * 6, overlay.area.height - Kirigami.Units.gridUnit * 18))
                    visible: more.visible && more.checked && options.rows.length > 0
                    contentWidth: width
                    contentHeight: options.implicitHeight
                    clip: tooHigh
                    boundsBehavior: Flickable.StopAtBounds
                    PlasmaComponents.ScrollBar.vertical: PlasmaComponents.ScrollBar { policy: scroll.tooHigh ? PlasmaComponents.ScrollBar.AlwaysOn : PlasmaComponents.ScrollBar.AlwaysOff }
                    EffectOptions {
                        id: options
                        width: scroll.width - (scroll.tooHigh ? Kirigami.Units.gridUnit : 0)
                        globals: overlay.globals
                        domain: overlay.domain
                        effect: overlay.usesEffect && overlay.kind[3] === true ? overlay.slide : ""
                        onEdited: tryOut.restart()
                    }
                }
                Timer { id: tryOut; interval: 400; onTriggered: if (overlay.usesEffect) overlay.preview() }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    PlasmaComponents.Label { text: i18nd(overlay.domain, "Display time") }
                    PlasmaComponents.SpinBox {
                        from: 1
                        to: 120
                        value: Math.round(overlay.stays / 1000)
                        textFromValue: (value, locale) => i18nd(overlay.domain, "%1 s", value)
                        valueFromText: (text, locale) => parseInt(text) || value
                        onValueModified: { overlay.endPreview(); overlay.stays = value * 1000 }
                    }
                    PlasmaComponents.Label { opacity: 0.7; text: i18nd(overlay.domain, "KDE's setting, for all monitors") }
                }
                Kirigami.Separator { Layout.fillWidth: true }
                RowLayout {
                    PlasmaComponents.Button {
                        enabled: overlay.globals.placeFor(overlay.screenName) !== ""
                        icon.name: "edit-undo"
                        text: i18nd(overlay.domain, "Position as set in KDE")
                        onClicked: { overlay.chosen[overlay.screenName] = ""; overlay.moved = false; overlay.finish(true) }
                    }
                    Item { Layout.fillWidth: true; implicitWidth: Kirigami.Units.gridUnit }
                    PlasmaComponents.Button { icon.name: "dialog-cancel"; text: i18nd(overlay.domain, "Cancel"); onClicked: overlay.finish(false) }
                    PlasmaComponents.Button { icon.name: "dialog-ok-apply"; text: i18nd(overlay.domain, "Apply"); onClicked: overlay.finish(true) }
                }
            }
        }
    }
}
