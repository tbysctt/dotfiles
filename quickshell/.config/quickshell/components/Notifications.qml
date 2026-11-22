import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: notificationsRoot

    property int defaultTimeoutMs: 6000
    property var displayScreen: null
    property var history: []

    readonly property int activeCount: {
        const _tracked = notificationServer.trackedNotifications
        return notificationServer.trackedNotifications.values.length
    }

    readonly property var activeNotifications: {
        const _tracked = notificationServer.trackedNotifications
        const list = notificationServer.trackedNotifications.values.slice()
        list.reverse()
        return list
    }

    function screenForFocusedMonitor() {
        const monitor = Hyprland.focusedMonitor
        if (!monitor)
            return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null

        for (let i = 0; i < Quickshell.screens.length; i++) {
            const scr = Quickshell.screens[i]
            if (scr.name === monitor.name)
                return scr
        }
        for (let k = 0; k < Quickshell.screens.length; k++) {
            const scr = Quickshell.screens[k]
            if (scr.x === monitor.x && scr.y === monitor.y && scr.width === monitor.width)
                return scr
        }
        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    }

    function findHistoryEntryById(id) {
        for (let i = 0; i < history.length; i++) {
            if (history[i].id === id)
                return history[i]
        }
        return null
    }

    function createHistoryEntry(notif) {
        return {
            id: notif.id,
            appName: notif.appName || "",
            summary: notif.summary || "",
            body: notif.body || "",
            appIcon: notif.appIcon || "",
            image: notif.image || "",
            desktopEntry: notif.desktopEntry || "",
            urgency: notif.urgency,
            dismissed: false,
            receivedAt: Date.now(),
            live: notif,
        }
    }

    function recordNotification(notif) {
        const existing = findHistoryEntryById(notif.id)
        if (existing) {
            existing.appName = notif.appName || existing.appName
            existing.summary = notif.summary || existing.summary
            existing.body = notif.body || existing.body
            existing.appIcon = notif.appIcon || existing.appIcon
            existing.image = notif.image || existing.image
            existing.desktopEntry = notif.desktopEntry || existing.desktopEntry
            existing.urgency = notif.urgency
            existing.dismissed = false
            existing.live = notif
            history = history.slice()
            return
        }
        history = [createHistoryEntry(notif), ...history].slice(0, 100)
    }

    function dismissNotification(entry, keepInHistory) {
        if (!entry)
            return
        if (entry.live)
            entry.live.dismiss()
        entry.live = null
        if (keepInHistory) {
            entry.dismissed = true
            history = history.slice()
        } else {
            history = history.filter(item => item !== entry)
        }
    }

    function clearHistory() {
        for (let i = 0; i < notificationServer.trackedNotifications.values.length; i++) {
            const notif = notificationServer.trackedNotifications.values[i]
            if (notif)
                notif.dismiss()
        }
        for (let j = 0; j < history.length; j++)
            history[j].live = null
        history = []
    }

    function resolveIconValue(value) {
        if (!value)
            return ""

        if (value.startsWith("file://"))
            return value

        if (value.startsWith("/"))
            return "file://" + value

        if (value.startsWith("image://icon/")) {
            const name = value.slice("image://icon/".length).split("?")[0]
            const path = Quickshell.iconPath(name, true)
            return path || ""
        }

        if (value.startsWith("image://"))
            return value

        const path = Quickshell.iconPath(value, true)
        return path || ""
    }

    function iconForEntry(entry) {
        if (!entry)
            return ""

        let icon = resolveIconValue(entry.image) || resolveIconValue(entry.appIcon)
        if (icon)
            return icon

        if (entry.desktopEntry) {
            const de = DesktopEntries.byId(entry.desktopEntry)
            if (de && de.icon)
                return resolveIconValue(de.icon)
        }

        if (entry.appName) {
            const de = DesktopEntries.heuristicLookup(entry.appName)
            if (de && de.icon)
                return resolveIconValue(de.icon)
        }

        return ""
    }

    function urgencyColor(entry) {
        if (!entry)
            return "#3b4261"
        if (entry.urgency === NotificationUrgency.Critical)
            return "#f7768e"
        if (entry.urgency === NotificationUrgency.Low)
            return "#3b4261"
        return "#7aa2f7"
    }

    function expireAfterMs(notif) {
        if (!notif || notif.resident)
            return 0
        if (notif.transient)
            return Math.max(1000, defaultTimeoutMs / 2)
        const ms = notif.expireTimeout
        if (ms < 0)
            return defaultTimeoutMs
        if (ms === 0)
            return 0
        return ms
    }

    NotificationServer {
        id: notificationServer

        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: false
        bodyImagesSupported: true
        actionsSupported: true
        imageSupported: true

        onNotification: notif => {
            notif.tracked = true
            notificationsRoot.displayScreen = notificationsRoot.screenForFocusedMonitor()
            notificationsRoot.recordNotification(notif)
        }
    }

    PanelWindow {
        id: toastPanel

        visible: notificationsRoot.activeNotifications.length > 0
        screen: notificationsRoot.displayScreen ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
        color: "transparent"
        aboveWindows: true
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Ignore

        anchors.top: true
        anchors.right: true

        margins {
            top: 12
            right: 12
        }

        readonly property int cardWidth: 360
        implicitWidth: cardWidth
        implicitHeight: Math.min(toastList.contentHeight, 480)

        ListView {
            id: toastList
            width: toastPanel.cardWidth
            height: Math.min(contentHeight, 480)
            spacing: 8
            clip: true
            model: notificationsRoot.activeNotifications

            delegate: NotificationCard {
                required property var modelData

                width: toastPanel.cardWidth
                cardWidth: width
                entry: notificationsRoot.findHistoryEntryById(modelData.id)
                    ?? notificationsRoot.createHistoryEntry(modelData)
                host: notificationsRoot
                autoExpire: true
            }

            ScrollBar.vertical: ScrollBar {
                active: toastList.contentHeight > toastList.height
            }
        }
    }
}