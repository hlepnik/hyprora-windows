// Windows adapter for the upstream launcher Apps service.  The model is the
// real Start Menu / AppsFolder inventory from WindowsInfo.applications().
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property var _apps: WindowsInfo.applications()

    function all(): var {
        return _apps;
    }

    function refresh(): void {
        _apps = WindowsInfo.applications();
    }

    function search(text: string): var {
        const apps = root.all();
        const q = (text || "").trim().toLowerCase();
        if (!q)
            return apps.slice(0, 200);
        const parts = q.split(/\s+/);
        const scored = [];
        for (let i = 0; i < apps.length; i++) {
            const app = apps[i];
            const name = String(app.name || "").toLowerCase();
            if (!parts.every(p => name.includes(p)))
                continue;
            let score = name.startsWith(q) ? 0 : (name.split(/\s+/).some(w => w.startsWith(q)) ? 1 : 2);
            scored.push({ app: app, score: score, name: name });
        }
        scored.sort((a, b) => a.score - b.score || a.name.localeCompare(b.name));
        return scored.map(s => s.app);
    }

    function launch(app: var): void {
        if (!app)
            return;
        const cmd = app.command;
        if (Array.isArray(cmd) && cmd.length > 1) {
            Quickshell.execDetached(cmd);
        } else if (Array.isArray(cmd) && cmd.length === 1) {
            Quickshell.execDetached(cmd[0]);
        } else if (app.exec) {
            Quickshell.execDetached(String(app.exec));
        }
    }

    function iconSource(app: var): string {
        if (!app || !app.icon)
            return "";
        return Quickshell.iconPath(String(app.icon), true);
    }
}
