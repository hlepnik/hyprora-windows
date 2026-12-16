// Windows adapter for qs.services.Audio.  PipeWire does not exist on Windows;
// the WASAPI bridge is not wired yet.  The values below keep the status
// icons in their default audible / unmuted state.
pragma Singleton

import QtQuick
import Quickshell
import Hyprstack.Config

Singleton {
    id: root

    readonly property bool muted: WindowsInfo.muted
    readonly property real volume: WindowsInfo.volumePercent / 100
    property bool sourceMuted: false
    property real sourceVolume: 0.5
    property bool visualiserAvailable: false
    property var sinks: []
    property var sources: []
    property var streams: []

    function setVolume(newVolume: real): void {
        const clamped = Math.max(0, Math.min(GlobalConfig.services.maxVolume, newVolume));
        WindowsInfo.setVolumePercent(Math.round(clamped * 100));
    }

    function incrementVolume(amount: real): void {
        setVolume(volume + (amount || GlobalConfig.services.audioIncrement));
    }

    function decrementVolume(amount: real): void {
        setVolume(volume - (amount || GlobalConfig.services.audioIncrement));
    }

    function toggleMute(): void {
        WindowsInfo.toggleMute();
    }

    function setMuted(muted: bool): void {
        if (WindowsInfo.muted !== muted)
            WindowsInfo.toggleMute();
    }

    function setSourceVolume(newVolume: real): void {
        root.sourceMuted = false;
        root.sourceVolume = Math.max(0, Math.min(GlobalConfig.services.maxVolume, newVolume));
    }

    function incrementSourceVolume(amount: real): void {
        setSourceVolume(sourceVolume + (amount || GlobalConfig.services.audioIncrement));
    }

    function decrementSourceVolume(amount: real): void {
        setSourceVolume(sourceVolume - (amount || GlobalConfig.services.audioIncrement));
    }
}
