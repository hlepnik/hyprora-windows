// Windows adapter for qs.utils.Paths.  Upstream maps XDG directories; on
// Windows the same roles map onto the user's known folders and Hyprora's
// application data directories (%APPDATA%\Hyprora, %LOCALAPPDATA%\Hyprora).
pragma Singleton

import QtQuick
import Quickshell
import Hyprstack
import Hyprstack.Config

Singleton {
    id: root

    readonly property string home: WindowsInfo.userDirectory("home")

    readonly property string desktop: WindowsInfo.userDirectory("desktop")
    readonly property string documents: WindowsInfo.userDirectory("documents")
    readonly property string downloads: WindowsInfo.userDirectory("downloads")
    readonly property string music: WindowsInfo.userDirectory("music")
    readonly property string pictures: WindowsInfo.userDirectory("pictures")
    readonly property string videos: WindowsInfo.userDirectory("videos")

    readonly property string data: WindowsInfo.appDataDir()
    readonly property string state: `${WindowsInfo.localAppDataDir()}/state`
    readonly property string cache: `${WindowsInfo.localAppDataDir()}/cache`
    readonly property string config: `${WindowsInfo.appDataDir()}/config`

    readonly property string imagecache: `${cache}/imagecache`
    readonly property string notifimagecache: `${imagecache}/notifs`
    readonly property string wallsdir: {
        const override = WindowsInfo.env("HYPRSTACK_WALLPAPERS_DIR");
        if (override)
            return override.replace(/\\/g, "/");
        const configured = GlobalConfig.paths.wallpaperDir;
        if (configured)
            return absolutePath(configured);
        return `${pictures}/Wallpapers`;
    }
    readonly property string recsdir: WindowsInfo.env("HYPRSTACK_RECORDINGS_DIR") || `${videos}/Recordings`
    readonly property string shotsdir: WindowsInfo.env("HYPRSTACK_SCREENSHOTS_DIR") || `${pictures}/Screenshots`
    readonly property string libdir: WindowsInfo.env("HYPRSTACK_LIB_DIR") || ""

    function toLocalFile(path: url): string {
        const resolved = Qt.resolvedUrl(path).toString();
        if (!resolved)
            return "";
        if (!resolved.startsWith("file://"))
            return resolved.replace(/\\/g, "/");
        let local = resolved.slice(7);
        local = decodeURIComponent(local);
        if (/^\/[A-Za-z]:\//.test(local))
            local = local.slice(1);
        return local.replace(/\\/g, "/");
    }

    function fileUrl(path: string): string {
        if (!path)
            return "";
        const normalized = path.replace(/\\/g, "/");
        if (normalized.startsWith("file://"))
            return normalized;
        if (/^[A-Za-z]:\//.test(normalized))
            return "file:///" + normalized.split("/").map(encodeURIComponent).join("/");
        return "file://" + normalized.split("/").map(encodeURIComponent).join("/");
    }

    function absolutePath(path: string): string {
        if (!path)
            return "";
        let value = path;
        if (value === "~" || value.startsWith("~/") || value.startsWith("~\\"))
            value = home + value.slice(1);
        value = value.replace(/\$\{?HOME\}?/g, home);
        value = value.replace(/\\/g, "/");
        if (/^[A-Za-z]:\//.test(value) || value.startsWith("/"))
            return value;
        return `${home}/${value}`;
    }

    function shortenHome(path: string): string {
        if (!path || !home)
            return path;
        const normalizedHome = home.replace(/\\/g, "/");
        const normalized = path.replace(/\\/g, "/");
        return normalized.startsWith(normalizedHome) ? "~" + normalized.slice(normalizedHome.length) : normalized;
    }
}
