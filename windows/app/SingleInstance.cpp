// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "app/SingleInstance.h"

#include <QDebug>

#include <windows.h>

namespace Hyprora::App {

SingleInstance::SingleInstance(const QString &mutexName)
{
    const std::wstring wideName = mutexName.toStdWString();
    SetLastError(0);
    HANDLE handle = CreateMutexW(nullptr, FALSE, wideName.c_str());
    if (!handle) {
        m_error = QStringLiteral("CreateMutexW failed with error %1").arg(GetLastError());
        // Without a mutex we cannot detect duplicates; still allow startup so a
        // transient failure does not brick the desktop shell.
        m_primary = true;
        qWarning().noquote() << "[SingleInstance]" << m_error;
        return;
    }

    if (GetLastError() == ERROR_ALREADY_EXISTS) {
        m_alreadyRunning = true;
        m_primary = false;
        CloseHandle(handle);
        return;
    }

    m_mutex = handle;
    m_primary = true;
}

SingleInstance::~SingleInstance()
{
    if (m_mutex) {
        CloseHandle(static_cast<HANDLE>(m_mutex));
        m_mutex = nullptr;
    }
}

} // namespace Hyprora::App
