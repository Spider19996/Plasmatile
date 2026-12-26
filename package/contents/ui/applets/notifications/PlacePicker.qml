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
    readonly property var globals: NotifGlobals.Globals
    // the monitor being set up; places chosen on the others are kept until "Apply"
    readonly property var screens: Array.from(Qt.application.screens)
    property string screenName: globals.screenName(globals.targetScreen)
    readonly property var screen_: screens.find(s => s.name === screenName) || screens[0]
    readonly property rect area: globals.areaOf(Qt.rect(screen_.virtualX, screen_.virtualY, screen_.width, screen_.height))
    property var chosen: ({})
    property bool moved: false   // the sample was moved on this monitor
    readonly property string domain: "plasma_applet_io.github.spider.plasmatile"   // loaded by a singleton: no translations of the widget by default
    property int slide: 0       // of the monitor being set up
    property int slideTime: 300
    property var chosenSlide: ({})
    property var chosenTime: ({})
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
    }
    function keep() {
        chosenSlide[screenName] = slide
        chosenTime[screenName] = slideTime
        if (moved)
            chosen[screenName] = picked ? picked.x + "," + picked.y : globals.fractionOf(sample.x, 0, area.width, sample.width) + ","
                + globals.fractionOf(sample.y, 0, area.height, sample.height)
    }
    function show_(name) {
        keep()
        screenName = name
        load()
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
        const from = globals.slideFrom(slide, sample.x + sample.width / 2, Qt.rect(0, 0, area.width, area.height))
        away = from
        move.x = from.x
        move.y = from.y
        sample.opacity = 0
        remaining = 1
        show.restart()
    }
    // the preview runs like a real popup: comes in, stays for the time set in KDE, fades out
    readonly property int stays: globals.notificationSettings.popupTimeout
    property real remaining: 1
    property point away
    function endPreview() {
        show.stop()
        move.x = 0
        move.y = 0
        sample.opacity = 1
        remaining = 1
    }
    function finish(apply) {
        if (apply) {
            keep()
            globals.setPlaces(chosen)
            globals.setSlides(chosenSlide, chosenTime)
        }
        globals.placing = false
    }
    x: area.x
    y: area.y
    width: area.width
    height: area.height
    visible: false
    Component.onCompleted: {
        load()
        visible = true
        requestActivate()
    }

    SequentialAnimation {
        id: show
        ParallelAnimation {
            NumberAnimation { target: move; properties: "x,y"; to: 0; duration: overlay.slideTime; easing.type: Easing.OutCubic }
            NumberAnimation { target: sample; property: "opacity"; from: 0; to: 1; duration: 150 }
        }
        NumberAnimation { target: overlay; property: "remaining"; from: 1; to: 0; duration: overlay.stays }
        // out the way it came
        ParallelAnimation {
            NumberAnimation { target: move; property: "x"; to: overlay.away.x; duration: overlay.slide > 0 && overlay.slide < 4 ? overlay.slideTime : 0; easing.type: Easing.InCubic }
            NumberAnimation { target: move; property: "y"; to: overlay.away.y; duration: overlay.slide > 0 && overlay.slide < 4 ? overlay.slideTime : 0; easing.type: Easing.InCubic }
        }
        NumberAnimation { target: sample; property: "opacity"; to: 0; duration: 600 }
        PauseAnimation { duration: 500 }
        ScriptAction { script: { move.x = 0; move.y = 0; sample.opacity = 1; overlay.remaining = 1 } }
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
            ColumnLayout {
                id: note
                anchors { left: parent.left; right: parent.right; top: parent.top
                    leftMargin: sample.margins.left; rightMargin: sample.margins.right; topMargin: sample.margins.top }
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
                        PlasmaComponents.Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: i18nd(overlay.domain, "This is what your notifications will look like.") }
                    }
                    Kirigami.Icon { source: "preferences-desktop-notification"; implicitWidth: Kirigami.Units.iconSizes.large; implicitHeight: implicitWidth }
                }
            }
        }

        // settings: in the half of the screen the sample is not in
        Sheet {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * (overlay.upwards ? 0.3 : 0.62) - height / 2)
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
                    text: overlay.globals.externalPopups
                        ? i18nd(overlay.domain, "The original notifications widget is set up and shows the popups; this setting has no effect.")
                        : i18nd(overlay.domain, "Drag me anywhere or click a point")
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
                        model: [i18nd(overlay.domain, "As set in KDE"), i18nd(overlay.domain, "Slide from the side"),
                                i18nd(overlay.domain, "Slide from above"), i18nd(overlay.domain, "Slide from below"),
                                i18nd(overlay.domain, "Fade only")]
                        currentIndex: overlay.slide
                        onActivated: i => { overlay.slide = i; overlay.preview() }
                    }
                    PlasmaComponents.SpinBox {
                        // duration of the sliding, counted in tenths of a second
                        enabled: overlay.slide > 0 && overlay.slide < 4
                        from: 1
                        to: 50
                        value: Math.round(overlay.slideTime / 100)
                        textFromValue: (value, locale) => i18nd(overlay.domain, "%1 s", Number(value / 10).toLocaleString(locale, "f", 1))
                        valueFromText: (text, locale) => Math.round(parseFloat(text.replace(",", ".")) * 10) || value
                        onValueModified: { overlay.slideTime = value * 100; overlay.preview() }
                    }
                    PlasmaComponents.Button { icon.name: "media-playback-start"; text: i18nd(overlay.domain, "Preview"); onClicked: overlay.preview() }
                }
                PlasmaComponents.Label {
                    Layout.alignment: Qt.AlignHCenter
                    opacity: 0.7
                    text: i18nd(overlay.domain, "Then stays for %1 s (as set in KDE)",
                                Number(overlay.stays / 1000).toLocaleString(Qt.locale(), "f", overlay.stays % 1000 ? 1 : 0))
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
