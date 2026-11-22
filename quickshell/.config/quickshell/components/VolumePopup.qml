import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

PopupWindow {
    id: popup

    required property Item anchorItem
    property double lastClosedMs: 0

    readonly property var defaultSink: Pipewire.defaultAudioSink
    readonly property bool sinkReady: defaultSink !== null && defaultSink.ready && defaultSink.audio !== null

    readonly property var outputDevices: {
        const list = [];
        const nodes = Pipewire.nodes.values;
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i];
            if (n && n.audio && n.isSink && !n.isStream)
                list.push(n);
        }
        return list;
    }

    readonly property var appStreams: {
        const list = [];
        const nodes = Pipewire.nodes.values;
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i];
            if (n && n.audio && n.isStream && n.isSink)
                list.push(n);
        }
        return list;
    }

    PwObjectTracker {
        objects: popup.visible ? popup.outputDevices.concat(popup.appStreams) : (popup.defaultSink ? [popup.defaultSink] : [])
    }

    function displayName(node) {
        if (!node)
            return "";
        if (node.nickname && node.nickname.length > 0)
            return node.nickname;
        if (node.description && node.description.length > 0)
            return node.description;
        return node.name;
    }

    function streamName(node) {
        if (!node)
            return "";
        const props = node.properties || {};
        return props["application.name"] || node.description || node.name;
    }

    function toggle() {
        if (visible) {
            visible = false;
        } else {
            if (Date.now() - lastClosedMs < 200)
                return;
            anchor.updateAnchor();
            visible = true;
        }
    }

    visible: false
    color: "transparent"
    grabFocus: true

    implicitWidth: 320
    implicitHeight: Math.min(cardLayout.implicitHeight + 24, 460)

    anchor {
        item: popup.anchorItem
        edges: Edges.Bottom | Edges.Right
        gravity: Edges.Bottom | Edges.Left
        margins.top: 6
        adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip
    }

    onVisibleChanged: {
        if (visible) {
            anchor.updateAnchor();
            keyHandler.forceActiveFocus();
        } else {
            lastClosedMs = Date.now();
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: "#1a1b26"
        border.color: "#292e42"
        border.width: 1

        FocusScope {
            id: keyHandler
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: popup.visible = false

            ColumnLayout {
                id: cardLayout
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 10

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: (popup.sinkReady && popup.defaultSink.audio.muted) ? "󰝟" : "󰕾"
                        color: (popup.sinkReady && popup.defaultSink.audio.muted) ? "#f7768e" : "#7aa2f7"
                        font.family: "FiraCode Nerd Font"
                        font.pixelSize: 16
                    }

                    Text {
                        text: "Volume"
                        color: "#c0caf5"
                        font.pixelSize: 14
                        font.bold: true
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Mute button
                    Rectangle {
                        visible: popup.sinkReady
                        implicitWidth: muteBtnText.implicitWidth + 14
                        height: 22
                        radius: 4
                        color: (popup.sinkReady && popup.defaultSink.audio.muted) ? "#3b2333" : (muteMouse.containsMouse ? "#292e42" : "#24283b")
                        border.color: (popup.sinkReady && popup.defaultSink.audio.muted) ? "#f7768e" : "#414868"
                        border.width: 1

                        Text {
                            id: muteBtnText
                            anchors.centerIn: parent
                            text: (popup.sinkReady && popup.defaultSink.audio.muted) ? "Unmute" : "Mute"
                            color: (popup.sinkReady && popup.defaultSink.audio.muted) ? "#f7768e" : "#c0caf5"
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: muteMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (popup.sinkReady)
                                    popup.defaultSink.audio.muted = !popup.defaultSink.audio.muted;
                            }
                        }
                    }
                }

                // Master volume slider
                RowLayout {
                    visible: popup.sinkReady
                    Layout.fillWidth: true
                    spacing: 10

                    AudioSlider {
                        Layout.fillWidth: true
                        value: (popup.sinkReady && !isNaN(popup.defaultSink.audio.volume)) ? popup.defaultSink.audio.volume : 0
                        muted: popup.sinkReady ? popup.defaultSink.audio.muted : true
                        onMoved: newVal => {
                            if (popup.sinkReady) {
                                popup.defaultSink.audio.volume = newVal;
                                if (popup.defaultSink.audio.muted && newVal > 0)
                                    popup.defaultSink.audio.muted = false;
                            }
                        }
                    }

                    Text {
                        Layout.preferredWidth: 36
                        horizontalAlignment: Text.AlignRight
                        text: (popup.sinkReady && !isNaN(popup.defaultSink.audio.volume)) ? (Math.round(popup.defaultSink.audio.volume * 100) + "%") : "0%"
                        color: "#c0caf5"
                        font.pixelSize: 12
                    }
                }

                // Divider
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: "#292e42"
                }

                // Output devices section
                Text {
                    text: "Output Devices"
                    color: "#565f89"
                    font.pixelSize: 11
                    font.bold: true
                }

                Text {
                    visible: popup.outputDevices.length === 0
                    Layout.fillWidth: true
                    text: "No output devices found"
                    color: "#565f89"
                    font.pixelSize: 12
                }

                Flickable {
                    id: devicesFlickable
                    visible: popup.outputDevices.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(devicesCol.implicitHeight, 160)
                    contentWidth: width
                    contentHeight: devicesCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: devicesCol
                        width: devicesFlickable.width
                        spacing: 4

                        Repeater {
                            model: popup.outputDevices

                            delegate: Rectangle {
                                id: devRow
                                required property var modelData
                                readonly property bool isDefault: popup.defaultSink !== null && popup.defaultSink.id === modelData.id

                                Layout.fillWidth: true
                                implicitHeight: devContent.implicitHeight + 12
                                radius: 6
                                color: isDefault ? "#24283b" : (devMouse.containsMouse ? "#292e42" : "transparent")
                                border.color: isDefault ? "#7aa2f7" : "transparent"
                                border.width: isDefault ? 1 : 0

                                RowLayout {
                                    id: devContent
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 8

                                    Text {
                                        text: devRow.isDefault ? "󰄬" : "󰓃"
                                        color: devRow.isDefault ? "#9ece6a" : "#565f89"
                                        font.family: "FiraCode Nerd Font"
                                        font.pixelSize: 14
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: popup.displayName(devRow.modelData)
                                        color: "#c0caf5"
                                        font.pixelSize: 12
                                        font.bold: devRow.isDefault
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: devMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Pipewire.preferredDefaultAudioSink = devRow.modelData
                                }
                            }
                        }
                    }
                }

                // Active application streams (shown when apps are playing audio)
                Rectangle {
                    visible: popup.appStreams.length > 0
                    Layout.fillWidth: true
                    height: 1
                    color: "#292e42"
                }

                Text {
                    visible: popup.appStreams.length > 0
                    text: "Applications"
                    color: "#565f89"
                    font.pixelSize: 11
                    font.bold: true
                }

                Flickable {
                    id: streamsFlickable
                    visible: popup.appStreams.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(streamsCol.implicitHeight, 130)
                    contentWidth: width
                    contentHeight: streamsCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: streamsCol
                        width: streamsFlickable.width
                        spacing: 8

                        Repeater {
                            model: popup.appStreams

                            delegate: ColumnLayout {
                                id: streamItem
                                required property var modelData
                                readonly property bool ready: modelData !== null && modelData.ready && modelData.audio !== null

                                Layout.fillWidth: true
                                spacing: 4

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        Layout.fillWidth: true
                                        text: popup.streamName(streamItem.modelData)
                                        color: "#c0caf5"
                                        font.pixelSize: 12
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: (streamItem.ready && streamItem.modelData.audio.muted) ? "󰝟" : "󰕾"
                                        color: (streamItem.ready && streamItem.modelData.audio.muted) ? "#f7768e" : "#7aa2f7"
                                        font.family: "FiraCode Nerd Font"
                                        font.pixelSize: 14

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (streamItem.ready)
                                                    streamItem.modelData.audio.muted = !streamItem.modelData.audio.muted;
                                            }
                                        }
                                    }

                                    Text {
                                        Layout.preferredWidth: 32
                                        horizontalAlignment: Text.AlignRight
                                        text: (streamItem.ready && !isNaN(streamItem.modelData.audio.volume)) ? (Math.round(streamItem.modelData.audio.volume * 100) + "%") : "0%"
                                        color: "#a9b1d6"
                                        font.pixelSize: 11
                                    }
                                }

                                AudioSlider {
                                    Layout.fillWidth: true
                                    value: (streamItem.ready && !isNaN(streamItem.modelData.audio.volume)) ? streamItem.modelData.audio.volume : 0
                                    muted: streamItem.ready ? streamItem.modelData.audio.muted : true
                                    onMoved: newVal => {
                                        if (streamItem.ready) {
                                            streamItem.modelData.audio.volume = newVal;
                                            if (streamItem.modelData.audio.muted && newVal > 0)
                                                streamItem.modelData.audio.muted = false;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
