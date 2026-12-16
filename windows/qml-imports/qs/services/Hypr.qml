// Windows adapter for qs.services.Hypr.  The original service talks to
// Hyprland's IPC; on Windows there is no tiling compositor, so this adapter
// maps the same object model onto real Win32 data:
//   - monitors come from the QScreen list;
//   - toplevels are the real visible top-level windows enumerated by
//     WindowsInfo.windows (title/class/pid/HWND, bounds, minimized state);
//   - windows on the current virtual desktop live on the active workspace of
//     the primary monitor, windows on other desktops are kept in the global
//     toplevel list but not shown on the active workspace;
//   - focusWorkspace()/stepWorkspace() switch the real Windows virtual
//     desktop with Win+Ctrl+Left/Right when the monitor is the focused one.
//     Windows has no arbitrary workspace addressing, so a direct jump issues
//     the corresponding number of desktop steps (bounded by the desktop count
//     by Windows itself).
// Special workspaces do not exist on Windows, so toggleSpecial() is a no-op.
pragma Singleton

import QtQuick
import Quickshell
import Hyprstack.Config
import qs.components

Singleton {
    id: root

    readonly property bool usingLua: false
    readonly property bool perMonitorWorkspaces: false
    readonly property int workspaceCount: 10
    // Start in Scrolling like upstream (layoutMode defaults to "scrolling");
    // the Stacking override is applied after component completion so
    // BarWrapper's State evaluates the same way it does after a live switch.
    property bool stacking: false
    readonly property bool initialStacking: WindowsInfo.env("HYPRORA_STACKING") === "1"
    property real stackingProgress: stacking ? 1 : 0

    Component.onCompleted: {
        if (initialStacking)
            stacking = true;
    }

    // Upstream Hypr.qml: bar layout transition (420 ms, OutCubic).
    Behavior on stackingProgress {
        StyledAnim {
            bounded: true
            defaultDuration: 420
            defaultEasing: Easing.OutCubic
            presetDuration: Tokens.anim.durations.expressiveDefaultSpatial
            presetEasing: Tokens.anim.expressiveDefaultSpatial
        }
    }

    readonly property bool capsLock: WindowsInfo.capsLock
    readonly property bool numLock: WindowsInfo.numLock
    readonly property string kbLayout: WindowsInfo.keyboardLayout || "EN"
    property var taskTargets: ({})
    signal configReloaded()

    // Local, per-monitor selected workspace index (1-based).  On the focused
    // monitor it tracks the active Windows virtual desktop.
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
    readonly property var activeToplevel: {
        const ws = focusedWorkspace;
        const list = ws?.toplevels?.values ?? [];
        return list.find(t => t._window?.focused) ?? list.find(t => !t._window?.minimized) ?? null;
    }

    Timer {
        id: desktopRefresh
        interval: 380
        onTriggered: WindowsInfo.refresh()
    }

    function buildState() {
        const screens = WindowsInfo.screens ?? [];
        const winList = WindowsInfo.windows ?? [];
        const stack = root.stacking;
        const progress = stack ? 1 : 0;

        const wsList = [];
        const monList = [];
        const allToplevels = [];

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
                const ws = {
                    id,
                    name: String(local),
                    monitor: mon,
                    toplevels: ({ values: [] }),
                    lastIpcObject: ({ windows: 0, specialWorkspace: ({ name: "", id: 0 }) }),
                    activeWorkspace: null
                };
                mon._workspaces.push(ws);
                wsList.push(ws);
            }
            mon.activeWorkspace = mon._workspaces[localActive - 1];
            monList.push(mon);
        }

        // Map real windows to workspaces.  Only the primary monitor has a
        // virtual-desktop mapping; windows on the current desktop belong to
        // its active workspace.
        for (let wIdx = 0; wIdx < winList.length; ++wIdx) {
            const w = winList[wIdx];
            const ws = monList.length > 0 ? monList[0].activeWorkspace : null;
            const focusOrder = Number(w.focusOrder ?? 0);
            const toplevel = {
                title: w.title,
                address: w.address,
                pid: w.pid,
                stableId: w.address,
                appId: w.appId ?? String(w.class ?? "").toLowerCase(),
                lastIpcObject: ({
                    class: w.class,
                    appId: w.appId ?? String(w.class ?? "").toLowerCase(),
                    title: w.title,
                    focusHistoryID: focusOrder > 0 ? (1000000 - focusOrder) : -1
                }),
                tags: [],
                workspace: null,
                _window: w
            };
            allToplevels.push(toplevel);
            if (ws && (w.currentDesktop ?? true)) {
                toplevel.workspace = ws;
                ws.toplevels.values.push(toplevel);
                ws.lastIpcObject.windows = ws.toplevels.values.length;
                monList[0].toplevels.values.push(toplevel);
            }
        }

        for (const mon of monList) {
            delete mon._workspaces;
        }

        return {
            monitors: ({ values: monList }),
            workspaces: ({ values: wsList }),
            toplevels: ({ values: allToplevels }),
            stacking: stack,
            stackingProgress: progress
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
        if (!mon)
            return null;
        const ws = mon.activeWorkspace;
        const list = ws?.toplevels?.values ?? [];
        return list.find(t => t._window?.focused && !t._window?.minimized) ?? null;
    }

    function workspaceBase(monitor: var): int {
        // Windows always keeps an id block per monitor (see buildState), so the
        // base is needed for direct jumps even though the bar displays the
        // upstream default workspace count (perMonitorWorkspaces is false so
        // Config.bar.workspaces.shown controls how many dots are shown).
        if (!monitor)
            return 0;
        return (monitor.id ?? 0) * workspaceCount;
    }

    function workspaceNumber(id: int, monitor: var): int {
        return monitor ? id - workspaceBase(monitor) : id;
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

    function clientData(toplevel: var): var {
        if (!toplevel || !toplevel._window)
            return null;
        const ws = toplevel.workspace;
        return {
            address: toplevel.address,
            stableId: toplevel.stableId ?? toplevel.address,
            class: toplevel.lastIpcObject?.appId ?? toplevel.lastIpcObject?.class ?? "",
            title: toplevel.title,
            pid: toplevel.pid,
            workspace: ws ? ({ id: ws.id, name: ws.name }) : null,
            monitor: 0,
            at: [toplevel._window.x ?? 0, toplevel._window.y ?? 0],
            size: [toplevel._window.width ?? 0, toplevel._window.height ?? 0],
            mapped: true,
            hidden: false,
            floating: false,
            minimized: toplevel._window.minimized ?? false,
            maximized: toplevel._window.maximized ?? false,
            fullscreen: (toplevel._window.fullscreen ?? false) ? 2 : 0,
            focused: toplevel._window.focused ?? false,
            _window: toplevel._window
        };
    }

    function hasFullscreen(workspace: var): bool {
        if (!workspace)
            return false;
        const list = workspace.toplevels?.values ?? [];
        return list.some(t => {
            const w = t?._window;
            return !!w && w.fullscreen && !w.minimized && (w.currentDesktop ?? true);
        });
    }

    function isMinimized(toplevel: var): bool {
        return toplevel?._window?.minimized ?? false;
    }

    function isMaximized(toplevel: var): bool {
        return toplevel?._window?.maximized ?? false;
    }

    function windowState(toplevel: var): var {
        return {
            minimized: { animating: false },
            maximized: { animating: false },
            focused: toplevel?._window?.focused ?? false
        };
    }

    function taskWindows(screen: var): var {
        const mon = monitorFor(screen);
        if (!mon)
            return [];
        const list = mon.toplevels?.values ?? [];
        return list.slice();
    }

    function setTaskTargets(screenName: string, targets: var): void {
        const next = Object.assign({}, taskTargets);
        next[screenName] = targets;
        taskTargets = next;
    }

    function windowAction(operation: string, window: var): void {
        const address = window?.address ?? window?._window?.address ?? window;
        if (!address)
            return;
        if (operation === "close") {
            WindowsInfo.closeWindow(address);
        } else if (operation === "minimize") {
            WindowsInfo.minimizeWindow(address);
        } else if (operation === "maximize") {
            WindowsInfo.maximizeWindow(address);
        } else if (operation === "activate") {
            WindowsInfo.focusWindow(address);
        } else if (operation === "task-click") {
            const w = window?._window ?? window;
            if (w?.focused && !w?.minimized)
                WindowsInfo.minimizeWindow(address);
            else
                WindowsInfo.focusWindow(address);
        } else {
            WindowsInfo.focusWindow(address);
        }
        desktopRefresh.restart();
        Qt.callLater(() => WindowsInfo.refresh());
    }

    function focusWorkspace(ws: var, monitor: var): void {
        const mon = monitor ?? focusedMonitor;
        if (!mon)
            return;
        const numeric = Number(typeof ws === "object" && ws !== null ? ws.id : ws);
        if (!Number.isFinite(numeric))
            return;
        const base = workspaceBase(mon);
        const local = Math.max(1, Math.min(workspaceCount, Math.round(numeric) - base));
        const name = mon.name;
        const current = Number(activeByMonitor[name] ?? 1);
        if (mon.id === 0) {
            const delta = local - current;
            if (delta !== 0)
                WindowsInfo.switchDesktop(delta);
        }
        const next = Object.assign({}, activeByMonitor);
        next[name] = local;
        activeByMonitor = next;
        if (mon.id === 0)
            desktopRefresh.restart();
    }

    function toggleSpecial(name: string): void {
        // Windows has no special workspaces; kept as an API no-op.
    }

    function stepWorkspace(delta: int, monitor: var): void {
        const mon = monitor ?? focusedMonitor;
        if (!mon || delta === 0)
            return;
        const name = mon.name;
        const current = Number(activeByMonitor[name] ?? 1);
        const target = current + delta;
        // Do not wrap the local index past the real desktop boundaries on the
        // focused monitor; Windows itself will refuse to move past the first
        // or last virtual desktop, so the local index must stay in sync.
        const nextLocal = Math.max(1, Math.min(workspaceCount, target));
        if (nextLocal === current)
            return;
        if (mon.id === 0)
            WindowsInfo.switchDesktop(nextLocal - current);
        const next = Object.assign({}, activeByMonitor);
        next[name] = nextLocal;
        activeByMonitor = next;
        if (mon.id === 0)
            desktopRefresh.restart();
    }

    function dispatch(command: string): void {
        // Hyprland dispatchers do not exist on Windows.
    }
}
