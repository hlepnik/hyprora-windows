// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#pragma once

#include <QString>

namespace Hyprora::Platform::Windows {

// %APPDATA%\Hyprora
QString appDataDir();

// %LOCALAPPDATA%\Hyprora
QString localAppDataDir();

} // namespace Hyprora::Platform::Windows
