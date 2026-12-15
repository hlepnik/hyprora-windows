// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "platform/windows/UserPaths.h"

#include <QDir>
#include <QString>

#include <windows.h>
#include <knownfolders.h>
#include <shlobj.h>

namespace {

QString hyproraFolderInKnownFolder(REFKNOWNFOLDERID folderId, const char *envVariable)
{
    PWSTR rawPath = nullptr;
    if (SUCCEEDED(SHGetKnownFolderPath(folderId, KF_FLAG_DEFAULT, nullptr, &rawPath)) && rawPath) {
        const QString base = QString::fromWCharArray(rawPath);
        CoTaskMemFree(rawPath);
        if (!base.isEmpty())
            return QDir(base).filePath(QStringLiteral("Hyprora"));
    }

    const QString fallback = qEnvironmentVariable(envVariable);
    if (!fallback.isEmpty())
        return QDir(fallback).filePath(QStringLiteral("Hyprora"));

    return QDir(QDir::homePath()).filePath(QStringLiteral("Hyprora"));
}

} // namespace

namespace Hyprora::Platform::Windows {

QString appDataDir()
{
    return hyproraFolderInKnownFolder(FOLDERID_RoamingAppData, "APPDATA");
}

QString localAppDataDir()
{
    return hyproraFolderInKnownFolder(FOLDERID_LocalAppData, "LOCALAPPDATA");
}

} // namespace Hyprora::Platform::Windows
