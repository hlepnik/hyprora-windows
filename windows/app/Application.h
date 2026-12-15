// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#pragma once

#include <QObject>

class QQmlEngine;

namespace Hyprora::App {

class PanelManager;

class Application : public QObject
{
    Q_OBJECT

public:
    explicit Application(QObject *parent = nullptr);
    ~Application() override;

    bool initialize();
    QQmlEngine *qmlEngine() const { return m_engine; }
    PanelManager *panelManager() const { return m_panelManager; }

private slots:
    void shutdown();

private:
    void logEnvironment();

    QQmlEngine *m_engine = nullptr;
    PanelManager *m_panelManager = nullptr;
    bool m_shutdownDone = false;
};

} // namespace Hyprora::App
