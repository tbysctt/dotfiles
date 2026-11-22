import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

PopupWindow {
    id: popup

    required property var host
    required property Item anchorItem
    property double lastClosedMs: 0

    function toggle() {
        if (visible) {
            visible = false
        } else {
            if (Date.now() - lastClosedMs < 200)
                return
            anchor.updateAnchor()
            visible = true
        }
    }

    visible: false
    color: "transparent"
    grabFocus: true
    implicitWidth: 360
    implicitHeight: Math.min(panelLayout.implicitHeight + 24, 520)

    anchor {
        item: popup.anchorItem
        edges: Edges.Bottom | Edges.Right
        gravity: Edges.Bottom | Edges.Left
        margins.top: 6
        adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip
    }

    onVisibleChanged: {
        if (visible)
            anchor.updateAnchor()
        else
            lastClosedMs = Date.now()
    }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: "#1a1b26"
        border.color: "#3b4261"
        border.width: 1

        FocusScope {
            anchors.fill: parent
            focus: visible
            Keys.onEscapePressed: popup.visible = false

            ColumnLayout {
                id: panelLayout
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: "Notifications"
                        color: "#7aa2f7"
                        font.pixelSize: 14
                        font.bold: true
                    }

                    Text {
                        text: host.activeCount > 0 ? host.activeCount + " active" : ""
                        color: "#565f89"
                        font.pixelSize: 11
                        visible: text.length > 0
                    }

                    Rectangle {
                        height: 28
                        radius: 6
                        color: clearMouse.containsMouse ? "#292e42" : "#24283b"
                        implicitWidth: clearLabel.implicitWidth + 16
                        visible: host.history.length > 0

                        Text {
                            id: clearLabel
                            anchors.centerIn: parent
                            text: "Clear all"
                            color: "#c0caf5"
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: host.clearHistory()
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: host.history.length === 0
                        ? "No notifications yet."
                        : ""
                    color: "#565f89"
                    font.pixelSize: 12
                    horizontalAlignment: Text.AlignHCenter
                    visible: host.history.length === 0
                    padding: 20
                }

                ListView {
                    id: historyList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    visible: host.history.length > 0
                    model: host.history
                    implicitHeight: Math.min(contentHeight, 440)

                    delegate: NotificationCard {
                        required property var modelData

                        width: ListView.view.width
                        cardWidth: width
                        entry: modelData
                        host: popup.host
                        autoExpire: false
                    }

                    ScrollBar.vertical: ScrollBar {
                        active: historyList.contentHeight > historyList.height
                    }
                }
            }
        }
    }
}