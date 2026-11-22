import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool isReady: source !== null && source.ready && source.audio !== null
    readonly property bool isMuted: isReady ? source.audio.muted : true
    readonly property int volumePercent: isReady && !isNaN(source.audio.volume) ? Math.round(source.audio.volume * 100) : 0

    PwObjectTracker {
        objects: root.source ? [root.source] : []
    }

    function adjustVolume(delta) {
        if (!isReady)
            return;
        const cur = isNaN(source.audio.volume) ? 0 : source.audio.volume;
        source.audio.volume = Math.max(0.0, Math.min(1.0, cur + delta));
        if (source.audio.muted && delta > 0)
            source.audio.muted = false;
    }

    implicitWidth: contentRow.implicitWidth + 16
    implicitHeight: 24
    radius: 4
    color: micPopup.visible ? "#292e42" : (hoverArea.containsMouse ? "#24283b" : "transparent")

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
            text: (!root.isReady || root.isMuted) ? "󰍭" : "󰍬"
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
                micPopup.toggle();
            } else if (root.isReady) {
                root.source.audio.muted = !root.source.audio.muted;
            }
        }
        onWheel: wheel => {
            if (wheel.angleDelta.y > 0)
                root.adjustVolume(0.05);
            else if (wheel.angleDelta.y < 0)
                root.adjustVolume(-0.05);
        }
    }

    MicPopup {
        id: micPopup
        anchorItem: root
    }
}
