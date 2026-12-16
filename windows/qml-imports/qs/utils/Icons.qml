// Windows adapter for qs.utils.Icons.  The upstream service resolves icons
// through DesktopEntries and Quickshell.iconPath (XDG icon themes).  Windows
// has no freedesktop icon theme here, so application icons are mapped to
// Material Symbols names (rendered by ColouredIcon's "symbol:" scheme) while
// all rule matching and the status/volume/battery helpers stay identical.
pragma Singleton

import QtQuick
import Quickshell
import Hyprstack.Config

Singleton {
    id: root

    readonly property var weatherIcons: ({
        "0": "clear_day", "1": "clear_day", "2": "partly_cloudy_day", "3": "cloud",
        "45": "foggy", "48": "foggy", "51": "rainy", "53": "rainy", "55": "rainy",
        "56": "rainy", "57": "rainy", "61": "rainy", "63": "rainy", "65": "rainy",
        "66": "rainy", "67": "rainy", "71": "cloudy_snowing", "73": "cloudy_snowing",
        "75": "snowing_heavy", "77": "cloudy_snowing", "80": "rainy", "81": "rainy",
        "82": "rainy", "85": "cloudy_snowing", "86": "snowing_heavy", "95": "thunderstorm",
        "96": "thunderstorm", "99": "thunderstorm"
    })

    readonly property var categoryIcons: ({
        WebBrowser: "web", Printing: "print", Security: "security", Network: "chat",
        Archiving: "archive", Compression: "archive", Development: "code", IDE: "code",
        TextEditor: "edit_note", Audio: "music_note", Music: "music_note",
        Player: "music_note", Recorder: "mic", Game: "sports_esports",
        FileTools: "files", FileManager: "files", Filesystem: "files",
        FileTransfer: "files", Settings: "settings", DesktopSettings: "settings",
        HardwareSettings: "settings", TerminalEmulator: "terminal", ConsoleOnly: "terminal",
        Utility: "build", Monitor: "monitor_heart", Midi: "graphic_eq",
        Mixer: "graphic_eq", AudioVideoEditing: "video_settings", AudioVideo: "music_video",
        Video: "videocam", Building: "construction", Graphics: "photo_library",
        "2DGraphics": "photo_library", RasterGraphics: "photo_library", TV: "tv",
        System: "host", Office: "content_paste"
    })

    readonly property list<string> networkIcons: [
        "signal_wifi_0_bar",
        "network_wifi_1_bar",
        "network_wifi_2_bar",
        "network_wifi_3_bar",
        "network_wifi"
    ]

    readonly property var bluetoothIconRules: [
        [["headset", "headphones"], "headphones"],
        [["audio"], "speaker"],
        [["phone"], "smartphone"],
        [["mouse"], "mouse"],
        [["keyboard"], "keyboard"]
    ]

    readonly property var notifIconRules: [
        [["reboot"], "restart_alt"],
        [["recording"], "screen_record"],
        [["battery"], "power"],
        [["screenshot"], "screenshot_monitor"],
        [["welcome"], "waving_hand"],
        [["time", "a break"], "schedule"],
        [["installed"], "download"],
        [["update"], "update"],
        [["unable to"], "deployed_code_alert"],
        [["profile"], "person"],
        [["file"], "folder_copy"]
    ]

    // Win32 window class -> Material Symbols glyph used instead of an XDG
    // desktop-entry icon.
    readonly property var _windowClassIcons: ({
        "ConsoleWindowClass": "terminal",
        "CASCADIA_HOSTING_WINDOW_CLASS": "terminal",
        "mintty": "terminal",
        "Notepad": "edit_note",
        "CabinetWClass": "folder",
        "ExploreWClass": "folder",
        "Chrome_WidgetWin_1": "public",
        "MozillaWindowClass": "public",
        "ApplicationFrameWindow": "web_asset",
        "Shell_TrayWnd": "desktop_windows",
        "Progman": "desktop_windows",
        "WorkerW": "desktop_windows",
        "Code": "code",
        "Code - Insiders": "code",
        "WindowsTerminal": "terminal"
    })

    function matchIconRule(name: string, iconRule: var): bool {
        if (!iconRule.icon)
            return false;

        if (iconRule.regex) {
            const re = new RegExp(iconRule.regex, iconRule.flags ?? "");
            if (re.test(name))
                return true;
        } else if (iconRule.name === name) {
            return true;
        }

        return false;
    }

    function matchIconRuleList(name: string, rules: var): string {
        if (!rules)
            return "";
        const values = rules.values ?? rules;
        if (!values)
            return "";

        for (const iconRule of values)
            if (matchIconRule(name, iconRule))
                return iconRule.icon;

        return "";
    }

    function _symbol(name: string): string {
        const mapped = _windowClassIcons[name] ?? "";
        if (mapped)
            return "symbol:" + mapped;
        return "symbol:" + (name || "web_asset");
    }

    function getAppIcon(name: string, fallback: string): string {
        const key = name ?? "";
        // Like upstream, prefer the real application icon from the desktop
        // entry.  WindowsInfo identifies windows by Win32 class, so look up
        // the executable behind that class; the icon provider extracts the
        // same executable icon that the original shell shows (tinted by
        // ColouredIcon in the default WorkspaceIcons "tinted" mode).
        const windows = WindowsInfo.windows ?? [];
        const win = windows.find(w => w.class === key && w.executable);
        const appKey = win?.appId || key;
        const shortName = appKey.replace(/\.desktop$/, "").split(".").pop();
        const entry = DesktopEntries.applications.values.find(e => e.startupClass
            && e.startupClass.toLowerCase() === appKey.toLowerCase())
            ?? DesktopEntries.heuristicLookup(appKey)
            ?? DesktopEntries.heuristicLookup(shortName);
        const entryIcon = entry?.icon ? Quickshell.iconPath(entry.icon, true) : "";
        if (entryIcon)
            return entryIcon;
        if (win?.executable) {
            const exeIcon = Quickshell.iconPath(win.executable, true);
            if (exeIcon)
                return exeIcon;
        }
        const ruleMatch = matchIconRuleList(key, GlobalConfig.bar.workspaces.windowIcons);
        if (ruleMatch)
            return "symbol:" + ruleMatch;
        const mapped = _windowClassIcons[key];
        if (mapped)
            return "symbol:" + mapped;
        const fallbackGlyph = ({
            "application-x-executable": "web_asset",
            "web_asset": "web_asset"
        })[fallback] ?? "web_asset";
        return "symbol:" + fallbackGlyph;
    }

    function getAppCategoryIcon(name: string, fallback: string): string {
        const match = matchIconRuleList(name ?? "", GlobalConfig.bar.workspaces.windowIcons);
        if (match)
            return match;
        const mapped = _windowClassIcons[name ?? ""];
        if (mapped)
            return mapped;
        return fallback;
    }

    function matchIcon(text: string, rules: var, fallback: string): string {
        const haystack = (text ?? "").toLowerCase();
        for (const [needles, result] of rules)
            if (needles.some(n => haystack.includes(n)))
                return result;

        return fallback;
    }

    function getNetworkIcon(strength: int, isSecure = false): string {
        const level = Math.max(0, Math.min(4, Math.floor(strength / 20)));
        const icon = networkIcons[level];

        return isSecure && level > 0 ? `${icon}_locked` : icon;
    }

    function getBluetoothIcon(icon: string): string {
        return matchIcon(icon, bluetoothIconRules, "bluetooth");
    }

    function getWeatherIcon(code: string): string {
        return weatherIcons[code] ?? "air";
    }

    function getNotifIcon(summary: string, urgency: int): string {
        return matchIcon(summary, notifIconRules, "chat");
    }

    function getVolumeIcon(volume: real, isMuted: bool): string {
        if (isMuted)
            return "no_sound";
        if (volume >= 0.5)
            return "volume_up";
        if (volume > 0)
            return "volume_down";
        return "volume_mute";
    }

    function getMicVolumeIcon(volume: real, isMuted: bool): string {
        return !isMuted && volume > 0 ? "mic" : "mic_off";
    }

    function getTrayIcon(id: string, icon: string): string {
        for (const sub of GlobalConfig.bar.tray.iconSubs.values)
            if (sub.id === id)
                return sub.image ? Qt.resolvedUrl(sub.image) : "symbol:" + (sub.icon || "widgets");

        if (icon && icon.includes("?path=")) {
            const [name, path] = icon.split("?path=");
            const file = name.slice(name.lastIndexOf("/") + 1);
            return Qt.resolvedUrl(`${path}/${file}`);
        }
        return icon || "symbol:widgets";
    }

    function getBatteryIcon(percentage: real, charging = false): string {
        if (percentage === 1)
            return charging ? "battery_charging_full" : "battery_full";
        let level = Math.floor(percentage * 7);
        if (charging && (level === 4 || level === 1))
            level--;
        return charging ? `battery_charging_${(level + 3) * 10}` : `battery_${level}_bar`;
    }
}
