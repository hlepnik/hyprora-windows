// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "app/Application.h"

#include "app/PanelManager.h"
#include "platform/windows/WindowStyle.h"
#include "platform/windows/qml/PanelWindow.h"

#include <QCoreApplication>
#include <QDebug>
#include <QGuiApplication>
#include <QQmlEngine>
#include <QScreen>
#include <QSysInfo>
#include <QTimer>
#include <QtGlobal>

namespace Hyprora::App {

Application::Application(QObject *parent)
    : QObject(parent)
{
}

Application::~Application()
{
    shutdown();
    delete m_panelManager;
    m_panelManager = nullptr;
    delete m_engine;
    m_engine = nullptr;
}

bool Application::initialize()
{
    qInfo().noquote() << QStringLiteral("[App] Hyprora %1 startup")
                             .arg(QCoreApplication::applicationVersion());
    qInfo().noquote() << QStringLiteral("[App] Qt runtime=%1 builtWith=%2")
                             .arg(QString::fromLatin1(qVersion()),
                                  QStringLiteral(QT_VERSION_STR));
    qInfo().noquote() << QStringLiteral("[App] OS=%1 kernel=%2 arch=%3")
                             .arg(QSysInfo::prettyProductName(),
                                  QSysInfo::kernelVersion(),
                                  QSysInfo::currentCpuArchitecture());
    logEnvironment();

    m_engine = new QQmlEngine(this);
    m_panelManager = new PanelManager(m_engine, this);
    connect(m_panelManager, &PanelManager::quitRequested, this, []() {
        qInfo().noquote() << QStringLiteral("[App] quit requested from panel");
        // Leave the current QML mouse handler before aboutToQuit destroys the
        // PanelWindow that is currently delivering the click.
        QTimer::singleShot(0, qApp, []() { QCoreApplication::quit(); });
    });
    connect(QCoreApplication::instance(), &QCoreApplication::aboutToQuit,
            this, &Application::shutdown, Qt::DirectConnection);

    if (!m_panelManager->start()) {
        qCritical().noquote() << QStringLiteral("[App] PanelManager failed to start");
        return false;
    }

    const QList<PanelWindow *> panels = m_panelManager->panels();
    qInfo().noquote() << QStringLiteral("[App] ready, visible panels=%1").arg(panels.size());
    for (PanelWindow *panel : panels) {
        const auto info = Platform::Windows::queryPanelWindowStyle(reinterpret_cast<void *>(panel->winId()));
        qInfo().noquote() << QStringLiteral("[App] panel check %1")
                                 .arg(Platform::Windows::describeStyleInfo(info));
    }
    return true;
}

void Application::logEnvironment()
{
    const char *variables[] = {
        "QT_SCALE_FACTOR",
        "QT_SCREEN_SCALE_FACTORS",
        "QT_ENABLE_HIGHDPI_SCALING",
        "QT_SCALE_FACTOR_ROUNDING_POLICY",
    };
    for (const char *name : variables) {
        const bool present = qEnvironmentVariableIsSet(name);
        qInfo().noquote() << QStringLiteral("[App] env %1=%2")
                                 .arg(QString::fromLatin1(name),
                                      present ? qEnvironmentVariable(name) : QStringLiteral("<unset>"));
    }
}

void Application::shutdown()
{
    if (m_shutdownDone)
        return;
    m_shutdownDone = true;
    qInfo().noquote() << QStringLiteral("[App] shutdown: closing panels");
    if (m_panelManager)
        m_panelManager->shutdown();
    qInfo().noquote() << QStringLiteral("[App] shutdown complete");
}

} // namespace Hyprora::App
