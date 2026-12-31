// SPDX-License-Identifier: GPL-3.0-or-later
// Colors of the panel outline. The setting holds "" (accent color), the key of another color of
// the KDE theme ("inactive": the line of the task manager at programs without focus), or an own color as #rrggbb / #aarrggbb.
import QtQml

QtObject {
    // strong: the task manager keeps only its lines and draws them stronger (TaskStrips.qml)
    property bool strong: false
    readonly property var keys: ["", "inactive", "text", "link", "positive", "neutral", "negative"]
    readonly property var names: [i18n("Accent color"), i18n("Inactive programs"), i18n("Text color"), i18n("Link color"),
        i18n("Green"), i18n("Orange"), i18n("Red")]

    function color(value, theme) {
        if (value.startsWith("#")) return value
        const text = theme.textColor
        // the theme draws that line in the text color at a third of its opacity
        return [theme.highlightColor, Qt.rgba(text.r, text.g, text.b, strong ? 0.8 : 0.33), text, theme.linkColor,
            theme.positiveTextColor, theme.neutralTextColor, theme.negativeTextColor][Math.max(0, keys.indexOf(value))]
    }
}
