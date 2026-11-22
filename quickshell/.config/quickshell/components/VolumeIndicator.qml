import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool isReady: sink !== null && sink.ready && sink.audio !== null
    readonly property bool isMuted: isReady ? sink.audio.muted : true
    readonly property int volumePercent: isReady && !isNaN(sink.audio.volume) ? Math.round(sink.audio.volume * 100) : 0

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    function volumeIcon() {
        if (!isReady || isMuted || volumePercent === 0)
            return "󰝟";
        if (volumePercent < 34)
            return "󰕿";
        if (volumePercent < 67)
            return "󰖀";
        return "󰕾";
    }

    function adjustVolume(delta) {
        if (!isReady)
            return;
        const cur = isNaN(sink.audio.volume) ? 0 : sink.audio.volume;
        sink.audio.volume = Math.max(0.0, Math.min(1.0, cur + delta));
        if (sink.audio.muted && delta > 0)
            sink.audio.muted = false;
    }

    implicitWidth: contentRow.implicitWidth + 16
    implicitHeight: 24
    radius: 4
    color: volumePopup.visible ? "#292e42" : (hoverArea.containsMouse ? "#24283b" : "transparent")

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
            text: root.volumeIcon()
            color: (!root.isReady || root.isMuted) ? "#f7768e" : "#7aa2f7"
            font.family: "FiraCode Nerd Font"
            font.pixelSize: 15
            verticalAlignment: Text.AlignVCenter
        }

        Text {
            text: !root.isReady ? "N/A" : (root.isMuted ? "Muted" : (root.volumePercent + "%"))
            color: (!root.isReady || root.isMuted) ? "#565f89" : "#c0caf5"
            font.pixelSize: 13
            verticalAlignment: Text.AlignVCenter
        }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) {
                volumePopup.toggle();
            } else if (root.isReady) {
                root.sink.audio.muted = !root.sink.audio.muted;
            }
        }
        onWheel: wheel => {
            if (wheel.angleDelta.y > 0)
                root.adjustVolume(0.05);
            else if (wheel.angleDelta.y < 0)
                root.adjustVolume(-0.05);
        }
    }

    VolumePopup {
        id: volumePopup
        anchorItem: root
    }
}
