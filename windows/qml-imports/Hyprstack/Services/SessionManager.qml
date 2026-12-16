// Windows adapter for Hyprstack.Services.SessionManager.
// Upstream logs out / suspends / hibernates / powers off / reboots over
// logind/DBus.  On Windows the same command names are executed with the
// native Win32 session APIs through WindowsInfo.sessionCommand().
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    function exec(command: var): bool {
        if (!command || command.length === 0)
            return false;
        const name = String(command[0]).toLowerCase().replace(/[-_]/g, "");
        return WindowsInfo.sessionCommand(name);
    }

    function logout(): bool {
        return WindowsInfo.sessionCommand("logout");
    }

    function lock(): bool {
        return WindowsInfo.sessionCommand("lock");
    }

    function suspend(): bool {
        return WindowsInfo.sessionCommand("suspend");
    }

    function hibernate(): bool {
        return WindowsInfo.sessionCommand("hibernate");
    }

    function poweroff(): bool {
        return WindowsInfo.sessionCommand("poweroff");
    }

    function reboot(): bool {
        return WindowsInfo.sessionCommand("reboot");
    }
}
