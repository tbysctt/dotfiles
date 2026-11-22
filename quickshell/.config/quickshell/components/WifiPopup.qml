import Quickshell
import Quickshell.Networking
import QtQuick
import QtQuick.Layouts

PopupWindow {
    id: popup

    required property Item anchorItem
    property var wifiDevice: null

    property var passwordNetwork: null
    property var connectingNetwork: null
    property string errorMessage: ""
    property bool showPassword: false
    property double lastClosedMs: 0

    readonly property var sortedNetworks: {
        if (!wifiDevice || !Networking.wifiEnabled)
            return [];
        const raw = wifiDevice.networks.values;
        const byName = new Map();
        for (let i = 0; i < raw.length; i++) {
            const net = raw[i];
            if (!net || !net.name || net.name.length === 0)
                continue;
            const existing = byName.get(net.name);
            if (!existing) {
                byName.set(net.name, net);
            } else {
                const netActive = net.connected || net.state === ConnectionState.Connecting;
                const existingActive = existing.connected || existing.state === ConnectionState.Connecting;
                if (netActive && !existingActive) {
                    byName.set(net.name, net);
                } else if (!existingActive && net.signalStrength > existing.signalStrength) {
                    byName.set(net.name, net);
                }
            }
        }
        const list = Array.from(byName.values());
        list.sort((a, b) => {
            const aActive = (a.connected || a.state === ConnectionState.Connecting) ? 1 : 0;
            const bActive = (b.connected || b.state === ConnectionState.Connecting) ? 1 : 0;
            if (aActive !== bActive)
                return bActive - aActive;
            return b.signalStrength - a.signalStrength;
        });
        return list;
    }

    function toPercent(strength) {
        if (strength === undefined || strength === null || isNaN(strength))
            return 0;
        return Math.max(0, Math.min(100, Math.round(strength <= 1.0 ? strength * 100 : strength)));
    }

    function signalIcon(percent) {
        if (percent >= 75)
            return "󰤨";
        if (percent >= 50)
            return "󰤥";
        if (percent >= 25)
            return "󰤢";
        if (percent > 0)
            return "󰤟";
        return "󰤯";
    }

    function isSecured(net) {
        if (!net)
            return false;
        return net.security !== WifiSecurityType.Open && net.security !== WifiSecurityType.Owe && net.security !== WifiSecurityType.Unknown;
    }

    function isEnterprise(net) {
        if (!net)
            return false;
        return net.security === WifiSecurityType.Wpa2Eap || net.security === WifiSecurityType.WpaEap || net.security === WifiSecurityType.Wpa3SuiteB192;
    }

    function failReasonText(reason) {
        switch (reason) {
        case ConnectionFailReason.NoSecrets:
            return "Password required";
        case ConnectionFailReason.WifiAuthTimeout:
            return "Authentication failed or timed out";
        case ConnectionFailReason.WifiNetworkLost:
            return "Network out of range";
        case ConnectionFailReason.WifiClientDisconnected:
            return "Disconnected during handshake";
        case ConnectionFailReason.WifiClientFailed:
            return "Failed to connect to network";
        default:
            return ConnectionFailReason.toString(reason);
        }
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

    function triggerScan() {
        if (!wifiDevice || !Networking.wifiEnabled)
            return;
        wifiDevice.scannerEnabled = false;
        scanRestartTimer.restart();
    }

    function selectNetwork(net) {
        if (!net)
            return;
        errorMessage = "";
        if (net.connected || net.state === ConnectionState.Connecting)
            return;
        if (net.known || !isSecured(net)) {
            passwordNetwork = null;
            passwordInput.text = "";
            connectingNetwork = net;
            net.connect();
        } else if (isEnterprise(net)) {
            passwordNetwork = null;
            errorMessage = net.name + " uses Enterprise (802.1X) security — configure via nm-connection-editor.";
        } else {
            passwordNetwork = net;
            passwordInput.text = "";
            showPassword = false;
            passwordFocusTimer.restart();
        }
    }

    function submitPassword() {
        if (!passwordNetwork || passwordInput.text.length === 0)
            return;
        errorMessage = "";
        connectingNetwork = passwordNetwork;
        const psk = passwordInput.text;
        passwordNetwork.connectWithPsk(psk);
        passwordInput.text = "";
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
            if (wifiDevice && Networking.wifiEnabled)
                wifiDevice.scannerEnabled = true;
            keyHandler.forceActiveFocus();
        } else {
            lastClosedMs = Date.now();
            if (wifiDevice)
                wifiDevice.scannerEnabled = false;
            passwordNetwork = null;
            passwordInput.text = "";
            showPassword = false;
            errorMessage = "";
        }
    }

    Connections {
        target: Networking
        function onWifiEnabledChanged() {
            if (popup.wifiDevice)
                popup.wifiDevice.scannerEnabled = popup.visible && Networking.wifiEnabled;
            if (!Networking.wifiEnabled) {
                popup.passwordNetwork = null;
                passwordInput.text = "";
                popup.errorMessage = "";
            }
        }
    }

    Connections {
        target: popup.connectingNetwork
        function onConnectionFailed(reason) {
            popup.errorMessage = popup.failReasonText(reason);
            if (reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout) {
                if (popup.connectingNetwork && !popup.isEnterprise(popup.connectingNetwork)) {
                    popup.passwordNetwork = popup.connectingNetwork;
                    passwordFocusTimer.restart();
                }
            }
        }
        function onConnectedChanged() {
            if (popup.connectingNetwork && popup.connectingNetwork.connected) {
                popup.passwordNetwork = null;
                passwordInput.text = "";
                popup.errorMessage = "";
                popup.connectingNetwork = null;
            }
        }
    }

    Timer {
        id: scanRestartTimer
        interval: 80
        repeat: false
        onTriggered: {
            if (popup.visible && popup.wifiDevice && Networking.wifiEnabled)
                popup.wifiDevice.scannerEnabled = true;
        }
    }

    Timer {
        id: passwordFocusTimer
        interval: 30
        repeat: false
        onTriggered: passwordInput.forceActiveFocus()
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: 8
        color: "#1a1b26"
        border.color: "#292e42"
        border.width: 1

        FocusScope {
            id: keyHandler
            anchors.fill: parent
            focus: true

            Keys.onEscapePressed: {
                if (popup.passwordNetwork) {
                    popup.passwordNetwork = null;
                    passwordInput.text = "";
                    popup.errorMessage = "";
                } else {
                    popup.visible = false;
                }
            }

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
                        text: "󰤨"
                        color: Networking.wifiEnabled ? "#7aa2f7" : "#565f89"
                        font.family: "FiraCode Nerd Font"
                        font.pixelSize: 16
                    }

                    Text {
                        text: "Wi-Fi"
                        color: "#c0caf5"
                        font.pixelSize: 14
                        font.bold: true
                    }

                    Text {
                        visible: popup.wifiDevice !== null
                        text: popup.wifiDevice ? popup.wifiDevice.name : ""
                        color: "#565f89"
                        font.pixelSize: 11
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Refresh button
                    Rectangle {
                        visible: popup.wifiDevice !== null && Networking.wifiEnabled
                        width: 26
                        height: 26
                        radius: 4
                        color: refreshMouse.containsMouse ? "#292e42" : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "󰑐"
                            color: "#c0caf5"
                            font.family: "FiraCode Nerd Font"
                            font.pixelSize: 15
                        }

                        MouseArea {
                            id: refreshMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: popup.triggerScan()
                        }
                    }

                    // Wi-Fi toggle switch
                    Rectangle {
                        width: 38
                        height: 20
                        radius: 10
                        opacity: Networking.wifiHardwareEnabled ? 1.0 : 0.4
                        color: Networking.wifiEnabled ? "#7aa2f7" : "#292e42"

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
                            x: Networking.wifiEnabled ? parent.width - width - 3 : 3
                            color: Networking.wifiEnabled ? "#1a1b26" : "#565f89"

                            Behavior on x {
                                NumberAnimation {
                                    duration: 150
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: Networking.wifiHardwareEnabled
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                        }
                    }
                }

                // Divider
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: "#292e42"
                }

                // Error banner
                Rectangle {
                    visible: popup.errorMessage.length > 0
                    Layout.fillWidth: true
                    implicitHeight: errorRow.implicitHeight + 12
                    radius: 6
                    color: "#2f1e2e"
                    border.color: "#f7768e"
                    border.width: 1

                    RowLayout {
                        id: errorRow
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 6

                        Text {
                            Layout.fillWidth: true
                            text: popup.errorMessage
                            color: "#f7768e"
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }

                        Text {
                            text: "󰅖"
                            color: "#f7768e"
                            font.family: "FiraCode Nerd Font"
                            font.pixelSize: 13

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: popup.errorMessage = ""
                            }
                        }
                    }
                }

                // Inline Password Prompt
                Rectangle {
                    visible: popup.passwordNetwork !== null
                    Layout.fillWidth: true
                    implicitHeight: passwordCol.implicitHeight + 16
                    radius: 6
                    color: "#24283b"
                    border.color: "#7aa2f7"
                    border.width: 1

                    ColumnLayout {
                        id: passwordCol
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: popup.passwordNetwork ? ("Password for " + popup.passwordNetwork.name) : ""
                            color: "#c0caf5"
                            font.pixelSize: 12
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 30
                            radius: 4
                            color: "#1a1b26"
                            border.color: passwordInput.activeFocus ? "#7aa2f7" : "#414868"
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 6

                                TextInput {
                                    id: passwordInput
                                    Layout.fillWidth: true
                                    color: "#c0caf5"
                                    selectionColor: "#7aa2f7"
                                    selectedTextColor: "#1a1b26"
                                    font.pixelSize: 12
                                    echoMode: popup.showPassword ? TextInput.Normal : TextInput.Password
                                    clip: true
                                    onAccepted: popup.submitPassword()

                                    Text {
                                        anchors.fill: parent
                                        verticalAlignment: Text.AlignVCenter
                                        text: "Enter Wi-Fi password"
                                        color: "#565f89"
                                        font.pixelSize: 12
                                        visible: passwordInput.text.length === 0
                                    }
                                }

                                Text {
                                    text: popup.showPassword ? "Hide" : "Show"
                                    color: "#7aa2f7"
                                    font.pixelSize: 11

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: popup.showPassword = !popup.showPassword
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Item {
                                Layout.fillWidth: true
                            }

                            Rectangle {
                                implicitWidth: cancelText.implicitWidth + 16
                                height: 24
                                radius: 4
                                color: cancelMouse.containsMouse ? "#292e42" : "transparent"

                                Text {
                                    id: cancelText
                                    anchors.centerIn: parent
                                    text: "Cancel"
                                    color: "#a9b1d6"
                                    font.pixelSize: 12
                                }

                                MouseArea {
                                    id: cancelMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        popup.passwordNetwork = null;
                                        passwordInput.text = "";
                                        popup.errorMessage = "";
                                    }
                                }
                            }

                            Rectangle {
                                implicitWidth: connectBtnText.implicitWidth + 16
                                height: 24
                                radius: 4
                                opacity: passwordInput.text.length > 0 ? 1.0 : 0.45
                                color: connectBtnMouse.containsMouse ? "#89b4fa" : "#7aa2f7"

                                Text {
                                    id: connectBtnText
                                    anchors.centerIn: parent
                                    text: "Connect"
                                    color: "#1a1b26"
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                MouseArea {
                                    id: connectBtnMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: passwordInput.text.length > 0
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: popup.submitPassword()
                                }
                            }
                        }
                    }
                }

                // Empty / Off state
                Text {
                    visible: !popup.wifiDevice || !Networking.wifiEnabled || popup.sortedNetworks.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: 12
                    Layout.bottomMargin: 12
                    horizontalAlignment: Text.AlignHCenter
                    color: "#565f89"
                    font.pixelSize: 12
                    text: {
                        if (!popup.wifiDevice)
                            return "No Wi-Fi adapter detected";
                        if (!Networking.wifiEnabled)
                            return Networking.wifiHardwareEnabled ? "Wi-Fi is turned off" : "Wi-Fi disabled by hardware switch";
                        return "Scanning for networks…";
                    }
                }

                // Network list
                Flickable {
                    id: networkListFlickable
                    visible: popup.wifiDevice !== null && Networking.wifiEnabled && popup.sortedNetworks.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(networkListCol.implicitHeight, 290)
                    contentWidth: width
                    contentHeight: networkListCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: networkListCol
                        width: networkListFlickable.width
                        spacing: 4

                        Repeater {
                            model: popup.sortedNetworks

                            delegate: Rectangle {
                                id: rowRect
                                required property var modelData

                                readonly property int strength: popup.toPercent(modelData.signalStrength)
                                readonly property bool isActive: modelData.connected
                                readonly property bool isConnecting: modelData.state === ConnectionState.Connecting
                                readonly property bool isDisconnecting: modelData.state === ConnectionState.Disconnecting
                                readonly property bool isPasswordTarget: popup.passwordNetwork === modelData

                                Layout.fillWidth: true
                                implicitHeight: rowContent.implicitHeight + 12
                                radius: 6
                                color: isActive ? "#24283b" : (isPasswordTarget ? "#24283b" : (rowMouse.containsMouse ? "#292e42" : "transparent"))
                                border.color: isActive ? "#7aa2f7" : "transparent"
                                border.width: isActive ? 1 : 0

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: (rowRect.isActive || rowRect.isConnecting) ? Qt.ArrowCursor : Qt.PointingHandCursor
                                    onClicked: popup.selectNetwork(rowRect.modelData)
                                }

                                ColumnLayout {
                                    id: rowContent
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
                                            text: popup.signalIcon(rowRect.strength)
                                            color: rowRect.isActive ? "#9ece6a" : (rowRect.isConnecting ? "#e0af68" : "#7aa2f7")
                                            font.family: "FiraCode Nerd Font"
                                            font.pixelSize: 15
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1

                                            Text {
                                                Layout.fillWidth: true
                                                text: rowRect.modelData.name
                                                color: "#c0caf5"
                                                font.pixelSize: 13
                                                font.bold: rowRect.isActive
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                visible: text.length > 0
                                                text: {
                                                    if (rowRect.isConnecting)
                                                        return "Connecting…";
                                                    if (rowRect.isDisconnecting)
                                                        return "Disconnecting…";
                                                    if (rowRect.isActive)
                                                        return "Connected";
                                                    if (rowRect.modelData.known)
                                                        return "Saved";
                                                    return "";
                                                }
                                                color: rowRect.isActive ? "#9ece6a" : (rowRect.isConnecting ? "#e0af68" : "#565f89")
                                                font.pixelSize: 11
                                            }
                                        }

                                        Text {
                                            visible: popup.isSecured(rowRect.modelData)
                                            text: "󰌾"
                                            color: "#565f89"
                                            font.family: "FiraCode Nerd Font"
                                            font.pixelSize: 12
                                        }

                                        Text {
                                            text: rowRect.strength + "%"
                                            color: "#a9b1d6"
                                            font.pixelSize: 11
                                        }
                                    }

                                    // Action buttons for active or known-hovered networks
                                    RowLayout {
                                        visible: rowRect.isActive
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Item {
                                            Layout.fillWidth: true
                                        }

                                        Rectangle {
                                            visible: rowRect.modelData.known
                                            implicitWidth: forgetText.implicitWidth + 14
                                            height: 22
                                            radius: 4
                                            color: forgetMouse.containsMouse ? "#3b2333" : "#1a1b26"
                                            border.color: "#414868"
                                            border.width: 1

                                            Text {
                                                id: forgetText
                                                anchors.centerIn: parent
                                                text: "Forget"
                                                color: "#f7768e"
                                                font.pixelSize: 11
                                            }

                                            MouseArea {
                                                id: forgetMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: rowRect.modelData.forget()
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: disconnectText.implicitWidth + 14
                                            height: 22
                                            radius: 4
                                            color: disconnectMouse.containsMouse ? "#414868" : "#292e42"

                                            Text {
                                                id: disconnectText
                                                anchors.centerIn: parent
                                                text: "Disconnect"
                                                color: "#c0caf5"
                                                font.pixelSize: 11
                                            }

                                            MouseArea {
                                                id: disconnectMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: rowRect.modelData.disconnect()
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
