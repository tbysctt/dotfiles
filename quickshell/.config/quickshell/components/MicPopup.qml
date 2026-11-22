import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

PopupWindow {
    id: popup

    required property Item anchorItem
    property double lastClosedMs: 0

    readonly property var defaultSource: Pipewire.defaultAudioSource
    readonly property bool sourceReady: defaultSource !== null && defaultSource.ready && defaultSource.audio !== null

    readonly property var inputDevices: {
        const list = [];
        const nodes = Pipewire.nodes.values;
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i];
            if (n && n.audio && !n.isSink && !n.isStream) {
                const name = n.name || "";
                if (!name.endsWith(".monitor"))
                    list.push(n);
            }
        }
        return list;
    }

    PwObjectTracker {
        objects: popup.visible ? popup.inputDevices : (popup.defaultSource ? [popup.defaultSource] : [])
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
    implicitHeight: Math.min(cardLayout.implicitHeight + 24, 420)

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
                        text: (popup.sourceReady && popup.defaultSource.audio.muted) ? "󰍭" : "󰍬"
                        color: (popup.sourceReady && popup.defaultSource.audio.muted) ? "#f7768e" : "#7aa2f7"
                        font.family: "FiraCode Nerd Font"
                        font.pixelSize: 16
                    }

                    Text {
                        text: "Microphone"
                        color: "#c0caf5"
                        font.pixelSize: 14
                        font.bold: true
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Mute button
                    Rectangle {
                        visible: popup.sourceReady
                        implicitWidth: muteBtnText.implicitWidth + 14
                        height: 22
                        radius: 4
                        color: (popup.sourceReady && popup.defaultSource.audio.muted) ? "#3b2333" : (muteMouse.containsMouse ? "#292e42" : "#24283b")
                        border.color: (popup.sourceReady && popup.defaultSource.audio.muted) ? "#f7768e" : "#414868"
                        border.width: 1

                        Text {
                            id: muteBtnText
                            anchors.centerIn: parent
                            text: (popup.sourceReady && popup.defaultSource.audio.muted) ? "Unmute" : "Mute"
                            color: (popup.sourceReady && popup.defaultSource.audio.muted) ? "#f7768e" : "#c0caf5"
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: muteMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (popup.sourceReady)
                                    popup.defaultSource.audio.muted = !popup.defaultSource.audio.muted;
                            }
                        }
                    }
                }

                // Input gain slider
                RowLayout {
                    visible: popup.sourceReady
                    Layout.fillWidth: true
                    spacing: 10

                    AudioSlider {
                        Layout.fillWidth: true
                        value: (popup.sourceReady && !isNaN(popup.defaultSource.audio.volume)) ? popup.defaultSource.audio.volume : 0
                        muted: popup.sourceReady ? popup.defaultSource.audio.muted : true
                        onMoved: newVal => {
                            if (popup.sourceReady) {
                                popup.defaultSource.audio.volume = newVal;
                                if (popup.defaultSource.audio.muted && newVal > 0)
                                    popup.defaultSource.audio.muted = false;
                            }
                        }
                    }

                    Text {
                        Layout.preferredWidth: 36
                        horizontalAlignment: Text.AlignRight
                        text: (popup.sourceReady && !isNaN(popup.defaultSource.audio.volume)) ? (Math.round(popup.defaultSource.audio.volume * 100) + "%") : "0%"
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

                // Input devices section
                Text {
                    text: "Input Devices"
                    color: "#565f89"
                    font.pixelSize: 11
                    font.bold: true
                }

                Text {
                    visible: popup.inputDevices.length === 0
                    Layout.fillWidth: true
                    text: "No input devices found"
                    color: "#565f89"
                    font.pixelSize: 12
                }

                Flickable {
                    id: devicesFlickable
                    visible: popup.inputDevices.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(devicesCol.implicitHeight, 220)
                    contentWidth: width
                    contentHeight: devicesCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: devicesCol
                        width: devicesFlickable.width
                        spacing: 4

                        Repeater {
                            model: popup.inputDevices

                            delegate: Rectangle {
                                id: devRow
                                required property var modelData
                                readonly property bool isDefault: popup.defaultSource !== null && popup.defaultSource.id === modelData.id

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
                                        text: devRow.isDefault ? "󰄬" : "󰍬"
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
                                    onClicked: Pipewire.preferredDefaultAudioSource = devRow.modelData
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
