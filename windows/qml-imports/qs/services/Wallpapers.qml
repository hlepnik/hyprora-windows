// Windows adapter for qs.services.Wallpapers.  Keeps the upstream service
// contract (`current`, `actualCurrent`, `preview`, `setWallpaper`,
// `setRandom`, `stopPreview`) and the same persistence format under
// `${Paths.state}/wallpaper/path.txt` (+ metadata.json), replacing the Linux
// `hyprstack` CLI and FileView/FileSystemModel with WindowsInfo file helpers
// and a native file watcher.
pragma Singleton

import QtQuick
import Quickshell
import Hyprstack.Config
import qs.services
import qs.utils

Singleton {
    id: root

    readonly property string currentNamePath: `${Paths.state}/wallpaper/path.txt`
    readonly property string metadataPath: `${Paths.state}/wallpaper/metadata.json`
    // Extracted from the bundled Hyprora branding resource at startup (see
    // Application.cpp); used when no saved selection exists or its file is gone.
    readonly property string defaultWallpaperPath: `${Paths.state}/wallpaper/default.png`

    property bool showPreview: false
    readonly property string current: showPreview ? previewPath : actualCurrent
    property string previewPath
    property string actualCurrent
    property bool previewColourLock
    property bool pendingPreviewClear

    // Same entry shape the upstream Searcher/FileSystemModel exposes to the
    // wallpaper picker: { path, relativePath, parentDir, name }.
    property var list: []

    function getCategoryFor(w: var): string {
        let category = String(w?.parentDir ?? "").slice(Paths.wallsdir.length + 1);
        if (category.includes("/"))
            category = category.slice(0, category.indexOf("/"));
        return category;
    }

    function refreshList(): void {
        list = WindowsInfo.imageFiles(Paths.wallsdir);
    }

    function reload(): void {
        const text = WindowsInfo.readTextFile(currentNamePath).trim().replace(/\\/g, "/");
        actualCurrent = text && WindowsInfo.fileExists(text) ? text : defaultWallpaperPath;
        previewColourLock = false;
    }

    function persist(path: string): void {
        WindowsInfo.writeTextFile(currentNamePath, path + "\n");
        WindowsInfo.writeTextFile(metadataPath, JSON.stringify({ path: path }));
    }

    function setRandom(): void {
        if (list.length === 0)
            refreshList();
        const candidates = list;
        if (candidates.length === 0)
            return;
        const others = candidates.filter(w => w.path !== actualCurrent);
        const pool = others.length > 0 ? others : candidates;
        const picked = pool[Math.floor(Math.random() * pool.length)];
        if (picked?.path)
            setWallpaper(picked.path);
    }

    function setWallpaper(path: string): void {
        if (!path)
            return;
        const normalized = String(path).replace(/\\/g, "/");
        if (!WindowsInfo.fileExists(normalized))
            return;
        actualCurrent = normalized;
        persist(normalized);
    }

    function preview(path: string): void {
        previewPath = path ? String(path).replace(/\\/g, "/") : "";
        showPreview = true;
        pendingPreviewClear = false;

        // Dynamic palette extraction from wallpapers is P2/P4; the fixed
        // Kanagawa palette does not preview.
        if (Colours.scheme === "dynamic")
            requestPreviewColours();
        else
            Colours.showPreview = false;
    }

    function requestPreviewColours(): void {
        // Upstream runs `hyprstack wallpaper -p`; dynamic schemes are not part
        // of the Windows P1 palette.
    }

    function stopPreview(): void {
        showPreview = false;
        if (previewColourLock)
            pendingPreviewClear = true;
        else
            Colours.showPreview = false;
    }

    onPreviewColourLockChanged: {
        if (!previewColourLock && pendingPreviewClear)
            Colours.showPreview = false;
    }

    Connections {
        target: WindowsInfo
        function onWatchedFileChanged(): void {
            root.reload();
            root.refreshList();
        }
    }

    Component.onCompleted: {
        refreshList();
        reload();
        WindowsInfo.watchFile(currentNamePath);
    }
}
