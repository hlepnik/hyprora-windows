// Windows adapter for qs.services.ThemeSync.  Hyprstack's Linux service syncs
// the shell palette into GTK/Qt/terminal configs; Windows has no such theme
// files, so the adapter keeps the launch helpers the bar consumes and maps
// them onto the real DesktopEntry command vector / working directory.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property bool busy: false
    property bool pending: false
    property var errors: []
    property var skipped: []

    function requestSync(): void {}

    function exec(command: var, workingDirectory: var): void {
        if (workingDirectory === undefined)
            workingDirectory = "";
        if (!command || command.length === 0)
            return;
        Quickshell.execDetached({
            command: command,
            workingDirectory: workingDirectory
        });
    }

    function launchEntry(entry: var): void {
        if (!entry)
            return;
        const command = entry.command && entry.command.length > 0
            ? entry.command
            : [entry.exec];
        exec(command, entry.workingDirectory ?? "");
    }
}
