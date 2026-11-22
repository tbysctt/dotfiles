import Quickshell.Services.Notifications
import Quickshell.Widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: card

    required property var entry
    required property var host
    property int cardWidth: 320
    property bool autoExpire: false

    width: cardWidth
    height: cardLayout.implicitHeight + 20
    radius: 10
    color: entry.dismissed ? "#16161e" : "#1a1b26"
    opacity: entry.dismissed ? 0.75 : 1
    border.color: host.urgencyColor(entry)
    border.width: entry.urgency === NotificationUrgency.Critical ? 2 : 1

    property int expireMs: autoExpire && entry.live ? host.expireAfterMs(entry.live) : 0
    property string iconSource: host.iconForEntry(entry)
    property var actions: entry.live ? entry.live.actions : []

    Timer {
        running: card.expireMs > 0 && !entry.dismissed
        interval: card.expireMs
        onTriggered: host.dismissNotification(entry, true)
    }

    RowLayout {
        id: cardLayout

        anchors.fill: parent
        anchors.margins: 10
        spacing: 10

        IconImage {
            implicitSize: 32
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            source: card.iconSource
            visible: card.iconSource.length > 0
        }

        Rectangle {
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            radius: 6
            color: "#292e42"
            visible: card.iconSource.length === 0

            Text {
                anchors.centerIn: parent
                text: {
                    const label = entry.appName || entry.summary || "?"
                    return label.length > 0 ? label.charAt(0).toUpperCase() : "?"
                }
                color: "#7aa2f7"
                font.pixelSize: 14
                font.bold: true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                Layout.fillWidth: true
                text: entry.appName || "Notification"
                color: "#565f89"
                font.pixelSize: 11
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: entry.summary || ""
                color: "#c0caf5"
                font.pixelSize: 13
                font.bold: true
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                visible: text.length > 0
            }

            Text {
                Layout.fillWidth: true
                text: entry.body || ""
                color: "#a9b1d6"
                font.pixelSize: 12
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                maximumLineCount: 6
                elide: Text.ElideRight
                visible: text.length > 0
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                visible: !entry.dismissed && actions && actions.length > 0

                Repeater {
                    model: card.actions
                    delegate: Rectangle {
                        required property var modelData

                        height: 26
                        radius: 6
                        color: actionMouse.containsMouse ? "#292e42" : "#24283b"
                        implicitWidth: actionLabel.implicitWidth + 16

                        Text {
                            id: actionLabel
                            anchors.centerIn: parent
                            text: modelData.text
                            color: "#c0caf5"
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: actionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                modelData.invoke()
                                host.dismissNotification(entry, true)
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 24
            Layout.preferredHeight: 24
            radius: 4
            color: dismissMouse.containsMouse ? "#292e42" : "transparent"

            Text {
                anchors.centerIn: parent
                text: "×"
                color: dismissMouse.containsMouse ? "#c0caf5" : "#565f89"
                font.pixelSize: 16
            }

            MouseArea {
                id: dismissMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: host.dismissNotification(entry, true)
            }
        }
    }
}