import Quickshell
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts

PopupWindow {
    id: popup

    required property Item anchorItem
    property var adapter: null
    property double lastClosedMs: 0

    readonly property bool adapterBlocked: adapter !== null && adapter.state === BluetoothAdapterState.Blocked

    function isRawMacName(dev) {
        if (!dev)
            return true;
        const n = (dev.name || "").trim();
        if (n.length === 0)
            return true;
        const normName = n.replace(/[-:]/g, "").toUpperCase();
        const normAddr = (dev.address || "").replace(/[-:]/g, "").toUpperCase();
        return normAddr.length > 0 && normName === normAddr;
    }

    readonly property var sortedDevices: {
        if (!adapter || !adapter.enabled)
            return [];
        const raw = adapter.devices.values;
        const list = [];
        for (let i = 0; i < raw.length; i++) {
            const d = raw[i];
            if (!d)
                continue;
            // Always show connected/paired/pairing devices; filter unnamed MAC-only BLE beacons
            if (!d.connected && !d.paired && !d.bonded && !d.pairing && isRawMacName(d))
                continue;
            list.push(d);
        }
        function rank(d) {
            if (d.connected)
                return 0;
            if (d.state === BluetoothDeviceState.Connecting || d.pairing)
                return 1;
            if (d.paired || d.bonded)
                return 2;
            return 3;
        }
        list.sort((a, b) => {
            const ra = rank(a);
            const rb = rank(b);
            if (ra !== rb)
                return ra - rb;
            const na = (a.name || a.deviceName || a.address || "").toLowerCase();
            const nb = (b.name || b.deviceName || b.address || "").toLowerCase();
            return na.localeCompare(nb);
        });
        return list;
    }

    function toPercent(bat) {
        if (bat === undefined || bat === null || isNaN(bat))
            return 0;
        return Math.max(0, Math.min(100, Math.round(bat <= 1.0 ? bat * 100 : bat)));
    }

    function deviceIcon(dev) {
        if (!dev)
            return "󰂯";
        const ic = (dev.icon || "").toLowerCase();
        if (ic.indexOf("headphone") !== -1 || ic.indexOf("headset") !== -1)
            return "󰋋";
        if (ic.indexOf("audio") !== -1 || ic.indexOf("speaker") !== -1)
            return "󰓃";
        return dev.connected ? "󰂱" : "󰂯";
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

    function onDeviceRowClick(dev) {
        if (!dev)
            return;
        if (dev.connected || dev.state === BluetoothDeviceState.Connecting || dev.pairing)
            return;
        if (dev.paired || dev.bonded) {
            dev.connect();
        } else {
            dev.trusted = true;
            dev.pair();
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
            if (adapter && adapter.enabled)
                adapter.discovering = true;
            keyHandler.forceActiveFocus();
        } else {
            lastClosedMs = Date.now();
            if (adapter && adapter.discovering)
                adapter.discovering = false;
        }
    }

    Connections {
        target: popup.adapter
        function onEnabledChanged() {
            if (!popup.adapter)
                return;
            if (popup.visible && popup.adapter.enabled)
                popup.adapter.discovering = true;
            else if (!popup.adapter.enabled && popup.adapter.discovering)
                popup.adapter.discovering = false;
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
                        text: (popup.adapter && popup.adapter.enabled) ? "󰂯" : "󰂲"
                        color: (popup.adapter && popup.adapter.enabled) ? "#7aa2f7" : "#565f89"
                        font.family: "FiraCode Nerd Font"
                        font.pixelSize: 16
                    }

                    Text {
                        text: "Bluetooth"
                        color: "#c0caf5"
                        font.pixelSize: 14
                        font.bold: true
                    }

                    Text {
                        visible: popup.adapter !== null && popup.adapter.enabled && popup.adapter.discovering
                        text: "Scanning…"
                        color: "#7aa2f7"
                        font.pixelSize: 11
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Scan toggle button
                    Rectangle {
                        visible: popup.adapter !== null && popup.adapter.enabled
                        width: 26
                        height: 26
                        radius: 4
                        color: (popup.adapter && popup.adapter.discovering) ? "#24283b" : (scanMouse.containsMouse ? "#292e42" : "transparent")

                        Text {
                            anchors.centerIn: parent
                            text: "󰑐"
                            color: (popup.adapter && popup.adapter.discovering) ? "#7aa2f7" : "#c0caf5"
                            font.family: "FiraCode Nerd Font"
                            font.pixelSize: 15
                        }

                        MouseArea {
                            id: scanMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (popup.adapter && popup.adapter.enabled)
                                    popup.adapter.discovering = !popup.adapter.discovering;
                            }
                        }
                    }

                    // Bluetooth power toggle switch
                    Rectangle {
                        visible: popup.adapter !== null
                        width: 38
                        height: 20
                        radius: 10
                        opacity: popup.adapterBlocked ? 0.4 : 1.0
                        color: (popup.adapter && popup.adapter.enabled) ? "#7aa2f7" : "#292e42"

                        Behavior on color {
                            ColorAnimation {
                                duration: 150
                            }
                        }

                        Rectangle {
                            width: 14
                            height: 14
                            radius: 7
                            anchors.verticalCenter: parent.verticalCenter
                            x: (popup.adapter && popup.adapter.enabled) ? parent.width - width - 3 : 3
                            color: (popup.adapter && popup.adapter.enabled) ? "#1a1b26" : "#565f89"

                            Behavior on x {
                                NumberAnimation {
                                    duration: 150
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: popup.adapter !== null && !popup.adapterBlocked
                            cursorShape: Qt.PointingHandCursor
                            onClicked: popup.adapter.enabled = !popup.adapter.enabled
                        }
                    }
                }

                // Divider
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: "#292e42"
                }

                // Empty / Off state
                Text {
                    visible: !popup.adapter || !popup.adapter.enabled || popup.sortedDevices.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: 12
                    Layout.bottomMargin: 12
                    horizontalAlignment: Text.AlignHCenter
                    color: "#565f89"
                    font.pixelSize: 12
                    text: {
                        if (!popup.adapter)
                            return "No Bluetooth adapter detected";
                        if (popup.adapterBlocked)
                            return "Bluetooth is blocked by rfkill";
                        if (!popup.adapter.enabled)
                            return "Bluetooth is turned off";
                        return popup.adapter.discovering ? "Scanning for devices…" : "No devices found";
                    }
                }

                // Device list
                Flickable {
                    id: deviceListFlickable
                    visible: popup.adapter !== null && popup.adapter.enabled && popup.sortedDevices.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(deviceListCol.implicitHeight, 290)
                    contentWidth: width
                    contentHeight: deviceListCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: deviceListCol
                        width: deviceListFlickable.width
                        spacing: 4

                        Repeater {
                            model: popup.sortedDevices

                            delegate: Rectangle {
                                id: devRect
                                required property var modelData

                                readonly property bool isConnected: modelData.connected
                                readonly property bool isConnecting: modelData.state === BluetoothDeviceState.Connecting
                                readonly property bool isDisconnecting: modelData.state === BluetoothDeviceState.Disconnecting
                                readonly property bool isPairing: modelData.pairing
                                readonly property bool isPaired: modelData.paired || modelData.bonded

                                Layout.fillWidth: true
                                implicitHeight: devRowContent.implicitHeight + 12
                                radius: 6
                                color: isConnected ? "#24283b" : (devRowMouse.containsMouse ? "#292e42" : "transparent")
                                border.color: isConnected ? "#7aa2f7" : "transparent"
                                border.width: isConnected ? 1 : 0

                                MouseArea {
                                    id: devRowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: (devRect.isConnected || devRect.isConnecting || devRect.isPairing) ? Qt.ArrowCursor : Qt.PointingHandCursor
                                    onClicked: popup.onDeviceRowClick(devRect.modelData)
                                }

                                ColumnLayout {
                                    id: devRowContent
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 6

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Text {
                                            text: popup.deviceIcon(devRect.modelData)
                                            color: devRect.isConnected ? "#9ece6a" : ((devRect.isConnecting || devRect.isPairing) ? "#e0af68" : "#7aa2f7")
                                            font.family: "FiraCode Nerd Font"
                                            font.pixelSize: 15
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1

                                            Text {
                                                Layout.fillWidth: true
                                                text: devRect.modelData.name || devRect.modelData.deviceName || devRect.modelData.address
                                                color: "#c0caf5"
                                                font.pixelSize: 13
                                                font.bold: devRect.isConnected
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                text: {
                                                    if (devRect.isPairing)
                                                        return "Pairing…";
                                                    if (devRect.isConnecting)
                                                        return "Connecting…";
                                                    if (devRect.isDisconnecting)
                                                        return "Disconnecting…";
                                                    if (devRect.isConnected)
                                                        return "Connected";
                                                    if (devRect.isPaired)
                                                        return "Paired";
                                                    return "Available";
                                                }
                                                color: devRect.isConnected ? "#9ece6a" : ((devRect.isConnecting || devRect.isPairing) ? "#e0af68" : "#565f89")
                                                font.pixelSize: 11
                                            }
                                        }

                                        // Battery indicator
                                        RowLayout {
                                            visible: devRect.modelData.batteryAvailable
                                            spacing: 3

                                            Text {
                                                text: "󰁹"
                                                color: "#9ece6a"
                                                font.family: "FiraCode Nerd Font"
                                                font.pixelSize: 12
                                            }

                                            Text {
                                                text: popup.toPercent(devRect.modelData.battery) + "%"
                                                color: "#a9b1d6"
                                                font.pixelSize: 11
                                            }
                                        }
                                    }

                                    // Action buttons
                                    RowLayout {
                                        visible: devRect.isConnected || devRect.isPairing || (devRect.isPaired && devRowMouse.containsMouse)
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Item {
                                            Layout.fillWidth: true
                                        }

                                        Rectangle {
                                            visible: devRect.isPairing
                                            implicitWidth: cancelPairText.implicitWidth + 14
                                            height: 22
                                            radius: 4
                                            color: cancelPairMouse.containsMouse ? "#414868" : "#292e42"

                                            Text {
                                                id: cancelPairText
                                                anchors.centerIn: parent
                                                text: "Cancel"
                                                color: "#c0caf5"
                                                font.pixelSize: 11
                                            }

                                            MouseArea {
                                                id: cancelPairMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: devRect.modelData.cancelPair()
                                            }
                                        }

                                        Rectangle {
                                            visible: devRect.isPaired && !devRect.isPairing
                                            implicitWidth: forgetBtText.implicitWidth + 14
                                            height: 22
                                            radius: 4
                                            color: forgetBtMouse.containsMouse ? "#3b2333" : "#1a1b26"
                                            border.color: "#414868"
                                            border.width: 1

                                            Text {
                                                id: forgetBtText
                                                anchors.centerIn: parent
                                                text: "Forget"
                                                color: "#f7768e"
                                                font.pixelSize: 11
                                            }

                                            MouseArea {
                                                id: forgetBtMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: devRect.modelData.forget()
                                            }
                                        }

                                        Rectangle {
                                            visible: devRect.isConnected
                                            implicitWidth: disconnectBtText.implicitWidth + 14
                                            height: 22
                                            radius: 4
                                            color: disconnectBtMouse.containsMouse ? "#414868" : "#292e42"

                                            Text {
                                                id: disconnectBtText
                                                anchors.centerIn: parent
                                                text: "Disconnect"
                                                color: "#c0caf5"
                                                font.pixelSize: 11
                                            }

                                            MouseArea {
                                                id: disconnectBtMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: devRect.modelData.disconnect()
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
}
