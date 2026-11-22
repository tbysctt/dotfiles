import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "components"

Scope {
    Notifications {
        id: notifications
    }

    ApplicationLauncher {
        id: applicationLauncher
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            applicationLauncher.toggle();
        }
    }

    PanelWindow {
        id: root

        anchors.top: true
        anchors.left: true
        anchors.right: true
        implicitHeight: 32
        color: "#1a1b26"

        property string focusedApplicationName: ""

        function resolveApplicationName(windowClass) {
            if (!windowClass)
                return "";
            const entry = DesktopEntries.heuristicLookup(windowClass);
            return entry?.name ? entry.name : windowClass;
        }

        function updateFocusedApplicationFromToplevel() {
            const toplevel = Hyprland.activeToplevel;
            if (!toplevel)
                return updateFocusedApplicationFromClass("");

            const ipc = toplevel.lastIpcObject ?? {};
            const windowClass = ipc["class"] || ipc["initialClass"] || "";
            if (windowClass)
                return updateFocusedApplicationFromClass(windowClass);

            const appId = toplevel.wayland?.appId ?? "";
            if (appId)
                return updateFocusedApplicationFromClass(appId);
        }

        function updateFocusedApplicationFromClass(windowClass) {
            focusedApplicationName = resolveApplicationName(windowClass);
        }

        Connections {
            target: Hyprland

            function onActiveToplevelChanged() {
                Hyprland.refreshToplevels();
                root.updateFocusedApplicationFromToplevel();
            }

            function onRawEvent(event) {
                if (event.name === "activewindow") {
                    const comma = event.data.indexOf(",");
                    const windowClass = comma >= 0 ? event.data.slice(0, comma) : event.data;
                    root.updateFocusedApplicationFromClass(windowClass);
                    return;
                }

                if (event.name === "activewindowv2" || event.name === "openwindow" || event.name === "closewindow" || event.name === "windowtitlev2") {
                    Hyprland.refreshToplevels();
                }
            }
        }

        Connections {
            target: Hyprland.activeToplevel

            function onLastIpcObjectChanged() {
                root.updateFocusedApplicationFromToplevel();
            }
        }

        Component.onCompleted: {
            Hyprland.refreshToplevels();
            root.updateFocusedApplicationFromToplevel();
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 8

            Text {
                Layout.maximumWidth: 220
                color: "#c0caf5"
                font.pixelSize: 13
                font.bold: true
                elide: Text.ElideRight
                text: root.focusedApplicationName
                visible: text.length > 0
            }

            // Hyprland Workspaces (1–9)
            Repeater {
                model: 9
                Rectangle {
                    property int wsId: index + 1
                    property var ws: Hyprland.workspaces.values.find(w => w.id === wsId)
                    property bool isFocused: Hyprland.focusedWorkspace?.id === wsId

                    width: 24
                    height: 24
                    radius: 4
                    color: isFocused ? "#7aa2f7" : (ws ? "#292e42" : "transparent")

                    Text {
                        anchors.centerIn: parent
                        text: wsId
                        color: isFocused ? "#1a1b26" : (ws ? "#c0caf5" : "#565f89")
                        font.bold: isFocused
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (Hyprland.usingLua)
                                Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsId + " })");
                            else
                                Hyprland.dispatch("workspace " + wsId);
                        }
                    }
                }
            }

            // Spacer
            Item {
                Layout.fillWidth: true
            }

            // System Indicators
            RowLayout {
                spacing: 4

                VolumeIndicator {}
                MicIndicator {}
                BluetoothIndicator {}
                WifiIndicator {}
                NotificationIndicator {
                    host: notifications
                }
            }

            Rectangle {
                width: 1
                height: 14
                color: "#292e42"
            }

            // Clock
            Text {
                id: clockText
                color: "#c0caf5"
                font.pixelSize: 13
                text: Qt.formatDateTime(new Date(), "ddd dd MMM  hh:mm")

                Timer {
                    interval: 1000
                    running: true
                    repeat: true
                    onTriggered: clockText.text = Qt.formatDateTime(new Date(), "ddd dd MMM  hh:mm")
                }
            }
        }
    }
}
