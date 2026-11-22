import QtQuick

Item {
    id: root

    property real value: 0.0
    property real maxValue: 1.0
    property bool muted: false
    property color accentColor: "#7aa2f7"

    signal moved(real newValue)

    readonly property real ratio: maxValue > 0 ? Math.max(0, Math.min(1, value / maxValue)) : 0

    implicitHeight: 20
    implicitWidth: 160

    Rectangle {
        id: track
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: 6
        radius: 3
        color: "#292e42"

        Rectangle {
            width: parent.width * root.ratio
            height: parent.height
            radius: parent.radius
            color: root.muted ? "#565f89" : root.accentColor
        }
    }

    Rectangle {
        id: handle
        width: 14
        height: 14
        radius: 7
        anchors.verticalCenter: track.verticalCenter
        x: Math.max(0, Math.min(root.width - width, root.ratio * root.width - width / 2))
        color: root.muted ? "#565f89" : "#c0caf5"
        border.color: root.muted ? "#414868" : root.accentColor
        border.width: 2
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor

        function updateFromX(mouseX) {
            const clamped = Math.max(0, Math.min(1, mouseX / Math.max(1, width)));
            root.moved(clamped * root.maxValue);
        }

        onPressed: mouse => updateFromX(mouse.x)
        onPositionChanged: mouse => {
            if (pressed)
                updateFromX(mouse.x);
        }
    }
}
