// SPDX-License-Identifier: GPL-3.0-or-later
// Width and color of the panel outline: theme colors and a few fixed ones as dots; an own color with
// sliders, as #rrggbb / #aarrggbb or picked from the screen. Also used by the Clear Panel widget.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5Support

ColumnLayout {
    id: settings
    property string value: ""      // see OutlineColors.qml
    property int lineWidth: 1
    property bool strong: false    // see OutlineColors.qml
    property bool picking: false   // the screen color picker is open
    signal chosen(string value)
    signal widthChosen(int width)

    readonly property color shown: colors.color(value, Kirigami.Theme)
    readonly property var fixed: ["#ffffff", "#9e9e9e", "#000000", "#e53935", "#fb8c00", "#fdd835",
        "#43a047", "#00acc1", "#1e88e5", "#8e24aa", "#d81b60"]
    property bool custom: false
    readonly property bool own: value.startsWith("#")   // not a color of the theme
    property real hue: 0
    property real saturation: 0
    property real brightness: 1
    property real strength: 1     // opacity
    spacing: Kirigami.Units.smallSpacing

    OutlineColors { id: colors; strong: settings.strong }

    // sliders follow the color set, except for what a grey or black color cannot tell
    function load() {
        const c = Qt.color(String(shown))
        if (Qt.colorEqual(c, Qt.hsva(hue, saturation, brightness, strength))) return
        if (c.hsvHue >= 0) hue = c.hsvHue
        if (c.hsvValue > 0) saturation = c.hsvSaturation
        brightness = c.hsvValue
        strength = c.a
    }
    onShownChanged: load()
    Component.onCompleted: load()
    function apply() { chosen(String(Qt.hsva(hue, saturation, brightness, strength))) }

    // KWin's own picker: click anywhere on the screen
    P5Support.DataSource {
        id: picker
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            settings.picking = false
            const m = String(data.stdout || "").match(/\(u\) (\d+)/)
            if (m) settings.chosen("#" + (Number(m[1]) % 0x1000000).toString(16).padStart(6, "0"))
        }
    }

    component Dot: Rectangle {
        id: dot
        property color fill: "transparent"
        property bool current: false
        property string name
        property alias icon: glyph.source
        signal clicked()
        implicitWidth: Kirigami.Units.gridUnit * 1.4
        implicitHeight: implicitWidth
        radius: width / 2
        color: "transparent"
        border.width: current ? 2 : 0
        border.color: Kirigami.Theme.textColor
        Accessible.role: Accessible.Button
        Accessible.name: name
        Accessible.onPressAction: clicked()
        Rectangle {
            anchors.fill: parent; anchors.margins: 3
            radius: width / 2
            color: dot.fill
            border.width: 1; border.color: Qt.alpha(Kirigami.Theme.textColor, 0.35)
        }
        Kirigami.Icon { id: glyph; anchors.fill: parent; anchors.margins: 5; visible: !!source }
        HoverHandler { id: hover }
        TapHandler { onTapped: dot.clicked() }
        PlasmaComponents.ToolTip { text: dot.name; visible: hover.hovered && dot.name !== "" }
    }

    component Slide: Item {
        id: slide
        property real value
        property var stops: []
        property string name
        signal moved(real value)
        Layout.fillWidth: true
        implicitHeight: Kirigami.Units.gridUnit
        Accessible.role: Accessible.Slider
        Accessible.name: name
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: Kirigami.Units.smallSpacing * 2
            radius: height / 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                stops: slide.stops.map((c, i) => stop.createObject(slide, { position: i / (slide.stops.length - 1), color: c }))
            }
        }
        Component { id: stop; GradientStop {} }
        Rectangle {
            x: slide.value * (slide.width - width)
            anchors.verticalCenter: parent.verticalCenter
            width: Kirigami.Units.gridUnit * 0.9; height: width; radius: width / 2
            color: "white"
            border.width: 1; border.color: "#60000000"
        }
        MouseArea {
            anchors.fill: parent
            preventStealing: true
            function set(x) { slide.moved(Math.max(0, Math.min(1, x / width))) }
            onPressed: mouse => set(mouse.x)
            onPositionChanged: mouse => set(mouse.x)
        }
    }

    RowLayout {
        PlasmaComponents.Label { text: i18n("Thickness") }
        PlasmaComponents.Slider {
            Layout.fillWidth: true
            from: 1; to: 8; stepSize: 1; snapMode: PlasmaComponents.Slider.SnapAlways
            value: settings.lineWidth
            Accessible.name: i18n("Thickness")
            onMoved: settings.widthChosen(Math.round(value))
        }
        PlasmaComponents.Label { text: i18n("%1 px", settings.lineWidth) }
    }

    // colors of the KDE theme: a menu with a dot in front of every name
    RowLayout {
        spacing: Kirigami.Units.smallSpacing
        id: themeRow
        // the last entry is the own color
        readonly property var names: colors.names.concat(i18n("Own color"))
        readonly property int index: settings.own ? colors.keys.length : colors.keys.indexOf(settings.value)
        Dot { fill: settings.shown; onClicked: menu.popup.open() }
        PlasmaComponents.ComboBox {
            id: menu
            Layout.fillWidth: true
            Accessible.name: i18n("Outline color")
            model: themeRow.names
            currentIndex: themeRow.index
            onActivated: index => {
                settings.custom = false
                // own color: starts with the one shown just now
                if (index < colors.keys.length) settings.chosen(colors.keys[index])
                else if (!settings.own) settings.chosen(String(settings.shown))
                currentIndex = Qt.binding(() => themeRow.index)
            }
            delegate: PlasmaComponents.ItemDelegate {
                id: entry
                required property string modelData
                required property int index
                width: ListView.view ? ListView.view.width : implicitWidth
                highlighted: menu.highlightedIndex === index
                Accessible.name: modelData
                contentItem: RowLayout {
                    Dot {
                        fill: entry.index < colors.keys.length ? colors.color(colors.keys[entry.index], Kirigami.Theme) : "transparent"
                        icon: entry.index < colors.keys.length ? "" : "list-add"
                        enabled: false
                    }
                    PlasmaComponents.Label { Layout.fillWidth: true; text: entry.modelData }
                }
            }
        }
    }

    Flow {
        visible: settings.own
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing
        Repeater {
            model: settings.fixed
            Dot {
                required property string modelData
                fill: modelData
                current: settings.value === modelData
                onClicked: settings.chosen(modelData)
            }
        }
        Dot {
            name: i18n("Own color…")
            icon: "list-add"
            current: settings.custom || settings.fixed.indexOf(settings.value) < 0
            onClicked: settings.custom = !settings.custom
        }
    }

    GridLayout {
        visible: settings.own && settings.custom
        columns: 2
        columnSpacing: Kirigami.Units.largeSpacing
        rowSpacing: Kirigami.Units.smallSpacing
        PlasmaComponents.Label { text: i18n("Hue") }
        Slide {
            name: i18n("Hue")
            value: settings.hue
            stops: ["#ff0000", "#ffff00", "#00ff00", "#00ffff", "#0000ff", "#ff00ff", "#ff0000"]
            onMoved: v => { settings.hue = Math.min(v, 0.999); if (settings.saturation === 0) settings.saturation = 1
                if (settings.brightness === 0) settings.brightness = 1; settings.apply() }
        }
        PlasmaComponents.Label { text: i18n("Saturation") }
        Slide {
            name: i18n("Saturation")
            value: settings.saturation
            stops: [Qt.hsva(settings.hue, 0, settings.brightness, 1), Qt.hsva(settings.hue, 1, settings.brightness, 1)]
            onMoved: v => { settings.saturation = v; settings.apply() }
        }
        PlasmaComponents.Label { text: i18n("Brightness") }
        Slide {
            name: i18n("Brightness")
            value: settings.brightness
            stops: ["#000000", Qt.hsva(settings.hue, settings.saturation, 1, 1)]
            onMoved: v => { settings.brightness = v; settings.apply() }
        }
        PlasmaComponents.Label { text: i18n("Opacity") }
        Slide {
            name: i18n("Opacity")
            value: settings.strength
            stops: [Qt.hsva(settings.hue, settings.saturation, settings.brightness, 0), Qt.hsva(settings.hue, settings.saturation, settings.brightness, 1)]
            onMoved: v => { settings.strength = v; settings.apply() }
        }
        RowLayout {
            Layout.columnSpan: 2
            PlasmaComponents.TextField {
                Layout.fillWidth: true
                text: String(settings.shown)
                Accessible.name: i18n("Color code")
                onEditingFinished: if (/^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(text)) settings.chosen(text.toLowerCase())
            }
            PlasmaComponents.Button {
                icon.name: "color-picker"
                text: i18n("Pick from screen")
                onClicked: {
                    settings.picking = true
                    picker.connectSource("busctl --user --timeout=60 call org.kde.KWin /ColorPicker org.kde.kwin.ColorPicker pick")
                }
            }
        }
    }
}
