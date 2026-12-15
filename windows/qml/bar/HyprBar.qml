// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

import QtQuick
import QtQuick.Layouts

// Bar layout, ported from shell/modules/bar/Bar.qml.
//
// Entries follow the default bar config (logo, workspaces, spacer,
// [activeWindow], spacer, tray, clock, statusIcons, power) with the
// notifications entry inserted before power while the sidebar is enabled and
// showNotifications is true. The workspaces entry is filtered out while
// stacking. Entries live in a RowLayout with spacing 12, edge margins
// hPadding (16 DIP at the top, 12 DIP while stacking) on the first/last entry
// and vertical centring. The active-window title and the stacking taskbar are
// overlaid and centred inside the widest free gap between occupied entries
// (taskbarBounds / centeredX), exactly like the upstream layout.
//
// The bar has no background of its own: the dark m3surface strip is the
// surrounding surface painted by HyprBarWrapper behind it.
Item {
    id: root

    property bool stacking: false
    property real uiScale: Theme.barScale
    property color surfaceColour: Theme.surface
    // Simulated system data (see the individual components).
    property string activeTitle: "Hyprstack / Creative"
    property string activeIconName: "terminal"
    property int taskWindowCount: 2
    property bool sidebarOpen: false
    property int unreadCount: 0
    property bool tasksEnabled: true
    property bool activeWindowEnabled: true
    property bool notificationsEnabled: true
    property bool trayEnabled: true
    property real workspacesWidth: 136 * root.uiScale

    signal powerClicked()
    signal layoutToggleRequested()

    readonly property int hPadding: stacking ? Math.round(12 * uiScale) : Theme.barHPaddingTop
    readonly property real spacing: Theme.barSpacing

    // Default config entries + notifications insertion (Bar.qml ScriptModel).
    readonly property var entries: {
        const list = [];
        const base = [
            { id: "logo", enabled: true },
            { id: "workspaces", enabled: true },
            { id: "spacer", enabled: true },
            { id: "spacer", enabled: true },
            { id: "tray", enabled: root.trayEnabled },
            { id: "clock", enabled: true },
            { id: "statusIcons", enabled: true },
            { id: "power", enabled: true }
        ];
        for (const e of base) {
            if (!e.enabled)
                continue;
            if (root.stacking && e.id === "workspaces")
                continue;
            list.push(e);
        }
        if (root.notificationsEnabled) {
            const powerIndex = list.findIndex(e => e.id === "power");
            list.splice(powerIndex < 0 ? list.length : powerIndex, 0,
                        { id: "notifications", enabled: true });
        }
        return list;
    }

    readonly property var rowEntries: {
        const items = [];
        for (let i = 0; i < repeater.count; ++i) {
            const item = repeater.itemAt(i);
            if (item && item.entryId && item.visible)
                items.push(item);
        }
        return items;
    }

    readonly property point taskbarBounds: {
        const gap = 12 * root.uiScale;
        const occupied = rowEntries
            .filter(item => item.entryId !== "spacer" && item.width > 0)
            .sort((a, b) => a.x - b.x);
        let start = root.hPadding;
        let best = Qt.point(start, start);
        for (const item of occupied) {
            const end = item.x - gap;
            if (end - start > best.y - best.x)
                best = Qt.point(start, end);
            start = Math.max(start, item.x + item.width + gap);
        }
        const end = root.width - root.hPadding;
        return end - start > best.y - best.x ? Qt.point(start, end) : best;
    }
    readonly property real taskbarWidth: taskbarBounds.y - taskbarBounds.x

    function centeredX(itemWidth) {
        return Math.max(taskbarBounds.x, Math.min((root.width - itemWidth) / 2, taskbarBounds.y - itemWidth));
    }

    // ---------------------------------------------------------------
    // Entry row
    // ---------------------------------------------------------------
    RowLayout {
        id: layout

        anchors.fill: parent
        spacing: root.spacing

        Repeater {
            id: repeater

            model: root.entries

            Item {
                id: entryWrapper

                required property var modelData
                required property int index
                readonly property string entryId: modelData.id
                readonly property bool isSpacer: modelData.id === "spacer"

                Layout.leftMargin: index === 0 ? root.hPadding : 0
                Layout.rightMargin: index === repeater.count - 1 ? root.hPadding : 0
                Layout.alignment: Qt.AlignVCenter
                Layout.fillWidth: isSpacer

                implicitWidth: loader.item ? loader.item.implicitWidth : 0
                implicitHeight: loader.item ? loader.item.implicitHeight : 0

                Loader {
                    id: loader

                    anchors.centerIn: parent
                    visible: !entryWrapper.isSpacer
                    sourceComponent: {
                        switch (entryWrapper.entryId) {
                        case "logo": return logoComponent;
                        case "workspaces": return workspacesComponent;
                        case "spacer": return spacerComponent;
                        case "tray": return trayComponent;
                        case "clock": return clockComponent;
                        case "statusIcons": return statusComponent;
                        case "notifications": return notificationsComponent;
                        case "power": return powerComponent;
                        default: return null;
                        }
                    }
                }
            }
        }
    }

    Component {
        id: logoComponent
        HyprBarLogo {}
    }

    Component {
        id: workspacesComponent
        HyprBarWorkspaces {}
    }

    Component {
        id: spacerComponent
        Item {
            implicitWidth: 0
            implicitHeight: 0
        }
    }

    Component {
        id: trayComponent
        HyprBarTray {}
    }

    Component {
        id: clockComponent
        HyprBarClock {}
    }

    Component {
        id: statusComponent
        HyprBarStatusIcons {
            stacking: root.stacking
        }
    }

    Component {
        id: notificationsComponent
        HyprBarNotificationButton {
            sidebarOpen: root.sidebarOpen
            unreadCount: root.unreadCount
        }
    }

    Component {
        id: powerComponent
        HyprBarPowerButton {
            onClicked: root.powerClicked()
        }
    }

    // ---------------------------------------------------------------
    // Centred active window title (top / scrolling mode only)
    // ---------------------------------------------------------------
    HyprBarActiveWindow {
        id: activeWindow

        visible: !root.stacking && root.activeWindowEnabled
            && root.taskbarWidth >= 24 * root.uiScale
        x: root.centeredX(width)
        y: (root.height - height) / 2
        height: implicitHeight
        taskbarWidth: root.taskbarWidth
        barHeight: root.height
        windowTitle: root.activeTitle
    }

    // ---------------------------------------------------------------
    // Stacking taskbar (bottom mode only)
    // ---------------------------------------------------------------
    HyprBarTasks {
        id: tasks

        visible: root.stacking && root.tasksEnabled
            && root.taskbarWidth >= 40 * root.uiScale + 4 * 2
            && root.taskWindowCount > 0
        x: root.centeredX(width)
        anchors.verticalCenter: parent.verticalCenter
        height: implicitHeight
        maxWidth: root.taskbarWidth
        stacking: root.stacking
        windowCount: root.taskWindowCount
    }

    // ---------------------------------------------------------------
    // TEMPORARY P1.2 test control (not part of the Hyprstack bar).
    // Switches the simulated Scrolling/Stacking layout so the top/bottom
    // transition can be exercised without Hyprland. Deliberately labelled as
    // a simulator and placed in the empty flex space so it does not read as
    // an original bar component.
    // ---------------------------------------------------------------
    Rectangle {
        id: layoutToggle

        readonly property bool hovered: toggleMouse.containsMouse

        z: 50
        x: root.hPadding + 19 * root.uiScale + root.spacing
           + (root.stacking ? 0 : root.workspacesWidth + root.spacing)
        y: (root.height - height) / 2
        width: toggleLabel.implicitWidth + 20
        height: 24
        radius: height / 2
        antialiasing: true
        color: hovered ? Theme.surfaceContainerHigh : Theme.alpha(Theme.surfaceContainerHigh, 0.82)
        border.width: 1
        border.color: Theme.alpha(Theme.outlineVariant, 0.85)
        opacity: 0.94

        Accessible.role: Accessible.Button
        Accessible.name: root.stacking
            ? "Layout test: Stacking (simulated, not Hyprland). Click for Scrolling."
            : "Layout test: Scrolling (simulated, not Hyprland). Click for Stacking."

        HyprBarText {
            id: toggleLabel

            anchors.centerIn: parent
            text: root.stacking
                ? "Layout test: Stacking (simulated, no WM)"
                : "Layout test: Scrolling (simulated, no WM)"
            color: Theme.textVariant
            font.pointSize: 9
            weightValue: 500
        }

        MouseArea {
            id: toggleMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton
            onClicked: root.layoutToggleRequested()
        }
    }
}
