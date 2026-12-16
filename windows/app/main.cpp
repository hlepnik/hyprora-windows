// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "app/Application.h"
#include "app/SingleInstance.h"
#include "core/Logging.h"

#include <QCoreApplication>
#include <QDebug>
#include <QGuiApplication>

int main(int argc, char *argv[])
{
    // The shell window is transparent, non-activating and topmost with a native
    // window region. On Windows its D3D11 flip-model swapchain does not present
    // later frames when SyncInterval is 1: hover highlights and animations stay
    // on the first painted frame. Present with SyncInterval 0 so repaints show.
    qputenv("QSG_NO_VSYNC", "1");

    QCoreApplication::setApplicationName(QStringLiteral("Hyprora"));
    QCoreApplication::setOrganizationName(QStringLiteral("Hyprora"));
    QCoreApplication::setApplicationVersion(QStringLiteral("0.1.0"));

    QGuiApplication app(argc, argv);
    // Panels close and reopen when monitors change; the application lifetime is
    // controlled explicitly by the user exit action / aboutToQuit.
    QGuiApplication::setQuitOnLastWindowClosed(false);

    const bool logReady = Hyprora::Core::Logging::initialize();
    qInfo().noquote() << QStringLiteral("=== Hyprora starting (log=%1, logFileOpen=%2) ===")
                             .arg(Hyprora::Core::Logging::logFilePath(),
                                  logReady ? QStringLiteral("true") : QStringLiteral("false"));

    Hyprora::App::SingleInstance singleInstance;
    if (!singleInstance.isPrimary()) {
        qInfo().noquote() << QStringLiteral("[main] another Hyprora instance is already running; exiting with code 0");
        Hyprora::Core::Logging::shutdown();
        return 0;
    }

    int exitCode = 0;
    {
        Hyprora::App::Application hyprora;
        if (!hyprora.initialize()) {
            qCritical().noquote() << QStringLiteral("[main] Hyprora initialization failed; exiting with code 1");
            exitCode = 1;
        } else {
            exitCode = app.exec();
            qInfo().noquote() << QStringLiteral("[main] event loop exited with code %1").arg(exitCode);
        }
    }

    qInfo().noquote() << QStringLiteral("=== Hyprora exited (code=%1) ===").arg(exitCode);
    Hyprora::Core::Logging::shutdown();
    return exitCode;
}
