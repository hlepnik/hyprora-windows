// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "app/PanelManager.h"

#include "platform/windows/qml/BackgroundWindow.h"
#include "platform/windows/qml/OverlayWindow.h"

#include <QDebug>
#include <QGuiApplication>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QScreen>
#include <QVariant>
#include <QVariantMap>

namespace Hyprora::App {

PanelManager::PanelManager(QQmlEngine *engine, QObject *parent)
    : QObject(parent)
    , m_engine(engine)
{
    Q_ASSERT(m_engine);

    connect(qGuiApp, &QGuiApplication::screenAdded, this, &PanelManager::handleScreenAdded);
    connect(qGuiApp, &QGuiApplication::screenRemoved, this, &PanelManager::handleScreenRemoved);
    connect(qGuiApp, &QGuiApplication::primaryScreenChanged, this, &PanelManager::handlePrimaryScreenChanged);
}

PanelManager::~PanelManager()
{
    shutdown();
    delete m_component;
    m_component = nullptr;
    delete m_backgroundComponent;
    m_backgroundComponent = nullptr;
}

QString PanelManager::describeScreen(QScreen *screen)
{
    if (!screen)
        return QStringLiteral("<null>");
    const QRect g = screen->geometry();
    const QRect a = screen->availableGeometry();
    return QStringLiteral(
               "name=\"%1\" geometry=(%2,%3 %4x%5) availableGeometry=(%6,%7 %8x%9) "
               "dpr=%10 logicalDpi=%11 physicalDpi=%12 primary=%13")
        .arg(screen->name())
        .arg(g.x())
        .arg(g.y())
        .arg(g.width())
        .arg(g.height())
        .arg(a.x())
        .arg(a.y())
        .arg(a.width())
        .arg(a.height())
        .arg(screen->devicePixelRatio(), 0, 'f', 2)
        .arg(screen->logicalDotsPerInch(), 0, 'f', 2)
        .arg(screen->physicalDotsPerInch(), 0, 'f', 2)
        .arg(screen == QGuiApplication::primaryScreen() ? QStringLiteral("true") : QStringLiteral("false"));
}

void PanelManager::setMonitorMode(MonitorMode mode)
{
    if (m_monitorMode == mode)
        return;
    m_monitorMode = mode;
    emit monitorModeChanged();
    qInfo().noquote() << QStringLiteral("[PanelManager] monitorMode changed to %1")
                             .arg(mode == MonitorMode::Primary ? QStringLiteral("primary") : QStringLiteral("all"));
    syncPanels();
}

bool PanelManager::start()
{
    if (m_started)
        return true;

    m_component = new QQmlComponent(m_engine, this);
    m_component->loadFromModule(QStringLiteral("Hyprora.Ui"), QStringLiteral("PanelSurface"));
    if (m_component->isError()) {
        for (const QQmlError &error : m_component->errors())
            qCritical().noquote() << QStringLiteral("[PanelManager] QML load error: %1").arg(error.toString());
        return false;
    }
    if (!m_component->isReady()) {
        qCritical().noquote() << QStringLiteral("[PanelManager] panel component is not ready (status=%1)")
                                     .arg(static_cast<int>(m_component->status()));
        return false;
    }

    m_backgroundComponent = new QQmlComponent(m_engine, this);
    m_backgroundComponent->loadFromModule(QStringLiteral("Hyprora.Ui"), QStringLiteral("BackgroundSurface"));
    if (m_backgroundComponent->isError()) {
        for (const QQmlError &error : m_backgroundComponent->errors())
            qCritical().noquote() << QStringLiteral("[PanelManager] background QML load error: %1").arg(error.toString());
        return false;
    }
    if (!m_backgroundComponent->isReady()) {
        qCritical().noquote() << QStringLiteral("[PanelManager] background component is not ready (status=%1)")
                                     .arg(static_cast<int>(m_backgroundComponent->status()));
        return false;
    }

    m_started = true;
    qInfo().noquote() << QStringLiteral("[PanelManager] started, monitorMode=%1")
                             .arg(m_monitorMode == MonitorMode::Primary ? QStringLiteral("primary") : QStringLiteral("all"));
    const QList<QScreen *> screens = QGuiApplication::screens();
    qInfo().noquote() << QStringLiteral("[PanelManager] screens=%1").arg(screens.size());
    for (QScreen *screen : screens)
        qInfo().noquote() << QStringLiteral("[PanelManager] screen %1").arg(describeScreen(screen));

    syncPanels();
    return true;
}

void PanelManager::shutdown()
{
    if (m_shuttingDown && m_entries.isEmpty())
        return;
    m_shuttingDown = true;
    qInfo().noquote() << QStringLiteral("[PanelManager] shutdown, closing %1 panel(s)").arg(m_entries.size());
    while (!m_entries.isEmpty())
        destroyEntry(m_entries.size() - 1);
}

QList<OverlayWindow *> PanelManager::panels() const
{
    QList<OverlayWindow *> result;
    result.reserve(m_entries.size());
    for (const Entry &entry : m_entries) {
        if (entry.panel)
            result.append(entry.panel);
    }
    return result;
}

QList<BackgroundWindow *> PanelManager::backgrounds() const
{
    QList<BackgroundWindow *> result;
    result.reserve(m_entries.size());
    for (const Entry &entry : m_entries) {
        if (entry.background)
            result.append(entry.background);
    }
    return result;
}

int PanelManager::indexForScreen(QScreen *screen) const
{
    for (int i = 0; i < m_entries.size(); ++i) {
        if (m_entries.at(i).screen == screen)
            return i;
    }
    return -1;
}

void PanelManager::handleScreenAdded(QScreen *screen)
{
    qInfo().noquote() << QStringLiteral("[PanelManager] screenAdded %1").arg(describeScreen(screen));
    syncPanels();
}

void PanelManager::handleScreenRemoved(QScreen *screen)
{
    qInfo().noquote() << QStringLiteral("[PanelManager] screenRemoved %1")
                             .arg(screen ? screen->name() : QStringLiteral("<null>"));
    for (int i = m_entries.size() - 1; i >= 0; --i) {
        const Entry &entry = m_entries.at(i);
        if (entry.screen.isNull() || entry.screen == screen || entry.panel.isNull())
            destroyEntry(i);
    }
    syncPanels();
}

void PanelManager::handlePrimaryScreenChanged(QScreen *screen)
{
    qInfo().noquote() << QStringLiteral("[PanelManager] primaryScreenChanged %1").arg(describeScreen(screen));
    syncPanels();
}

void PanelManager::syncPanels()
{
    if (!m_started || m_shuttingDown)
        return;

    QList<QScreen *> desired;
    if (m_monitorMode == MonitorMode::Primary) {
        if (QScreen *primary = QGuiApplication::primaryScreen())
            desired.append(primary);
    } else {
        desired = QGuiApplication::screens();
    }

    // Remove panels whose screen disappeared, is no longer selected, or whose
    // QML object was destroyed externally.
    for (int i = m_entries.size() - 1; i >= 0; --i) {
        const Entry &entry = m_entries.at(i);
        QScreen *target = entry.screen;
        const bool keep = entry.panel && target && desired.contains(target);
        if (!keep)
            destroyEntry(i);
    }

    // Defensive duplicate cleanup: exactly one panel per selected screen.
    for (int i = m_entries.size() - 1; i >= 0; --i) {
        const Entry &entry = m_entries.at(i);
        for (int j = 0; j < i; ++j) {
            if (m_entries.at(j).screen == entry.screen) {
                qWarning().noquote() << QStringLiteral("[PanelManager] duplicate panel detected for screen, removing one");
                destroyEntry(i);
                break;
            }
        }
    }

    for (QScreen *screen : desired) {
        const int index = indexForScreen(screen);
        if (index < 0 || !m_entries.at(index).background)
            createBackground(screen);
        const int panelIndex = indexForScreen(screen);
        if (panelIndex < 0 || !m_entries.at(panelIndex).panel)
            createPanel(screen);
    }

    qInfo().noquote()
        << QStringLiteral("[PanelManager] sync done mode=%1 screens=%2 panels=%3")
               .arg(m_monitorMode == MonitorMode::Primary ? QStringLiteral("primary") : QStringLiteral("all"))
               .arg(desired.size())
               .arg(m_entries.size());
}

BackgroundWindow *PanelManager::createBackground(QScreen *screen)
{
    if (!m_backgroundComponent || !screen)
        return nullptr;

    const int existingIndex = indexForScreen(screen);
    if (existingIndex >= 0 && m_entries.at(existingIndex).background) {
        qWarning().noquote() << QStringLiteral("[PanelManager] background already exists for screen %1").arg(screen->name());
        return m_entries.at(existingIndex).background;
    }

    QVariantMap initialProperties;
    initialProperties.insert(QStringLiteral("targetScreen"), QVariant::fromValue(screen));
    QObject *object = m_backgroundComponent->createWithInitialProperties(initialProperties);
    if (!object) {
        qCritical().noquote() << QStringLiteral("[PanelManager] failed to create background for screen %1: %2")
                                     .arg(screen->name(), m_backgroundComponent->errorString());
        return nullptr;
    }

    auto *background = qobject_cast<BackgroundWindow *>(object);
    if (!background) {
        qCritical().noquote() << QStringLiteral("[PanelManager] QML background root is not a BackgroundWindow for screen %1 (got %2)")
                                     .arg(screen->name(), QString::fromLatin1(object->metaObject()->className()));
        delete object;
        return nullptr;
    }

    QQmlEngine::setObjectOwnership(background, QQmlEngine::CppOwnership);
    if (existingIndex >= 0) {
        m_entries[existingIndex].background = background;
    } else {
        m_entries.append(Entry{nullptr, background, screen});
    }
    qInfo().noquote() << QStringLiteral("[PanelManager] created background for screen %1")
                             .arg(describeScreen(screen));

    background->prepareForShow();
    background->show();
    return background;
}

OverlayWindow *PanelManager::createPanel(QScreen *screen)
{
    if (!m_component || !screen)
        return nullptr;

    const int existingIndex = indexForScreen(screen);
    if (existingIndex >= 0 && m_entries.at(existingIndex).panel) {
        qWarning().noquote() << QStringLiteral("[PanelManager] panel already exists for screen %1").arg(screen->name());
        return m_entries.at(existingIndex).panel;
    }

    QVariantMap initialProperties;
    initialProperties.insert(QStringLiteral("targetScreen"), QVariant::fromValue(screen));
    QObject *object = m_component->createWithInitialProperties(initialProperties);
    if (!object) {
        qCritical().noquote() << QStringLiteral("[PanelManager] failed to create panel for screen %1: %2")
                                     .arg(screen->name(), m_component->errorString());
        return nullptr;
    }

    auto *panel = qobject_cast<OverlayWindow *>(object);
    if (!panel) {
        qCritical().noquote() << QStringLiteral("[PanelManager] QML root is not a shell window for screen %1 (got %2)")
                                     .arg(screen->name(), QString::fromLatin1(object->metaObject()->className()));
        delete object;
        return nullptr;
    }

    QQmlEngine::setObjectOwnership(panel, QQmlEngine::CppOwnership);
    connect(panel, &OverlayWindow::closeRequested, this, &PanelManager::quitRequested);

    if (existingIndex >= 0) {
        m_entries[existingIndex].panel = panel;
    } else {
        m_entries.append(Entry{panel, nullptr, screen});
    }
    qInfo().noquote() << QStringLiteral("[PanelManager] created panel for screen %1 (panelCount=%2)")
                             .arg(describeScreen(screen))
                             .arg(m_entries.size());

    panel->prepareForShow();
    panel->show();

    return panel;
}

void PanelManager::destroyEntry(int index)
{
    if (index < 0 || index >= m_entries.size())
        return;
    Entry entry = m_entries.takeAt(index);
    if (entry.panel) {
        qInfo().noquote()
            << QStringLiteral("[PanelManager] destroying panel for screen %1 (remaining=%2)")
                   .arg(entry.screen ? entry.screen->name() : QStringLiteral("<removed>"))
                   .arg(m_entries.size());
        entry.panel->hide();
        delete entry.panel;
    }
    if (entry.background) {
        qInfo().noquote()
            << QStringLiteral("[PanelManager] destroying background for screen %1")
                   .arg(entry.screen ? entry.screen->name() : QStringLiteral("<removed>"));
        entry.background->hide();
        delete entry.background;
    }
}

} // namespace Hyprora::App
