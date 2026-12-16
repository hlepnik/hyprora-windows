// Windows adapter for the upstream Hyprstack CUtils QML singleton.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    function clamp(value: real, min: real, max: real): real {
        return Math.max(min, Math.min(max, value));
    }

    function _children(item: var, out: var): void {
        if (!item || !item.children)
            return;
        for (let i = 0; i < item.children.length; ++i) {
            const child = item.children[i];
            out.push(child);
            _children(child, out);
        }
    }

    function findChild(item: var, name: string): var {
        const all = findChildren(item, name);
        return all.length > 0 ? all[0] : null;
    }

    function findChildren(item: var, name: string): var {
        const out = [];
        const all = [];
        _children(item, all);
        for (const child of all)
            if (child.objectName === name)
                out.push(child);
        return out;
    }

    function findChildrenMatching(item: var, pattern: string): var {
        const re = new RegExp(pattern);
        const out = [];
        const all = [];
        _children(item, all);
        for (const child of all)
            if (re.test(child.objectName ?? ""))
                out.push(child);
        return out;
    }

    function isDirectory(path: string): bool {
        return false;
    }
}
