// Windows adapter for qs.services.Hypr.  The original service talks to
// Hyprland's IPC; on Windows there is no tiling compositor.  This adapter
// presents the same object model consumed by the original bar QML:
// monitors, per-monitor workspaces, toplevels, the focused window (from the
// Win32 foreground-window poller in WindowsInfo) and the indicator state.
// Workspace focus switching is local UI state; it does not move real windows.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property bool usingLua: false
    readonly property bool perMonitorWorkspaces: true
    readonly property int workspaceCount: 10
    property bool stacking: false
    property real stackingProgress: 0.0

    readonly property bool capsLock: WindowsInfo.capsLock
    readonly property bool numLock: WindowsInfo.numLock
    readonly property string kbLayout: WindowsInfo.keyboardLayout || "EN"

    // Local, per-monitor selected workspace index (1-based).  Windows has no
    // virtual-desktop bridge yet, so clicking a workspace only moves the
    // active indicator; the real foreground window stays on local index 1.
    property var activeByMonitor: ({})

    readonly property var _state: buildState()

    readonly property var monitors: _state.monitors
    readonly property var workspaces: _state.workspaces
    readonly property var toplevels: _state.toplevels
    readonly property var focusedMonitor: {
        const values = monitors.values;
        return values.find(m => m.focused) ?? values[0] ?? null;
    }
    readonly property var focusedWorkspace: focusedMonitor ? focusedMonitor.activeWorkspace : null
    readonly property int activeWsId: focusedWorkspace?.id ?? 1
    readonly property var activeToplevel: toplevels.values.length > 0 ? toplevels.values[0] : null

    function buildState() {
        const screens = WindowsInfo.screens ?? [];
        const title = WindowsInfo.activeWindowTitle ?? "";
        const windowClass = WindowsInfo.activeWindowClass ?? "";
        const pid = WindowsInfo.activeWindowPid ?? 0;
        const address = WindowsInfo.activeWindowAddress ?? "";

        const top = {
            title,
            address,
            pid,
            lastIpcObject: ({ class: windowClass }),
            tags: [],
            workspace: null
        };

        const wsList = [];
        const monList = [];

        for (let idx = 0; idx < screens.length; ++idx) {
            const screen = screens[idx];
            const name = screen?.name ?? ("screen" + idx);
            const base = idx * root.workspaceCount;
            const requested = Number(root.activeByMonitor[name] ?? 1);
            const localActive = Math.max(1, Math.min(root.workspaceCount, requested));
            const mon = {
                id: idx,
                name,
                x: screen?.x ?? 0,
                y: screen?.y ?? 0,
                width: screen?.width ?? 1920,
                height: screen?.height ?? 1080,
                focused: idx === 0,
                activeWorkspace: null,
                lastIpcObject: ({ specialWorkspace: ({ name: "", id: 0, address: "" }) }),
                toplevels: ({ values: [] }),
                _workspaces: []
            };

            for (let local = 1; local <= root.workspaceCount; ++local) {
                const id = base + local;
                const hasWindow = idx === 0 && local === 1;
                const ws = {
                    id,
                    name: String(local),
                    monitor: mon,
                    toplevels: ({ values: hasWindow ? [top] : [] }),
                    lastIpcObject: ({ windows: hasWindow ? 1 : 0, specialWorkspace: ({ name: "", id: 0 }) }),
                    activeWorkspace: null
                };
                mon._workspaces.push(ws);
                wsList.push(ws);
                if (hasWindow) {
                    top.workspace = ws;
                    mon.toplevels.values.push(top);
                }
            }
            mon.activeWorkspace = mon._workspaces[localActive - 1];
            delete mon._workspaces;
            monList.push(mon);
        }

        if (monList.length === 0) {
            const ws = {
                id: 1, name: "1", monitor: null,
                toplevels: ({ values: [top] }),
                lastIpcObject: ({ windows: 1, specialWorkspace: ({ name: "", id: 0 }) }),
                activeWorkspace: null
            };
            top.workspace = ws;
            wsList.push(ws);
            const mon = {
                id: 0, name: "primary", x: 0, y: 0, width: 1920, height: 1080, focused: true,
                activeWorkspace: ws,
                lastIpcObject: ({ specialWorkspace: ({ name: "", id: 0, address: "" }) }),
                toplevels: ({ values: [top] })
            };
            ws.monitor = mon;
            monList.push(mon);
        }

        return {
            monitors: ({ values: monList }),
            workspaces: ({ values: wsList }),
            toplevels: ({ values: [top] })
        };
    }

    function monitorFor(screen: var): var {
        if (!screen)
            return null;
        const values = monitors.values;
        return values.find(m => m.name === screen.name) ?? focusedMonitor;
    }

    function activeToplevelFor(screen: var): var {
        const mon = monitorFor(screen);
        if (!mon || mon.id !== 0)
            return null;
        if (mon.activeWorkspace?.id !== 1)
            return null;
        return activeToplevel;
    }

    function workspaceBase(monitor: var): int {
        if (!perMonitorWorkspaces || !monitor)
            return 0;
        return (monitor.id ?? 0) * workspaceCount;
    }

    function workspaceNumber(id: int, monitor: var): int {
        return perMonitorWorkspaces ? id - workspaceBase(monitor) : id;
    }

    function trimWsName(name: string): string {
        if (!name)
            return "";
        return name.startsWith("special:") ? name.slice(8) : name;
    }

    function isToplevelIgnored(toplevel: var, ignoredTags: var): bool {
        if (!toplevel || !ignoredTags || ignoredTags.length === 0)
            return false;
        const tags = toplevel.tags ?? [];
        return tags.some(t => ignoredTags.includes(t));
    }

    function toplevelsForWs(ws: int, ignoredTags: var): var {
        const found = workspaces.values.find(w => w.id === ws);
        if (!found)
            return [];
        return found.toplevels.values.filter(t => !isToplevelIgnored(t, ignoredTags));
    }

    function hasFullscreen(workspace: var): bool {
        return false;
    }

    function focusWorkspace(ws: int, monitor: var): void {
        const mon = monitor ?? focusedMonitor;
        if (!mon)
            return;
        const next = Object.assign({}, activeByMonitor);
        next[mon.name] = ((ws - 1) % workspaceCount) + 1;
        activeByMonitor = next;
    }

    function toggleSpecial(name: string): void {
    }

    function stepWorkspace(delta: int, monitor: var): void {
        const mon = monitor ?? focusedMonitor;
        if (!mon)
            return;
        const current = Number(activeByMonitor[mon.name] ?? 1);
        const next = ((current - 1 + delta + workspaceCount) % workspaceCount) + 1;
        if (next === current)
            return;
        const map = Object.assign({}, activeByMonitor);
        map[mon.name] = next;
        activeByMonitor = map;
    }

    function dispatch(command: string): void {
    }
}
