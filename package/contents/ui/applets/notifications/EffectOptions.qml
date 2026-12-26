// SPDX-License-Identifier: GPL-3.0-or-later
// The settings a KWin effect brings, built from its own form (tools/notification-effect.sh options), so that every effect
// shows what it has. Changes are written for the preview at once; "finish(false)" puts the old values back.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: options
    required property var globals
    required property string domain
    property string effect   // "" = none
    property string shown      // the effect the fields belong to
    enabled: shown === effect
    signal edited()

    property var rows: []       // [{ label, fields: [{ key, kind, text (QComboBox: its choices), from, to, step, decimals, alpha, usual }] }]
    property var values: ({})   // of the effect shown
    property var changed: ({})  // effect → key → value
    property var before: ({})
    // texts of Plasmatile's own effects and of KWin's "Scale"; all others come translated
    readonly property var known: ({ "Direction": i18nd(domain, "Direction"), "Edge when appearing": i18nd(domain, "Edge when appearing"), "Edge when disappearing": i18nd(domain, "Edge when disappearing"), "Distance": i18nd(domain, "Distance"), "Angle": i18nd(domain, "Angle"), "Block size": i18nd(domain, "Block size"),
        "Nearest edge": i18nd(domain, "Nearest edge"), "Up": i18nd(domain, "Up"), "Down": i18nd(domain, "Down"), "Top": i18nd(domain, "Top"), "Bottom": i18nd(domain, "Bottom"),
        "Left": i18nd(domain, "Left"), "Right": i18nd(domain, "Right"),
        "Window open scale:": i18nd(domain, "Size when appearing"), "Window close scale:": i18nd(domain, "Size when disappearing") })
    function translated(text) { return known[text] || text }
    property string colorKey    // colour being edited

    onEffectChanged: {
        colorKey = ""
        const id = effect
        if (id === "")
            rows = []
        else   // until then the old fields stay, locked, so that the card does not collapse for a moment
            globals.runEffect("options " + id, out => { if (id === effect) read(out) })
    }
    function read(out) {
        const found = [], now = {}
        let row = null, last = ""
        for (const line of out.split("\n")) {
            const f = line.split("|")
            if (f.length !== 12)
                continue
            if (!row || last !== f[2])
                found.push(row = { label: translated(f[1]), fields: [] })
            last = f[2]
            // what Qt Designer leaves out are the defaults of the field
            const decimals = f[4] === "QDoubleSpinBox" ? (f[8] === "" ? 2 : Number(f[8])) : 0
            row.fields.push({ key: f[3], kind: f[4], text: f[0], from: Number(f[5]) || 0, to: f[6] === "" ? 99 : Number(f[6]),
                step: Number(f[7]) || (decimals > 0 ? 0.1 : 1), decimals: decimals, alpha: f[9] === "true", usual: f[10] })
            now[f[3]] = f[11]
        }
        before[effect] = Object.assign({}, now, before[effect])
        values = Object.assign(now, changed[effect])
        rows = found
        shown = effect
    }
    function change(news) {
        changed[effect] = Object.assign({}, changed[effect], news)
        values = Object.assign({}, values, news)
        edited()
    }
    function reset() {
        const usual = {}
        rows.forEach(r => r.fields.forEach(f => usual[f.key] = f.usual))
        colorKey = ""
        change(usual)
    }
    // for the command line
    function pairs(id, all) {
        return Object.keys(changed[id] || {}).map(k => ` '${k}=${String(all[id][k]).replace(/'/g, "")}'`).join("")
    }
    function finish(apply) {
        for (const id in changed)
            globals.runEffect("set " + id + pairs(id, apply ? changed : before))
    }
    // KDE writes colours as r,g,b[,a]; the defaults of the effects are #rrggbb or #aarrggbb
    function toColor(text) {
        const p = String(text).split(",").map(Number)
        return p.length >= 3 ? Qt.rgba(p[0] / 255, p[1] / 255, p[2] / 255, p.length > 3 ? p[3] / 255 : 1) : Qt.color(text || "white")
    }
    function fromColor(c) {
        const p = [c.r, c.g, c.b].concat(c.a < 1 ? [c.a] : [])
        return p.map(v => Math.round(v * 255)).join(",")
    }

    spacing: Kirigami.Units.largeSpacing

    GridLayout {
        Layout.fillWidth: true
        columns: options.rows.length > 1 ? 2 : 1
        uniformCellWidths: true
        columnSpacing: Kirigami.Units.gridUnit
        Repeater {
            model: options.rows
            delegate: RowLayout {
                id: line
                required property var modelData
                Layout.fillWidth: options.rows.length > 1
                Layout.alignment: Qt.AlignHCenter
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    visible: text !== ""
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    text: line.modelData.label
                }
                Repeater {
                    model: line.modelData.fields
                    delegate: Loader {
                        id: field
                        required property var modelData
                        readonly property string value: options.values[modelData.key] ?? ""
                        Layout.preferredWidth: modelData.kind === "KColorButton" ? Kirigami.Units.gridUnit * (line.modelData.fields.length > 1 ? 1.4 : 3)
                            : modelData.kind === "QCheckBox" ? -1 : Kirigami.Units.gridUnit * (modelData.kind === "QComboBox" ? 9 : 6)
                        Layout.fillWidth: modelData.kind === "QCheckBox"
                        sourceComponent: modelData.kind === "KColorButton" ? swatch : modelData.kind === "QCheckBox" ? tick : modelData.kind === "QComboBox" ? choice : number
                        Component {
                            id: number
                            PlasmaComponents.SpinBox {
                                readonly property real unit: Math.pow(10, field.modelData.decimals)
                                from: Math.round(field.modelData.from * unit)
                                to: Math.round(field.modelData.to * unit)
                                stepSize: Math.max(1, Math.round(field.modelData.step * unit))
                                value: Math.round(Number(field.value) * unit)
                                textFromValue: (value, locale) => Number(value / unit).toLocaleString(locale, "f", field.modelData.decimals)
                                valueFromText: (text, locale) => { const v = parseFloat(text.replace(",", ".")); return isNaN(v) ? value : Math.round(v * unit) }
                                onValueModified: options.change({ [field.modelData.key]: String(value / unit) })
                                Accessible.name: line.modelData.label
                            }
                        }
                        Component {
                            id: choice
                            PlasmaComponents.ComboBox {
                                model: field.modelData.text.split(";").map(options.translated)
                                currentIndex: Number(field.value)
                                onActivated: i => options.change({ [field.modelData.key]: String(i) })
                                Accessible.name: line.modelData.label
                            }
                        }
                        Component {
                            id: tick
                            PlasmaComponents.CheckBox {
                                text: field.modelData.text || line.modelData.label
                                checked: field.value === "true"
                                onToggled: options.change({ [field.modelData.key]: String(checked) })
                            }
                        }
                        Component {
                            id: swatch
                            T.AbstractButton {
                                id: button
                                implicitHeight: Kirigami.Units.gridUnit * 1.4
                                checked: options.colorKey === field.modelData.key
                                Accessible.name: line.modelData.label
                                onClicked: {
                                    options.colorKey = checked ? "" : field.modelData.key
                                    if (options.colorKey !== "")
                                        editor.load(field.value, field.modelData.alpha)
                                }
                                background: Rectangle {
                                    radius: Kirigami.Units.cornerRadius
                                    color: options.toColor(field.value)
                                    border.width: button.checked || button.hovered || button.visualFocus ? 2 : 1
                                    border.color: border.width > 1 ? Kirigami.Theme.highlightColor : Kirigami.ColorUtils.linearInterpolation(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor, 0.4)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // the colour is chosen in place: a dialog would lie behind the screen for the popups
    component Band: T.Slider {
        id: band
        property alias colors: strip.gradient
        Layout.fillWidth: true
        implicitHeight: Kirigami.Units.gridUnit
        background: Rectangle {
            id: strip
            anchors { fill: parent; topMargin: Math.round(parent.height / 4); bottomMargin: anchors.topMargin }
            radius: height / 2
        }
        handle: Rectangle {
            x: band.visualPosition * (band.width - width)
            width: band.height
            height: width
            radius: width / 2
            color: "white"
            border.width: band.pressed || band.visualFocus ? 3 : 1
            border.color: border.width > 1 ? Kirigami.Theme.highlightColor : "gray"
        }
    }
    GridLayout {
        id: editor
        visible: options.colorKey !== ""
        columns: 2
        property bool alpha: false
        function load(text, alpha) {
            const c = options.toColor(text)
            hue.value = Math.max(0, c.hsvHue)   // -1 for grey
            saturation.value = c.hsvSaturation
            brightness.value = c.hsvValue
            opacity_.value = alpha ? c.a : 1
            editor.alpha = alpha
        }
        readonly property color result: Qt.hsva(hue.value, saturation.value, brightness.value, opacity_.value)
        function use() { options.change({ [options.colorKey]: options.fromColor(result) }) }

        PlasmaComponents.Label { text: i18nd(options.domain, "Hue"); Layout.alignment: Qt.AlignRight }
        Band {
            id: hue
            onMoved: editor.use()
            Accessible.name: i18nd(options.domain, "Hue")
            colors: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#ff0000" }
                GradientStop { position: 1 / 6; color: "#ffff00" }
                GradientStop { position: 2 / 6; color: "#00ff00" }
                GradientStop { position: 3 / 6; color: "#00ffff" }
                GradientStop { position: 4 / 6; color: "#0000ff" }
                GradientStop { position: 5 / 6; color: "#ff00ff" }
                GradientStop { position: 1; color: "#ff0000" }
            }
        }
        PlasmaComponents.Label { text: i18nd(options.domain, "Saturation"); Layout.alignment: Qt.AlignRight }
        Band {
            id: saturation
            onMoved: editor.use()
            Accessible.name: i18nd(options.domain, "Saturation")
            colors: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.hsva(0, 0, brightness.value, 1) }
                GradientStop { position: 1; color: Qt.hsva(hue.value, 1, brightness.value, 1) }
            }
        }
        PlasmaComponents.Label { text: i18nd(options.domain, "Brightness"); Layout.alignment: Qt.AlignRight }
        Band {
            id: brightness
            onMoved: editor.use()
            Accessible.name: i18nd(options.domain, "Brightness")
            colors: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "black" }
                GradientStop { position: 1; color: Qt.hsva(hue.value, saturation.value, 1, 1) }
            }
        }
        PlasmaComponents.Label { visible: editor.alpha; text: i18nd(options.domain, "Opacity"); Layout.alignment: Qt.AlignRight }
        Band {
            id: opacity_
            visible: editor.alpha
            onMoved: editor.use()
            Accessible.name: i18nd(options.domain, "Opacity")
            colors: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha(editor.result, 0) }
                GradientStop { position: 1; color: Qt.alpha(editor.result, 1) }
            }
        }
    }

    PlasmaComponents.ToolButton {
        Layout.alignment: Qt.AlignRight
        icon.name: "edit-undo"
        text: i18nd(options.domain, "Default values")
        onClicked: options.reset()
    }
}
