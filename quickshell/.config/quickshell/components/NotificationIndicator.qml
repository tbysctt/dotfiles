import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    required property var host

    readonly property int activeCount: host.activeCount

    implicitWidth: contentRow.implicitWidth + 16
    implicitHeight: 24
    radius: 4
    color: historyPopup.visible ? "#292e42" : (hoverArea.containsMouse ? "#24283b" : "transparent")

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
            text: "󰂚"
            color: activeCount > 0 ? "#7aa2f7" : "#565f89"
            font.family: "FiraCode Nerd Font"
            font.pixelSize: 15
            verticalAlignment: Text.AlignVCenter
        }

        Text {
            text: activeCount > 0 ? String(activeCount) : ""
            color: "#c0caf5"
            font.pixelSize: 12
            font.bold: true
            verticalAlignment: Text.AlignVCenter
            visible: activeCount > 0
        }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: historyPopup.toggle()
    }

    NotificationPopup {
        id: historyPopup
        host: root.host
        anchorItem: root
    }
}