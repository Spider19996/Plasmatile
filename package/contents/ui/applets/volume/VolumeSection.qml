// Modified for Plasmatile (2026).
/*
    SPDX-FileCopyrightText: 2014-2015 Harald Sitter <sitter@kde.org>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

import QtQuick
import QtQml.Models
import QtQuick.Layouts

import org.kde.plasma.core as PlasmaCore
import org.kde.ksvg as KSvg
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras

import org.kde.kcmutils as KCMUtils
import org.kde.config as KConfig

import org.kde.plasma.private.volume
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

Item {
    id: main
    property bool expanded: true
    readonly property int switchWidth: Kirigami.Units.gridUnit * 14
    readonly property int switchHeight: Kirigami.Units.gridUnit * 8
    readonly property bool inPanel: false
    readonly property bool compactInPanel: false
    // Settings of the original applet (in memory only here)
    QtObject { id: cfg; property string currentTab: "devices"; property bool pin: false }
    // as high as header, visible devices or applications and footer together
    // Speaker test: short announcement on the chosen device and channel
    function testSpeaker(device, channel) {
        const q = v => "'" + String(v).replace(/'/g, "'\\''") + "'"
        const file = "/usr/share/sounds/freedesktop/stereo/audio-channel-" + (!channel || channel === "lfe" ? "front-center" : channel) + ".oga"
        testSound.connectSource("paplay --device=" + q(device) + (channel ? " --channel-map=" + channel : "") + " " + file + " # " + Date.now())
    }
    P5Support.DataSource {
        id: testSound
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }

    // Both tabs equally high (as high as the larger one) so nothing jumps when switching.
    // The visible tab is measured; the other counts with its last size or an estimate by count.
    property int rowTick: 0
    property var measured: ({})     // "devices"/"streams" -> { h, n }
    readonly property bool onStreams: contentView.currentItem === streamsView
    readonly property real shownList: contentView.currentItem?.contentItem?.contentHeight ?? 0
    function rowsIn(streams) {
        return streams ? paSinkInputFilterModel.rowCount() + paSourceOutputFilterModel.rowCount()
                       : paSinkFilterModel.rowCount() + paSourceFilterModel.rowCount()
    }
    function remember() {
        if (shownList <= Kirigami.Units.gridUnit) return
        const m = Object.assign({}, measured)
        m[onStreams ? "streams" : "devices"] = { h: shownList, n: rowsIn(onStreams) }
        measured = m
    }
    function listHeight(streams) {
        const n = rowsIn(streams), last = measured[streams ? "streams" : "devices"]
        if (streams === onStreams && shownList > Kirigami.Units.gridUnit) return shownList
        if (last && last.n === n) return last.h
        return n > 0 ? n * Kirigami.Units.gridUnit * 3.8 + Kirigami.Units.gridUnit * 2 : Kirigami.Units.gridUnit * 6
    }
    onShownListChanged: Qt.callLater(remember)
    Instantiator {
        model: [paSinkFilterModel, paSourceFilterModel, paSinkInputFilterModel, paSourceOutputFilterModel]
        delegate: Connections {
            required property var modelData
            target: modelData
            function onRowsInserted() { main.rowTick++ }
            function onRowsRemoved() { main.rowTick++ }
            function onModelReset() { main.rowTick++ }
            function onLayoutChanged() { main.rowTick++ }
        }
    }
    property bool flexible: false   // at the very bottom of the popup: only as high as the open tab
    implicitHeight: {
        if (micTestActive) return Kirigami.Units.gridUnit * 21
        rowTick   // recalculate when devices or applications appear or disappear
        return (fullRep.header?.implicitHeight ?? 0) + (fullRep.footer?.implicitHeight ?? 0)
             + (flexible ? listHeight(onStreams) : Math.max(listHeight(false), listHeight(true))) + Kirigami.Units.smallSpacing
    }

    GlobalConfig {
        id: config
    }


    property bool volumeFeedback: config.audioFeedback
    property bool globalMuteSinks: config.globalMuteSinks
    property bool globalMuteSources: config.globalMuteSources
    property string displayName: i18nd("plasma_applet_org.kde.plasma.volume", "Audio Volume")
    property QtObject draggedStream: null

    // Plasmatile: always show virtual devices; instead each device can be hidden.
    // Unlocked ("editing") the hidden ones are visible too so they can be brought back.
    property bool editing: false
    readonly property var hiddenDevices: Plasmoid.configuration.hiddenAudioDevices
    function deviceHidden(name) { return hiddenDevices.indexOf(name) >= 0 }
    function toggleDevice(name) {
        Plasmoid.configuration.hiddenAudioDevices = deviceHidden(name) ? hiddenDevices.filter(x => x !== name) : hiddenDevices.concat([name])
    }
    // Plasmatile: own order of the devices (top = first), changed with the arrows while editing
    readonly property var deviceOrder: Plasmoid.configuration.audioOrder
    function moveDevice(item, dir) {
        const v = item.ListView.view
        const names = []
        for (let i = 0; i < v.count; i++) { const it = v.itemAtIndex(i); if (it) names.push(it.model.Name) }
        const i = names.indexOf(item.model.Name), j = i + dir
        if (i < 0 || j < 0 || j >= names.length) return
        names.splice(j, 0, names.splice(i, 1)[0])
        Plasmoid.configuration.audioOrder = names.concat(deviceOrder.filter(x => names.indexOf(x) < 0))
    }
    function deviceFilters() {
        const hidden = hiddenDevices, all = editing
        return [{ role: "Name", value: name => all || hidden.indexOf(name) < 0 }]
    }

    property bool micTestActive: false


    // DEFAULT_SINK_NAME in module-always-sink.c
    readonly property string dummyOutputName: "auto_null"
    readonly property bool appletContextReady: Context.state === Context.State.Ready
    readonly property bool kdedContextReady: kded.contextConnected
    readonly property bool contextIsReady: {
        return appletContextReady && kdedContextReady
    }
    readonly property bool contextIsAutoConnecting: Context.autoConnecting || kded.contextAutoConnecting
    readonly property string noDevicePlaceholderMessage: {
        if (!contextIsReady) {
            if (!contextIsAutoConnecting) {
                return i18ndc("plasma_applet_org.kde.plasma.volume", "@label", "Connection to the Sound Service Lost")
            }
            return i18ndc("plasma_applet_org.kde.plasma.volume", "@label", "Connection to the Sound Service Lost")
        }
        return i18nd("plasma_applet_org.kde.plasma.volume", "No output or input devices found")
    }
    readonly property string noDeviceExplanation: {
        if (!contextIsReady && contextIsAutoConnecting) {
            return i18ndc("plasma_applet_org.kde.plasma.volume", "@info reconnecting to pulseaudio", "Trying to reconnect…")
        }
        return ""
    }

    readonly property Kirigami.Action backAction: Kirigami.Action {
        enabled: main.micTestActive
        onTriggered: {
            micTestActive = false;
            fullRep.microphoneTestPage?.stopTest();
        }
    }


    function nodeName(pulseObject) {
        if (pulseObject.description) {
            return pulseObject.description
        }

        if (pulseObject.name) {
            return pulseObject.name
        }

        return i18nd("plasma_applet_org.kde.plasma.volume", "Device name not found")
    }

    function isDummyOutput(output) {
        return output && output.name === dummyOutputName;
    }

    function volumePercent(volume) {
        return Math.round(volume / PulseAudio.NormalVolume * 100.0);
    }

    function playFeedback(sinkIndex) {
        if (!volumeFeedback) {
            return;
        }
        if (sinkIndex == undefined) {
            sinkIndex = PreferredDevice.sink.index;
        }
        feedback.play(sinkIndex);
    }

    // Output devices
    readonly property SinkModel paSinkModel: SinkModel { id: paSinkModel }

    // Input devices
    readonly property SourceModel paSourceModel: SourceModel { id: paSourceModel }

    // Confusingly, Sink Input is what PulseAudio calls streams that send audio to an output device
    readonly property SinkInputModel paSinkInputModel: SinkInputModel { id: paSinkInputModel }

    // Confusingly, Source Output is what PulseAudio calls streams that take audio from an input device
    readonly property SourceOutputModel paSourceOutputModel: SourceOutputModel { id: paSourceOutputModel }

    // active output devices
    readonly property PulseObjectFilterModel paSinkFilterModel: PulseObjectFilterModel {
        id: paSinkFilterModel
        filterOutInactiveDevices: true
        filterVirtualDevices: false
        filters: main.deviceFilters()
        sourceModel: paSinkModel
    }

    // active input devices
    readonly property PulseObjectFilterModel paSourceFilterModel: PulseObjectFilterModel {
        id: paSourceFilterModel
        filterOutInactiveDevices: true
        filterVirtualDevices: false
        filters: main.deviceFilters()
        sourceModel: paSourceModel
    }

    // non-virtual streams going to output devices
    readonly property PulseObjectFilterModel paSinkInputFilterModel: PulseObjectFilterModel {
        id: paSinkInputFilterModel
        filters: [
            { role: "VirtualStream", value: false },
            { role: "Client", value: (client) => client.name !== "libcanberra" },
        ]
        sourceModel: paSinkInputModel
    }

    // non-virtual streams coming from input devices
    readonly property PulseObjectFilterModel paSourceOutputFilterModel: PulseObjectFilterModel {
        id: paSourceOutputFilterModel
        filters: [ { role: "VirtualStream", value: false } ]
        sourceModel: paSourceOutputModel
    }

    readonly property CardModel paCardModel: CardModel {
        id: paCardModel

        function indexOfCardNumber(cardNumber) {
            const indexRole = KItemModels.KRoleNames.role("Index");
            for (let idx = 0; idx < count; ++idx) {
                if (data(index(idx, 0), indexRole) === cardNumber) {
                    return index(idx, 0);
                }
            }
            return index(-1, 0);
        }
    }

    // Only exists because the default CompactRepresentation doesn't expose:
    // - scroll actions
    // - a middle-click action
    // TODO remove once it gains those features.


    VolumeFeedback {
        id: feedback
    }

    PlasmaExtras.Representation {
        id: fullRep
        anchors.fill: parent


        collapseMarginsHint: true

        KeyNavigation.down: tabBar.currentItem

        property list<string> hiddenTypes: []

        property var microphoneTestPage: microphoneTestComponent

        function beginMoveStream(type: /* "sink" | "source" */ string) {
            if (type === "sink") {
                hiddenTypes = ["source"]
            } else if (type === "source") {
                hiddenTypes = ["sink"]
            }
            tabBar.setCurrentIndex(devicesTab.PC3.TabBar.index)
        }

        function endMoveStream() {
            hiddenTypes = []
            tabBar.setCurrentIndex(streamsTab.PC3.TabBar.index)
        }

        Connections {
            target: main
            function onExpandedChanged() : void {
                if (!expanded) {
                    micTestActive = false;
                    fullRep.microphoneTestPage?.stopTest();
                    contentView.currentItem.reset()
                }
            }
        }

        header: PlasmaExtras.PlasmoidHeading {
            // Make this toolbar's buttons align vertically with the ones above
            rightPadding: -1
            // Allow tabbar to touch the header's bottom border
            bottomPadding: -bottomInset
            visible: !micTestActive

            RowLayout {
                anchors.fill: parent
                spacing: Kirigami.Units.smallSpacing

                PC3.TabBar {
                    id: tabBar
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    currentIndex: {
                        switch (cfg.currentTab) {
                        case "devices":
                            return devicesTab.PC3.TabBar.index;
                        case "streams":
                            return streamsTab.PC3.TabBar.index;
                        }
                    }

                    KeyNavigation.right: muteSinksButton
                    Keys.onDownPressed: event => {
                        contentView.currentItem.contentItem.upperListView.currentIndex = 0
                        event.accepted = false // pass to KeyNavigation, set inside StackView
                    }

                    onCurrentIndexChanged: {
                        Qt.callLater( () => { // callLater to avoid interference while loading
                            switch (currentIndex) {
                            case devicesTab.PC3.TabBar.index:
                                cfg.currentTab = "devices";
                                break;
                            case streamsTab.PC3.TabBar.index:
                                cfg.currentTab = "streams";
                                break;
                            }
                        })
                    }

                    PC3.TabButton {
                        id: devicesTab
                        text: i18nd("plasma_applet_org.kde.plasma.volume", "Devices")

                        KeyNavigation.up: fullRep.KeyNavigation.up
                    }

                    PC3.TabButton {
                        id: streamsTab
                        text: i18nd("plasma_applet_org.kde.plasma.volume", "Applications")

                        KeyNavigation.up: fullRep.KeyNavigation.up
                    }
                }

                PC3.ToolButton {
                    id: muteSinksButton
                    icon.name: "audio-volume-muted"
                    text: i18nd("plasma_applet_org.kde.plasma.volume", "Force mute all playback devices")
                    display: PC3.AbstractButton.IconOnly
                    checkable: true
                    checked: main.globalMuteSinks
                    onClicked: GlobalService.globalMuteSinks()
                    KeyNavigation.right: muteSourcesButton
                    PC3.ToolTip { text: parent.text }
                }

                PC3.ToolButton {
                    id: muteSourcesButton
                    icon.name: "microphone-sensitivity-muted"
                    text: i18nd("plasma_applet_org.kde.plasma.volume", "Force mute all input devices")
                    display: PC3.AbstractButton.IconOnly
                    checkable: true
                    checked: main.globalMuteSources
                    onClicked: GlobalService.globalMuteSources()
                    KeyNavigation.right: raiseMaximumVolumeCheckbox
                    PC3.ToolTip { text: parent.text }
                }

                PC3.ToolButton { // Plasmatile: instead of the wide switch at the bottom
                    id: raiseMaximumVolumeCheckbox
                    icon.name: "audio-volume-high-warning"
                    text: i18nd("plasma_applet_org.kde.plasma.volume", "Raise maximum volume")
                    display: PC3.AbstractButton.IconOnly
                    checkable: true
                    checked: config.raiseMaximumVolume
                    onToggled: {
                        config.raiseMaximumVolume = checked;
                        config.save();
                        raiseMaxVolumeWarning.visible = checked;
                    }
                    KeyNavigation.right: configureButton
                    PC3.ToolTip { text: parent.text }
                }

                PC3.ToolButton {
                    id: configureButton
                    visible: true

                    icon.name: "configure"
                    onClicked: configureAction.trigger()

                    Accessible.name: configureAction.text
                    PC3.ToolTip {
                        text: configureAction.text
                    }
                }

                PC3.ToolButton {
                    visible: main.compactInPanel && true

                    icon.name: "window-pin-symbolic"
                    text: i18ndc("plasma_applet_org.kde.plasma.volume", "@action:button keep this widget's pop-up open until explicitly dismissed", "Keep open")
                    display: PC3.AbstractButton.IconOnly

                    checkable: true
                    checked: cfg.pin
                    onToggled: cfg.pin = checked

                    PC3.ToolTip.text: text
                    PC3.ToolTip.visible: hovered || activeFocus
                    PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
                }
            }
        }

        // NOTE: using a StackView instead of a SwipeView partly because
        // SwipeView would never start with the correct initial view when the
        // last saved view was the streams view.
        // We also don't need to be able to swipe between views.
        contentItem: Item {
            HorizontalStackView {
                id: contentView
                visible: !micTestActive
                anchors.fill: parent
                initialItem: cfg.currentTab === "streams" ? streamsView : devicesView
                movementTransitionsEnabled: currentItem !== null
                property TwoPartView deviceViewItem: TwoPartView {
                    id: devicesView
                    upperModel: paSinkFilterModel
                    upperType: "sink"
                    lowerModel: paSourceFilterModel
                    lowerType: "source"
                    iconName: "audio-volume-muted" + (Qt.application.layoutDirection === Qt.RightToLeft ? "-rtl" : "");
                    placeholderText: main.noDevicePlaceholderMessage
                    explanationText: main.noDeviceExplanation
                    helpfulAction: Kirigami.Action {
                        text: i18ndc("plasma_applet_org.kde.plasma.volume", "@action retry connecting to pulseaudio", "Retry")
                        icon.name: "view-refresh-symbolic"
                        onTriggered: {
                            if (!main.kdedContextReady) {
                                kded.reconnectContextAsync()
                            }
                            if (!main.appletContextReady) {
                                Context.reconnectDaemon()
                            }
                        }
                        // Fun fact: visibility of the helpfulAction inside PlaceholderMessage is linked to enabled, not visible
                        enabled: !main.contextIsAutoConnecting && !main.contextIsReady
                    }
                    upperDelegate: DeviceListItem {
                        width: ListView.view.width
                        type: devicesView.upperType
                        focus: ListView.isCurrentItem
                    }
                    lowerDelegate: DeviceListItem {
                        width: ListView.view.width
                        type: devicesView.lowerType
                        focus: ListView.isCurrentItem
                    }
                    HorizontalStackView.onStatusChanged: devicesView.reset()
                }
                // NOTE: Don't unload this while dragging and dropping a stream
                // to a device or else the D&D operation will be cancelled.
                property TwoPartView streamsViewItem: TwoPartView {
                    id: streamsView
                    upperModel: paSinkInputFilterModel
                    upperType: "sink-input"
                    lowerModel: paSourceOutputFilterModel
                    lowerType: "source-output"
                    iconName: "edit-none"
                    placeholderText: i18nd("plasma_applet_org.kde.plasma.volume", "No applications playing or recording audio")
                    upperDelegate: StreamListItem {
                        width: ListView.view.width
                        type: streamsView.upperType
                        devicesModel: paSinkFilterModel
                        focus: ListView.isCurrentItem
                    }
                    lowerDelegate: StreamListItem {
                        width: ListView.view.width
                        type: streamsView.lowerType
                        devicesModel: paSourceFilterModel
                        focus: ListView.isCurrentItem
                    }
                    HorizontalStackView.onStatusChanged: devicesView.reset()
                }
                Connections {
                    target: tabBar
                    function onCurrentIndexChanged() {
                        if (tabBar.currentItem === devicesTab) {
                            contentView.reverseTransitions = false
                            contentView.replace(devicesView)
                        } else if (tabBar.currentItem === streamsTab) {
                            contentView.reverseTransitions = true
                            contentView.replace(streamsView)
                        }
                    }
                }
            }
            MicrophoneTestView {
                id: microphoneTestComponent
                anchors.fill: parent
                visible: micTestActive
                showInternalBackButton: false
                onBackRequested: {
                    main.micTestActive = false;
                    microphoneTestComponent.stopTest();
                }
            }
        }

        component TwoPartView : PC3.ScrollView {
            id: scrollView
            required property PulseObjectFilterModel upperModel
            required property string upperType
            required property Component upperDelegate
            required property PulseObjectFilterModel lowerModel
            required property string lowerType
            required property Component lowerDelegate
            property string iconName: ""
            property string placeholderText: ""
            property string explanationText: ""
            property Kirigami.Action helpfulAction: null

             // HACK: workaround for https://bugreports.qt.io/browse/QTBUG-83890
            PC3.ScrollBar.horizontal.policy: PC3.ScrollBar.AlwaysOff

            function reset() : void {
                upperSection.currentIndex = -1
                lowerSection.currentIndex = -1
            }

            Loader {
                parent: scrollView
                anchors.centerIn: parent
                width: parent.width -  Kirigami.Units.gridUnit * 4
                active: visible
                visible: scrollView.placeholderText.length > 0 && !upperSection.visible && !lowerSection.visible
                sourceComponent: PlasmaExtras.PlaceholderMessage {
                    iconName: scrollView.iconName
                    text: scrollView.placeholderText
                    explanation: scrollView.explanationText
                    helpfulAction: scrollView.helpfulAction
                }
            }
            contentItem: Flickable {
                contentHeight: layout.implicitHeight
                clip: true

                property ListView upperListView: upperSection.visible ? upperSection : lowerSection
                property ListView lowerListView: lowerSection.visible ? lowerSection : upperSection

                ColumnLayout {
                    id: layout
                    width: parent.width
                    spacing: 0

                    PlasmaExtras.ListSectionHeader {
                        id: upperSectionHeader
                        visible: upperSection.visible && text != "" && (upperSection.count > 1 || lowerSection.count > 1)
                        Layout.fillWidth: true
                        topPadding: Kirigami.Units.mediumSpacing
                        leftPadding: !mirrored ? 2 * Kirigami.Units.smallSpacing : padding // extra spacing to align with icon/label/radiobutton
                        rightPadding: mirrored ? 2 * Kirigami.Units.smallSpacing : padding
                        text: {
                            switch (scrollView.upperType) {
                                case "sink":
                                    return i18ndc("plasma_applet_org.kde.plasma.volume", "@title:group listview section header", "Output Devices")
                                case "sink-input":
                                    return i18ndc("plasma_applet_org.kde.plasma.volume", "@title:group listview section header", "Output Streams")
                                default:
                                    return ""
                            }
                        }
                    }

                    ListView {
                        id: upperSection
                        property bool otherViewHasRadioButtons: lowerSection.visible && (lowerSection.count > 1)
                        visible: count && !fullRep.hiddenTypes.includes(scrollView.upperType)
                        interactive: false
                        Layout.fillWidth: true
                        implicitHeight: contentHeight
                        Accessible.name: upperSectionHeader.text
                        Accessible.role: Accessible.List
                        model: SortedDevices { order: main.deviceOrder; sortable: scrollView.upperType === "sink" || scrollView.upperType === "source"; model: scrollView.upperModel; delegate: scrollView.upperDelegate }
                        focus: visible
                        keyNavigationEnabled: true
                        currentIndex: -1
                        highlight: PlasmaExtras.Highlight {
                            visible: upperSection.activeFocus
                        }
                        highlightMoveDuration: Kirigami.Units.shortDuration

                        // Careful, qml can get confused about the fallback chain between StackView and outside
                        KeyNavigation.up: scrollView.PC3.StackView.status === PC3.StackView.Active ? tabBar : null
                        KeyNavigation.backtab: scrollView.PC3.StackView.status !== PC3.StackView.Active ? null
                                             : (configureButton.visible ? configureButton : tabBar)

                        Keys.onDownPressed: event => {
                            if (currentIndex == count - 1 && lowerSection.visible) {
                                lowerSection.currentIndex = 0;
                            }
                            event.accepted = false; // pass to KeyNavigation
                        }
                        KeyNavigation.down: lowerSection.visible ? lowerSection : raiseMaximumVolumeCheckbox
                    }
                    KSvg.SvgItem {
                        imagePath: "widgets/line"
                        elementId: "horizontal-line"
                        Layout.fillWidth: true
                        Layout.leftMargin: Kirigami.Units.smallSpacing * 2
                        Layout.rightMargin: Layout.leftMargin
                        Layout.topMargin: Kirigami.Units.smallSpacing // a bit smaller as the sliders cause a visual gap
                        visible: upperSection.visible && lowerSection.visible && upperSection.count === 1 && lowerSection.count === 1
                    }
                    PlasmaExtras.ListSectionHeader {
                        id: lowerSectionHeader
                        visible: lowerSection.visible && text != ""  && (upperSection.count > 1 || lowerSection.count > 1)
                        Layout.fillWidth: true
                        topPadding: Kirigami.Units.smallSpacing
                        leftPadding: !mirrored ? 2 * Kirigami.Units.smallSpacing : padding // extra spacing to align with icon/label/radiobutton
                        rightPadding: mirrored ? 2 * Kirigami.Units.smallSpacing : padding
                        text: {
                            switch (scrollView.lowerType) {
                                case "source":
                                    return i18ndc("plasma_applet_org.kde.plasma.volume", "@title:group listview section header", "Input Devices")
                                case "source-output":
                                    return i18ndc("plasma_applet_org.kde.plasma.volume", "@title:group listview section header", "Input Streams")
                                default:
                                    return ""
                            }
                        }
                    }
                    ListView {
                        id: lowerSection
                        property bool otherViewHasRadioButtons: upperSection.visible && (upperSection.count > 1)
                        visible: count && !fullRep.hiddenTypes.includes(scrollView.lowerType)
                        interactive: false
                        Layout.fillWidth: true
                        implicitHeight: contentHeight
                        Accessible.name: lowerSectionHeader.text
                        Accessible.role: Accessible.List
                        model: SortedDevices { order: main.deviceOrder; sortable: scrollView.lowerType === "sink" || scrollView.lowerType === "source"; model: scrollView.lowerModel; delegate: scrollView.lowerDelegate }
                        keyNavigationEnabled: true
                        currentIndex: -1
                        highlight: PlasmaExtras.Highlight {
                            visible: lowerSection.activeFocus
                        }
                        highlightMoveDuration: Kirigami.Units.shortDuration

                        Keys.onUpPressed: event => {
                            if (currentIndex == 0 && upperSection.visible) {
                                upperSection.currentIndex = upperSection.count - 1;
                            }
                            event.accepted = false; // pass to KeyNavigation
                        }
                        KeyNavigation.up: upperSection
                        KeyNavigation.down: scrollView.PC3.StackView.status === PC3.StackView.Active ? raiseMaximumVolumeCheckbox : null
                    }
                }
            }
        }

        footer: PlasmaExtras.PlasmoidHeading {
            id: footerToolbar

            visible: !micTestActive && raiseMaxVolumeWarning.visible   // Plasmatile: only for the warning now
            readonly property int margins: Kirigami.Units.smallSpacing


            ColumnLayout {
                width: parent.width
                spacing: 0

                Kirigami.InlineMessage {
                    id: raiseMaxVolumeWarning

                    Layout.fillWidth: true
                    Layout.margins: footerToolbar.margins

                    showCloseButton: true
                    type: Kirigami.MessageType.Warning

                    text: xi18ndc("plasma_applet_org.kde.plasma.volume", "@info", "Prolonged use of this feature will damage the device's speakers. Only use it temporarily to make quiet media audible.")
                }

            }
        }
    }

    KDEDProxy {
        id: kded
    }



    PlasmaCore.Action {
        id: configureAction
        text: i18nd("plasma_applet_org.kde.plasma.volume", "&Configure Audio Devices…")
        icon.name: "configure"
        visible: KConfig.KAuthorized.authorizeControlModule("kcm_pulseaudio")
        onTriggered: KCMUtils.KCMLauncher.openSystemSettings("kcm_pulseaudio")
    }
}
