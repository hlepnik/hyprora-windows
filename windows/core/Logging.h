// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#pragma once

#include <QString>

namespace Hyprora::Core::Logging {

// Path of the prototype log: %LOCALAPPDATA%\Hyprora\logs\prototype.log
QString logFilePath();

// Installs the Qt message handler and opens the log file for appending.
// Returns true when the log file could be opened.
bool initialize();

// Flushes and closes the log file and uninstalls the message handler.
void shutdown();

} // namespace Hyprora::Core::Logging
