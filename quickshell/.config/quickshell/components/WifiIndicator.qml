import Quickshell.Networking
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    readonly property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var networks: wifiDevice ? wifiDevice.networks.values : []
    readonly property var activeNetwork: networks.find(n => n.connected) ?? networks.find(n => n.state === ConnectionState.Connecting) ?? null

    readonly property bool isConnecting: activeNetwork !== null && activeNetwork.state === ConnectionState.Connecting
    readonly property bool isConnected: activeNetwork !== null && activeNetwork.connected
    readonly property int signalPercent: activeNetwork ? toPercent(activeNetwork.signalStrength) : 0

    function toPercent(strength) {
        if (strength === undefined || strength === null || isNaN(strength))
            return 0;
        return Math.max(0, Math.min(100, Math.round(strength <= 1.0 ? strength * 100 : strength)));
    }

    function signalIcon(percent, enabled, connected, connecting) {
        if (!wifiDevice || !enabled)
            return "󰤭";
        if (!connected && !connecting)
            return "󰤯";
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

    function iconColor() {
        if (!wifiDevice || !Networking.wifiEnabled)
            return "#565f89";
        if (isConnecting)
            return "#e0af68";
        if (!isConnected)
            return "#565f89";
        if (signalPercent < 25)
            return "#f7768e";
        if (signalPercent < 50)
            return "#e0af68";
        return "#7aa2f7";
    }

    function statusLabel() {
        if (!wifiDevice)
            return "No Wi-Fi";
        if (!Networking.wifiEnabled)
            return "Off";
        if (isConnecting)
            return activeNetwork.name + " …";
        if (isConnected)
            return activeNetwork.name + " " + signalPercent + "%";
        return "Disconnected";
    }

    implicitWidth: contentRow.implicitWidth + 16
    implicitHeight: 24
    radius: 4
    color: wifiPopup.visible ? "#292e42" : (hoverArea.containsMouse ? "#24283b" : "transparent")

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: 6

        Text {
            text: root.signalIcon(root.signalPercent, Networking.wifiEnabled, root.isConnected, root.isConnecting)
            color: root.iconColor()
            font.family: "FiraCode Nerd Font"
            font.pixelSize: 15
            verticalAlignment: Text.AlignVCenter
        }

        Text {
            text: root.statusLabel()
            color: (root.wifiDevice && Networking.wifiEnabled && (root.isConnected || root.isConnecting)) ? "#c0caf5" : "#565f89"
            font.pixelSize: 13
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            Layout.maximumWidth: 180
        }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: wifiPopup.toggle()
    }

    WifiPopup {
        id: wifiPopup
        anchorItem: root
        wifiDevice: root.wifiDevice
    }
}
