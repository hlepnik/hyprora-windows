// Windows adapter for qs.services.ShellState.  Upstream creates a ScreenState
// and a Components block per ShellScreen with Quickshell's Variants; the
// Windows port creates ScreenState lazily per screen and lets PanelSurface
// register its popouts wrapper.
pragma Singleton

import QtQuick
import Quickshell
import qs.components

Singleton {
    id: root

    property var shellRoot: null
    property string launcherPrefill
    property var states: []
    property var _popouts: ({})
    property var _components: ({})

    // The session drawer does not exist in the P1 bar-only shell.  The power
    // entry asks for a graceful application shutdown instead, which
    // PanelSurface turns into PanelWindow::requestClose().
    signal exitRequested()

    function requestExit(): void {
        exitRequested();
    }

    Component {
        id: stateCreator
        ScreenState {}
    }

    function _ensureState(screen: var): var {
        for (const s of states)
            if (s.modelData === screen)
                return s;
        const state = stateCreator.createObject(root, { modelData: screen });
        if (!state)
            return null;
        // Mutate in place: `forScreen()` is called from QML property bindings
        // (e.g. PanelSurface.screenState), so emitting statesChanged while the
        // binding is being evaluated would trip QML's binding-loop detector.
        states.push(state);
        return state;
    }

    function forScreen(screen: var): var {
        if (!screen) {
            const screens = Screens.screens;
            return screens.length > 0 ? _ensureState(screens[0]) : null;
        }
        return _ensureState(screen);
    }

    function forActive(): var {
        const mon = Hypr.focusedMonitor;
        for (const s of states)
            if (Hypr.monitorFor(s.modelData) === mon)
                return s;
        const screens = Screens.screens;
        return screens.length > 0 ? _ensureState(screens[0]) : null;
    }

    function registerPopouts(screen: var, popouts: var): void {
        if (!screen || !popouts)
            return;
        const next = Object.assign({}, _popouts);
        next[screen.name] = popouts;
        _popouts = next;
        const comps = Object.assign({}, _components);
        comps[screen.name] = { panels: { popouts } };
        _components = comps;
    }

    function componentsFor(screen: var): var {
        if (!screen)
            return null;
        const existing = _components[screen.name];
        if (existing)
            return existing;
        return { panels: { popouts: { close() {} } } };
    }

    function componentsForActive(): var {
        const state = forActive();
        return state ? componentsFor(state.modelData) : null;
    }

    function setLauncher(state: var, open: bool, prefill): void {
        if (!state)
            return;
        launcherPrefill = open ? (prefill ?? "") : "";
        for (const other of states)
            if (other !== state)
                other.launcher = false;
        if (open) {
            state.dashboard = false;
            state.sidebar = false;
            state.session = false;
            componentsFor(state.modelData)?.panels?.popouts?.close();
        }
        state.launcher = open;
    }

    function closeDrawers(): void {
        for (const state of states) {
            state.launcher = false;
            state.dashboard = false;
            state.sidebar = false;
            state.session = false;
            componentsFor(state.modelData)?.panels?.popouts?.close();
        }
    }

    function setNotificationCenter(state: var, open: bool): void {
        if (!state)
            return;
        for (const other of states)
            other.sidebar = false;
        if (open) {
            state.launcher = false;
            state.dashboard = false;
            state.session = false;
            componentsFor(state.modelData)?.panels?.popouts?.close();
            state.sidebar = true;
            Notifs.markAllRead();
        }
    }

    function anySidebarOpen(): bool {
        return states.some(s => s.sidebar);
    }
}
