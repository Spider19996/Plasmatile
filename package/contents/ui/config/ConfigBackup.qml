// SPDX-License-Identifier: GPL-3.0-or-later
// Settings page: writes all settings into a file and reads them back
import QtQuick
import QtCore
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as QtDialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

KCM.SimpleKCM {
    id: page
    readonly property string format: "plasmatile-backup"
    // not part of a backup: the running timer, and whether this panel shares its settings (that stays as it is)
    readonly property var skipped: ["timerEnd", "shareSettings"]
    property var pending: null    // backup that was read and waits for the confirmation
    property var previous: null   // state before the last restore
    property bool busy: false

    function quote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    function path(url) { return decodeURIComponent(url.toString().replace(/^file:\/\//, "")) }
    readonly property string effectTool: "sh " + quote(path(Qt.resolvedUrl("../../tools/notification-effect.sh"))) + " "

    property int runs: 0
    property var waiting: ({})
    function run(command, done) {
        const src = command + " # " + (++runs)   // the number makes every call a new source
        waiting[src] = done
        source.connectSource(src)
    }
    P5Support.DataSource {
        id: source
        engine: "executable"
        onNewData: (src, data) => {
            const done = page.waiting[src]
            delete page.waiting[src]
            disconnectSource(src)
            if (done) done(data["exit code"] === 0, data.stdout || "", (data.stderr || "").trim())
        }
    }

    function say(type, text) { message.type = type; message.text = text; message.visible = true }
    function fail(text) { busy = false; say(Kirigami.MessageType.Error, text) }

    // ---- Settings <-> object
    readonly property var keys: Plasmoid.configuration.keys().filter(k => !k.endsWith("Default") && (k + "Default") in Plasmoid.configuration && skipped.indexOf(k) < 0)
    function plain(v) { return v !== null && typeof v === "object" ? Array.from(v, String) : v }
    function collect(done) {
        run(effectTool + "save", (ok, out) => {
            if (!ok) return fail(i18n("The settings of the notification animations could not be read."))
            const settings = {}
            for (const k of keys) settings[k] = plain(Plasmoid.configuration[k])
            done({ format: format, formatVersion: 1, plasmatile: Plasmoid.metaData.version, date: new Date().toISOString(),
                   settings: settings, effects: out.split("\n").filter(l => l) })
        })
    }
    // null if the text is not a usable backup
    function parse(text) {
        let b
        try { b = JSON.parse(text) } catch (e) { return null }
        if (!b || b.format !== format || !b.settings || typeof b.settings !== "object" || Array.isArray(b.settings)) return null
        for (const k of keys) {
            if (!(k in b.settings)) continue
            const v = b.settings[k], d = plain(Plasmoid.configuration[k + "Default"])
            if (Array.isArray(d) ? !Array.isArray(v) || !v.every(x => typeof x === "string") : typeof v !== typeof d) return null
        }
        b.effects = Array.isArray(b.effects) ? b.effects.filter(e => typeof e === "string" && /^[A-Za-z0-9_.-]+\|[A-Za-z0-9_]+=/.test(e)) : []
        return b
    }
    function apply(b, done) {
        // the animations first: choosing one makes KWin read its settings
        run(effectTool + "restore " + b.effects.map(quote).join(" "), ok => {
            // settings the backup does not know yet go back to their default
            for (const k of keys) {
                const v = k in b.settings ? b.settings[k] : plain(Plasmoid.configuration[k + "Default"])
                if (JSON.stringify(plain(Plasmoid.configuration[k])) !== JSON.stringify(v)) Plasmoid.configuration[k] = v
            }
            Plasmoid.configuration.writeConfig()
            busy = false
            if (ok) done()
            else fail(i18n("The settings were restored, but not those of the notification animations."))
        })
    }

    // ---- Buttons
    function save(url) {
        busy = true
        collect(b => run("printf '%s\\n' " + quote(JSON.stringify(b, null, 2)) + " > " + quote(path(url)), (ok, out, err) => {
            if (!ok) return fail(i18n("The backup could not be saved: %1", err))
            busy = false
            say(Kirigami.MessageType.Positive, i18n("Backup saved: %1", path(url)))
        }))
    }
    function load(url) {
        busy = true
        pending = null
        run("head -c 2000000 -- " + quote(path(url)), (ok, out, err) => {
            if (!ok) return fail(i18n("The file could not be read: %1", err))
            const b = parse(out)
            if (!b) return fail(i18n("This file is not a Plasmatile backup or it is damaged. Nothing was changed."))
            busy = false
            message.visible = false
            pending = b
        })
    }
    function restore() {
        const b = pending
        busy = true
        pending = null
        collect(before => apply(b, () => {
            previous = before
            say(Kirigami.MessageType.Positive, i18n("Backup restored."))
        }))
    }
    function undo() {
        const b = previous
        busy = true
        previous = null
        apply(b, () => say(Kirigami.MessageType.Positive, i18n("The previous settings are back.")))
    }
    // commands of the own tiles in a backup
    function commands(b) {
        return (b.settings.customTiles || []).map(t => { try { return JSON.parse(t).command || "" } catch (e) { return "" } }).filter(c => c)
    }

    readonly property url folder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
    QtDialogs.FileDialog {
        id: saveDialog
        fileMode: QtDialogs.FileDialog.SaveFile
        currentFolder: page.folder
        defaultSuffix: "json"
        nameFilters: [i18n("Plasmatile backup (%1)", "*.json")]
        onAccepted: page.save(selectedFile)
    }
    QtDialogs.FileDialog {
        id: openDialog
        currentFolder: page.folder
        nameFilters: [i18n("Plasmatile backup (%1)", "*.json")]
        onAccepted: page.load(selectedFile)
    }

    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing
        Kirigami.InlineMessage {
            id: message
            Layout.fillWidth: true
            showCloseButton: true
            actions: Kirigami.Action {
                visible: page.previous !== null
                enabled: !page.busy
                icon.name: "edit-undo"
                text: i18n("Undo")
                onTriggered: page.undo()
            }
        }
        QQC2.Label {
            Layout.fillWidth: true; wrapMode: Text.Wrap
            text: i18n("A backup contains all settings of Plasmatile: arrangement, icons, own tiles with their commands, clock, and the position and animation of the notifications.")
        }
        RowLayout {
            Layout.topMargin: Kirigami.Units.largeSpacing
            enabled: !page.busy
            QQC2.Button {
                icon.name: "document-save"
                text: i18n("Save backup…")
                onClicked: {
                    saveDialog.selectedFile = page.folder + "/plasmatile-" + Qt.formatDate(new Date(), "yyyy-MM-dd") + ".json"
                    saveDialog.open()
                }
            }
            QQC2.Button {
                icon.name: "document-open"
                text: i18n("Restore backup…")
                onClicked: openDialog.open()
            }
        }
        QQC2.Label {
            Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.7
            text: i18n("Restoring also changes the other Plasmatile panels if they share their settings. Pictures chosen as icons are not in the backup, only where they are.")
        }

        ColumnLayout {
            visible: page.pending !== null
            Layout.topMargin: Kirigami.Units.largeSpacing
            readonly property var own: page.pending ? page.commands(page.pending) : []
            id: question
            Kirigami.Heading { level: 4; text: i18n("Restore this backup?") }
            QQC2.Label {
                Layout.fillWidth: true; wrapMode: Text.Wrap; textFormat: Text.PlainText
                text: page.pending ? i18n("From %1, Plasmatile %2. The current settings are replaced.",
                    new Date(page.pending.date).toLocaleString(Qt.locale(), Locale.ShortFormat), String(page.pending.plasmatile)) : ""
            }
            QQC2.Label {
                visible: question.own.length > 0
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: i18n("Its own tiles run these commands. Only restore them if you trust the file:")
            }
            QQC2.TextArea {
                visible: question.own.length > 0
                Layout.fillWidth: true; readOnly: true; wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText
                text: question.own.join("\n")
            }
            RowLayout {
                QQC2.Button { icon.name: "edit-undo"; text: i18n("Restore"); onClicked: page.restore() }
                QQC2.Button { icon.name: "dialog-cancel"; text: i18n("Cancel"); onClicked: page.pending = null }
            }
        }
    }
}
