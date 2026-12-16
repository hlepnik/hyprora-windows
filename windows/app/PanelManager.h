// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#pragma once

#include <QList>
#include <QObject>
#include <QPointer>
#include <QString>

class BackgroundWindow;
class OverlayWindow;
class QQmlComponent;
class QQmlEngine;
class QScreen;

namespace Hyprora::App {

// Hyprora.App.PanelManager
//
// Owns one PanelWindow per selected QScreen. Keeps panels in sync with
// screenAdded/screenRemoved/primaryScreenChanged and monitorMode (all/primary),
// reusing existing windows and never creating duplicates.
class PanelManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(MonitorMode monitorMode READ monitorMode WRITE setMonitorMode NOTIFY monitorModeChanged FINAL)

public:
    enum class MonitorMode {
        All,
        Primary,
    };
    Q_ENUM(MonitorMode)

    explicit PanelManager(QQmlEngine *engine, QObject *parent = nullptr);
    ~PanelManager() override;

    MonitorMode monitorMode() const { return m_monitorMode; }
    void setMonitorMode(MonitorMode mode);

    // Loads the panel QML component and creates panels for the selected screens.
    bool start();

    // Closes and deletes all panels. Safe to call more than once.
    void shutdown();

    int panelCount() const { return m_entries.size(); }
    QList<OverlayWindow *> panels() const;
    QList<BackgroundWindow *> backgrounds() const;

    static QString describeScreen(QScreen *screen);

signals:
    void monitorModeChanged();
    void quitRequested();

private slots:
    void syncPanels();
    void handleScreenAdded(QScreen *screen);
    void handleScreenRemoved(QScreen *screen);
    void handlePrimaryScreenChanged(QScreen *screen);

private:
    struct Entry
    {
        QPointer<OverlayWindow> panel;
        QPointer<BackgroundWindow> background;
        QPointer<QScreen> screen;
    };

    OverlayWindow *createPanel(QScreen *screen);
    BackgroundWindow *createBackground(QScreen *screen);
    void destroyEntry(int index);
    int indexForScreen(QScreen *screen) const;

    QQmlEngine *m_engine = nullptr;
    QQmlComponent *m_component = nullptr;
    QQmlComponent *m_backgroundComponent = nullptr;
    MonitorMode m_monitorMode = MonitorMode::All;
    QList<Entry> m_entries;
    bool m_started = false;
    bool m_shuttingDown = false;
};

} // namespace Hyprora::App
