// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#pragma once

#include <QString>
#include <QtGlobal>

namespace Hyprora::Platform::Windows {

struct PhysicalRect
{
    int left = 0;
    int top = 0;
    int right = 0;
    int bottom = 0;

    int width() const { return right - left; }
    int height() const { return bottom - top; }
};

struct PanelWindowStyleInfo
{
    quintptr exStyle = 0;
    quintptr style = 0;
    bool toolWindow = false;
    bool topmost = false;
    bool noActivate = false;
    bool appWindow = false;
    bool caption = false;
    bool thickFrame = false;
    quint32 dpi = 0;
    double dpiScale = 0.0;
    bool perMonitorV2 = false;
    QString awareness;
    PhysicalRect physicalRect;
};

// Applies WS_EX_TOOLWINDOW | WS_EX_TOPMOST | WS_EX_NOACTIVATE to the given
// window. Only call this with the HWND of Hyprora's own panel window.
bool applyPanelWindowStyle(void *nativeHandle, QString *errorMessage = nullptr);

// Applies WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE | WS_EX_TRANSPARENT |
// WS_EX_LAYERED and parks the window at the bottom of the normal z-order
// (above the desktop, below application windows). Only call this with the
// HWND of Hyprora's own background window.
bool applyBackgroundWindowStyle(void *nativeHandle, QString *errorMessage = nullptr);

PanelWindowStyleInfo queryPanelWindowStyle(void *nativeHandle);

QString describeStyleInfo(const PanelWindowStyleInfo &info);

} // namespace Hyprora::Platform::Windows
