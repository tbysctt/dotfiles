import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool isEnabled: adapter !== null && adapter.enabled
    readonly property var connectedDevices: {
        if (!adapter || !adapter.enabled)
            return [];
        const list = [];
        const devs = adapter.devices.values;
        for (let i = 0; i < devs.length; i++) {
            const d = devs[i];
            if (d && d.connected)
                list.push(d);
        }
        return list;
    }

    function toPercent(bat) {
        if (bat === undefined || bat === null || isNaN(bat))
            return 0;
        return Math.max(0, Math.min(100, Math.round(bat <= 1.0 ? bat * 100 : bat)));
    }

    function btIcon() {
        if (!isEnabled)
            return "󰂲";
        if (connectedDevices.length > 0)
            return "󰂱";
        return "󰂯";
    }

    function statusLabel() {
        if (!adapter)
            return "No BT";
        if (!adapter.enabled)
            return "Off";
        if (connectedDevices.length === 0)
            return "";
        if (connectedDevices.length === 1) {
            const d = connectedDevices[0];
            const name = d.name || d.deviceName || d.address;
            return d.batteryAvailable ? (name + " " + toPercent(d.battery) + "%") : name;
        }
        return connectedDevices.length.toString();
    }

    implicitWidth: contentRow.implicitWidth + 16
    implicitHeight: 24
    radius: 4
    color: btPopup.visible ? "#292e42" : (hoverArea.containsMouse ? "#24283b" : "transparent")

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
            text: root.btIcon()
            color: !root.isEnabled ? "#565f89" : (root.connectedDevices.length > 0 ? "#7aa2f7" : "#a9b1d6")
            font.family: "FiraCode Nerd Font"
            font.pixelSize: 15
            verticalAlignment: Text.AlignVCenter
        }

        Text {
            visible: text.length > 0
            text: root.statusLabel()
            color: root.isEnabled ? "#c0caf5" : "#565f89"
            font.pixelSize: 13
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            Layout.maximumWidth: 160
        }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btPopup.toggle()
    }

    BluetoothPopup {
        id: btPopup
        anchorItem: root
        adapter: root.adapter
    }
}
