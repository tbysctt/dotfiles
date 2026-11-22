import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

PanelWindow {
    id: launcher

    property string query: ""
    property int selectedIndex: 0
    property double lastClosedMs: 0
    property var targetScreen: null

    visible: false
    color: "transparent"
    aboveWindows: true
    focusable: visible
    exclusiveZone: 0

    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.layer: WlrLayer.Overlay

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    screen: targetScreen

    function screenForFocusedMonitor() {
        const monitor = Hyprland.focusedMonitor;
        if (!monitor)
            return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;

        for (let i = 0; i < Quickshell.screens.length; i++) {
            const scr = Quickshell.screens[i];
            if (scr.name === monitor.name)
                return scr;
        }
        for (let k = 0; k < Quickshell.screens.length; k++) {
            const scr = Quickshell.screens[k];
            if (scr.x === monitor.x && scr.y === monitor.y && scr.width === monitor.width)
                return scr;
        }
        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
    }

    function closeLauncher() {
        visible = false;
        query = "";
        selectedIndex = 0;
        lastClosedMs = Date.now();
    }

    function openLauncher() {
        if (Date.now() - lastClosedMs < 200)
            return;
        targetScreen = screenForFocusedMonitor();
        if (!targetScreen)
            return;
        query = "";
        selectedIndex = 0;
        visible = true;
        Qt.callLater(() => searchField.forceActiveFocus());
    }

    function toggle() {
        if (visible)
            closeLauncher();
        else
            openLauncher();
    }

    function dispatchFocusWindow(address) {
        const addr = address.startsWith("0x") ? address : ("0x" + address);
        if (Hyprland.usingLua)
            Hyprland.dispatch('hl.dsp.focus({ window = "address:' + addr + '" })');
        else
            Hyprland.dispatch("focuswindow address:" + addr);
    }

    function entryClassHints(entry) {
        const hints = [];
        const add = value => {
            if (value && hints.indexOf(value) < 0)
                hints.push(value);
        };

        if (entry.startupClass)
            add(entry.startupClass.toLowerCase());

        if (entry.id) {
            const id = entry.id.toLowerCase();
            add(id);
            add(id.replace(/\.desktop$/, ""));
        }

        return hints;
    }

    function toplevelClassList(toplevel) {
        const classes = [];
        const add = value => {
            if (!value)
                return;
            const lower = String(value).toLowerCase();
            if (classes.indexOf(lower) < 0)
                classes.push(lower);
        };

        const ipc = toplevel.lastIpcObject ?? {};
        add(ipc["class"]);
        add(ipc["initialClass"]);
        add(toplevel.wayland?.appId);
        return classes;
    }

    function classesMatchEntry(classes, entry) {
        const hints = entryClassHints(entry);
        for (let c = 0; c < classes.length; c++) {
            const cls = classes[c];
            for (let h = 0; h < hints.length; h++) {
                const hint = hints[h];
                if (cls === hint || cls.includes(hint) || hint.includes(cls))
                    return true;
            }
            const lookup = DesktopEntries.heuristicLookup(classes[c]);
            if (lookup && lookup.id === entry.id)
                return true;
        }
        return false;
    }

    function existingToplevelForEntry(entry) {
        Hyprland.refreshToplevels();
        const toplevels = Hyprland.toplevels.values;
        let fallback = null;

        for (let i = 0; i < toplevels.length; i++) {
            const toplevel = toplevels[i];
            if (!toplevel)
                continue;
            if (!classesMatchEntry(toplevelClassList(toplevel), entry))
                continue;
            if (toplevel.activated)
                return toplevel;
            if (!fallback)
                fallback = toplevel;
        }
        return fallback;
    }

    function launchEntry(entry) {
        if (!entry)
            return;
        const existing = existingToplevelForEntry(entry);
        if (existing && existing.address) {
            dispatchFocusWindow(existing.address);
            closeLauncher();
            return;
        }

        entry.execute();
        closeLauncher();
    }

    function fieldMatchScore(text, term) {
        if (!text)
            return 0;
        const value = text.toLowerCase();
        if (!value.includes(term))
            return 0;
        if (value === term)
            return 1000;
        if (value.startsWith(term))
            return 800;
        const words = value.split(/\s+/);
        for (let i = 0; i < words.length; i++) {
            if (words[i].startsWith(term))
                return 700;
        }
        return 600;
    }

    function matchScore(entry, term) {
        const idStem = (entry.id || "").toLowerCase().replace(/\.desktop$/, "");
        let keywords = "";
        if (entry.keywords) {
            for (let k = 0; k < entry.keywords.length; k++)
                keywords += " " + entry.keywords[k];
        }

        let best = 0;
        best = Math.max(best, fieldMatchScore(entry.name, term));
        best = Math.max(best, Math.floor(fieldMatchScore(entry.genericName, term) * 0.55));
        best = Math.max(best, Math.floor(fieldMatchScore(idStem, term) * 0.5));
        best = Math.max(best, Math.floor(fieldMatchScore(keywords.trim(), term) * 0.35));
        best = Math.max(best, Math.floor(fieldMatchScore(entry.comment, term) * 0.15));
        return best;
    }

    readonly property var filteredApps: {
        const _refresh = DesktopEntries.applications;
        const all = [];
        for (let i = 0; i < DesktopEntries.applications.values.length; i++) {
            const entry = DesktopEntries.applications.values[i];
            if (entry && entry.execString && entry.execString.length > 0)
                all.push(entry);
        }
        all.sort((a, b) => a.name.localeCompare(b.name, undefined, {
                sensitivity: "base"
            }));

        const term = query.trim().toLowerCase();
        if (term.length === 0)
            return all.slice(0, 80);

        const matches = [];
        for (let j = 0; j < all.length; j++) {
            const app = all[j];
            const score = matchScore(app, term);
            if (score > 0)
                matches.push({
                    entry: app,
                    score: score
                });
        }
        matches.sort((a, b) => {
            if (b.score !== a.score)
                return b.score - a.score;
            return a.entry.name.localeCompare(b.entry.name, undefined, {
                sensitivity: "base"
            });
        });
        return matches.slice(0, 80).map(item => item.entry);
    }

    onVisibleChanged: {
        if (visible)
            selectedIndex = 0;
    }

    onQueryChanged: selectedIndex = 0

    Rectangle {
        anchors.fill: parent
        color: "#b3000000"

        MouseArea {
            anchors.fill: parent
            onClicked: launcher.closeLauncher()
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 500
        height: 500
        radius: 12
        color: "#1a1b26"
        border.color: "#3b4261"
        border.width: 1

        MouseArea {
            anchors.fill: parent
            onClicked: mouse => mouse.accepted = true
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            Text {
                Layout.fillWidth: true
                text: "Applications"
                color: "#7aa2f7"
                font.pixelSize: 13
                font.bold: true
            }

            Rectangle {
                Layout.fillWidth: true
                height: 40
                radius: 8
                color: "#24283b"
                border.color: searchField.activeFocus ? "#7aa2f7" : "#3b4261"
                border.width: 1

                TextInput {
                    id: searchField
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    clip: true
                    color: "#c0caf5"
                    font.pixelSize: 14
                    selectionColor: "#7aa2f7"
                    selectedTextColor: "#1a1b26"
                    verticalAlignment: TextInput.AlignVCenter
                    text: launcher.query
                    onTextChanged: launcher.query = text

                    Text {
                        z: -1
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Search…"
                        color: "#565f89"
                        font.pixelSize: 14
                        visible: !searchField.text.length && !searchField.preeditText.length
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            launcher.closeLauncher();
                            event.accepted = true;
                            return;
                        }
                        if (event.key === Qt.Key_Down) {
                            if (appList.count > 0)
                                launcher.selectedIndex = Math.min(launcher.selectedIndex + 1, appList.count - 1);
                            event.accepted = true;
                            return;
                        }
                        if (event.key === Qt.Key_Up) {
                            if (appList.count > 0)
                                launcher.selectedIndex = Math.max(launcher.selectedIndex - 1, 0);
                            event.accepted = true;
                            return;
                        }
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (appList.count > 0)
                                launcher.launchEntry(launcher.filteredApps[launcher.selectedIndex]);
                            event.accepted = true;
                        }
                    }
                }
            }

            ListView {
                id: appList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: launcher.filteredApps
                currentIndex: launcher.selectedIndex
                onCurrentIndexChanged: launcher.selectedIndex = currentIndex

                onCountChanged: {
                    if (launcher.selectedIndex >= count)
                        launcher.selectedIndex = Math.max(0, count - 1);
                }

                delegate: Rectangle {
                    required property var modelData
                    required property int index

                    width: appList.width
                    height: 48
                    radius: 8
                    color: launcher.selectedIndex === index ? "#292e42" : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        IconImage {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            source: modelData.icon ? Quickshell.iconPath(modelData.icon) : ""
                            visible: source.length > 0
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: modelData.name
                                color: "#c0caf5"
                                font.pixelSize: 13
                                font.bold: launcher.selectedIndex === index
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.comment || modelData.genericName || ""
                                color: "#565f89"
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                visible: text.length > 0
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: launcher.selectedIndex = index
                        onClicked: launcher.launchEntry(modelData)
                    }
                }

                ScrollBar.vertical: ScrollBar {
                    active: appList.moving || appList.contentHeight > appList.height
                }
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                color: "#565f89"
                font.pixelSize: 11
                text: launcher.filteredApps.length === 0 ? (launcher.query.trim().length ? "No matching applications" : "No applications found") : launcher.filteredApps.length + (launcher.query.trim().length ? " matches" : " applications")
            }
        }
    }
}
