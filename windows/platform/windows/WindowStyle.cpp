// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "platform/windows/WindowStyle.h"

#include <windows.h>

namespace Hyprora::Platform::Windows {

namespace {

QString awarenessName(DPI_AWARENESS awareness)
{
    switch (awareness) {
    case DPI_AWARENESS_UNAWARE:
        return QStringLiteral("unaware");
    case DPI_AWARENESS_SYSTEM_AWARE:
        return QStringLiteral("system-aware");
    case DPI_AWARENESS_PER_MONITOR_AWARE:
        return QStringLiteral("per-monitor-aware");
    case DPI_AWARENESS_INVALID:
    default:
        return QStringLiteral("invalid");
    }
}

} // namespace

bool applyPanelWindowStyle(void *nativeHandle, QString *errorMessage)
{
    const auto fail = [errorMessage](const QString &message) {
        if (errorMessage)
            *errorMessage = message;
        return false;
    };

    if (!nativeHandle)
        return fail(QStringLiteral("native handle is null"));

    HWND hwnd = static_cast<HWND>(nativeHandle);
    if (!IsWindow(hwnd))
        return fail(QStringLiteral("native handle is not a window"));

    const LONG_PTR oldStyle = GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
    const LONG_PTR requiredStyle = WS_EX_TOOLWINDOW | WS_EX_TOPMOST | WS_EX_NOACTIVATE;
    const LONG_PTR newStyle = (oldStyle | requiredStyle) & ~static_cast<LONG_PTR>(WS_EX_APPWINDOW);

    if (newStyle != oldStyle) {
        SetLastError(0);
        const LONG_PTR previous = SetWindowLongPtrW(hwnd, GWL_EXSTYLE, newStyle);
        if (previous == 0 && GetLastError() != 0) {
            return fail(QStringLiteral("SetWindowLongPtrW(GWL_EXSTYLE) failed with error %1")
                            .arg(GetLastError()));
        }
    }

    // Keep the panel above normal windows without moving or resizing it:
    // geometry is owned by Qt in device-independent pixels.
    if (!SetWindowPos(hwnd, HWND_TOPMOST, 0, 0, 0, 0,
                      SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOOWNERZORDER
                          | SWP_FRAMECHANGED)) {
        return fail(QStringLiteral("SetWindowPos failed with error %1").arg(GetLastError()));
    }

    const LONG_PTR verifiedStyle = GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
    if ((verifiedStyle & requiredStyle) != requiredStyle)
        return fail(QStringLiteral("extended style verification failed (exStyle=0x%1)")
                        .arg(static_cast<qulonglong>(verifiedStyle), 0, 16));
    if ((verifiedStyle & WS_EX_APPWINDOW) != 0)
        return fail(QStringLiteral("WS_EX_APPWINDOW is still set"));

    return true;
}

bool applyBackgroundWindowStyle(void *nativeHandle, QString *errorMessage)
{
    const auto fail = [errorMessage](const QString &message) {
        if (errorMessage)
            *errorMessage = message;
        return false;
    };

    if (!nativeHandle)
        return fail(QStringLiteral("native handle is null"));

    HWND hwnd = static_cast<HWND>(nativeHandle);
    if (!IsWindow(hwnd))
        return fail(QStringLiteral("native handle is not a window"));

    const LONG_PTR oldStyle = GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
    // WS_EX_LAYERED | WS_EX_TRANSPARENT together make the window click-through
    // (Win32 hit-testing passes to the window underneath, e.g. desktop icons).
    const LONG_PTR requiredStyle = WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE | WS_EX_TRANSPARENT | WS_EX_LAYERED;
    const LONG_PTR newStyle = (oldStyle | requiredStyle)
        & ~static_cast<LONG_PTR>(WS_EX_APPWINDOW | WS_EX_TOPMOST);

    if (newStyle != oldStyle) {
        SetLastError(0);
        const LONG_PTR previous = SetWindowLongPtrW(hwnd, GWL_EXSTYLE, newStyle);
        if (previous == 0 && GetLastError() != 0) {
            return fail(QStringLiteral("SetWindowLongPtrW(GWL_EXSTYLE) failed with error %1")
                            .arg(GetLastError()));
        }
    }

    // Park the layer directly below the taskbar and above the desktop.  A bare
    // HWND_BOTTOM inserts the window above Shell_TrayWnd in Explorer's desktop
    // band on Windows 11 and hides the taskbar, so use the taskbar as the
    // z-order predecessor and fall back to HWND_BOTTOM when it is absent.
    HWND insertAfter = FindWindowW(L"Shell_TrayWnd", nullptr);
    if (!insertAfter)
        insertAfter = HWND_BOTTOM;
    if (!SetWindowPos(hwnd, insertAfter, 0, 0, 0, 0,
                      SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOOWNERZORDER
                          | SWP_FRAMECHANGED)) {
        return fail(QStringLiteral("SetWindowPos(background) failed with error %1").arg(GetLastError()));
    }

    const LONG_PTR verifiedStyle = GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
    if ((verifiedStyle & requiredStyle) != requiredStyle)
        return fail(QStringLiteral("extended style verification failed (exStyle=0x%1)")
                        .arg(static_cast<qulonglong>(verifiedStyle), 0, 16));
    if ((verifiedStyle & (WS_EX_APPWINDOW | WS_EX_TOPMOST)) != 0)
        return fail(QStringLiteral("background window still has app-window or topmost style"));

    return true;
}

PanelWindowStyleInfo queryPanelWindowStyle(void *nativeHandle)
{
    PanelWindowStyleInfo info;
    if (!nativeHandle)
        return info;

    HWND hwnd = static_cast<HWND>(nativeHandle);
    if (!IsWindow(hwnd))
        return info;

    const LONG_PTR exStyle = GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
    const LONG_PTR style = GetWindowLongPtrW(hwnd, GWL_STYLE);
    info.exStyle = static_cast<quintptr>(exStyle);
    info.style = static_cast<quintptr>(style);
    info.toolWindow = (exStyle & WS_EX_TOOLWINDOW) != 0;
    info.topmost = (exStyle & WS_EX_TOPMOST) != 0;
    info.noActivate = (exStyle & WS_EX_NOACTIVATE) != 0;
    info.appWindow = (exStyle & WS_EX_APPWINDOW) != 0;
    info.caption = (style & WS_CAPTION) == WS_CAPTION;
    info.thickFrame = (style & WS_THICKFRAME) != 0;

    RECT rect{};
    if (GetWindowRect(hwnd, &rect)) {
        info.physicalRect.left = rect.left;
        info.physicalRect.top = rect.top;
        info.physicalRect.right = rect.right;
        info.physicalRect.bottom = rect.bottom;
    }

    info.dpi = GetDpiForWindow(hwnd);
    info.dpiScale = info.dpi > 0 ? static_cast<double>(info.dpi) / 96.0 : 0.0;

    const DPI_AWARENESS_CONTEXT context = GetWindowDpiAwarenessContext(hwnd);
    if (context) {
        info.perMonitorV2 = AreDpiAwarenessContextsEqual(context, DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
        info.awareness = awarenessName(GetAwarenessFromDpiAwarenessContext(context));
        if (info.perMonitorV2)
            info.awareness += QStringLiteral("-v2");
    } else {
        info.awareness = QStringLiteral("unknown");
    }

    return info;
}

QString describeStyleInfo(const PanelWindowStyleInfo &info)
{
    return QStringLiteral(
               "hwndStyles ex=0x%1 style=0x%2 tool=%3 topmost=%4 noactivate=%5 appWindow=%6 "
               "caption=%7 thickFrame=%8 dpi=%9 dpiScale=%10 awareness=%11 perMonitorV2=%12 "
               "physicalRect=(%13,%14 %15x%16)")
        .arg(static_cast<qulonglong>(info.exStyle), 0, 16)
        .arg(static_cast<qulonglong>(info.style), 0, 16)
        .arg(info.toolWindow ? QStringLiteral("true") : QStringLiteral("false"),
             info.topmost ? QStringLiteral("true") : QStringLiteral("false"),
             info.noActivate ? QStringLiteral("true") : QStringLiteral("false"),
             info.appWindow ? QStringLiteral("true") : QStringLiteral("false"),
             info.caption ? QStringLiteral("true") : QStringLiteral("false"),
             info.thickFrame ? QStringLiteral("true") : QStringLiteral("false"))
        .arg(info.dpi)
        .arg(info.dpiScale, 0, 'f', 2)
        .arg(info.awareness,
             info.perMonitorV2 ? QStringLiteral("true") : QStringLiteral("false"))
        .arg(info.physicalRect.left)
        .arg(info.physicalRect.top)
        .arg(info.physicalRect.width())
        .arg(info.physicalRect.height());
}

} // namespace Hyprora::Platform::Windows
