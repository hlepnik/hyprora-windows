// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "platform/windows/qml/BackgroundWindow.h"

#include "platform/windows/WindowStyle.h"

#include <QDebug>
#include <QEvent>
#include <QGuiApplication>
#include <QMetaObject>
#include <QScreen>
#include <QShowEvent>

using Hyprora::Platform::Windows::applyBackgroundWindowStyle;

BackgroundWindow::BackgroundWindow(QQuickWindow *parent)
    : QQuickWindow(parent)
{
    setFlags(Qt::FramelessWindowHint | Qt::WindowDoesNotAcceptFocus | Qt::WindowStaysOnBottomHint);
    setColor(QColor(Qt::black));
    setTitle(QStringLiteral("Hyprora Background"));

    connect(this, &QWindow::screenChanged, this, [this](QScreen *screen) {
        syncScreenConnections(screen);
        applyGeometry(QStringLiteral("screen changed"));
    });
    connect(this, &QQuickWindow::devicePixelRatioChanged, this, [this]() {
        applyGeometry(QStringLiteral("devicePixelRatio changed"));
    });
}

void BackgroundWindow::setTargetScreen(QScreen *target)
{
    if (m_targetScreen == target)
        return;
    m_targetScreen = target;
    emit targetScreenChanged();
    syncScreenConnections(target);
    applyGeometry(QStringLiteral("target screen changed"));
}

void BackgroundWindow::prepareForShow()
{
    m_ready = true;
    syncScreenConnections(screen());
    applyGeometry(QStringLiteral("prepare"));
}

void BackgroundWindow::showEvent(QShowEvent *event)
{
    QQuickWindow::showEvent(event);
    applyGeometry(QStringLiteral("show"));
    applyNativeStyle(QStringLiteral("show"));
}

bool BackgroundWindow::event(QEvent *event)
{
    const QEvent::Type type = event->type();
    if (type == QEvent::WinIdChange) {
        m_styleApplied = false;
        const bool result = QQuickWindow::event(event);
        if (isVisible()) {
            applyGeometry(QStringLiteral("winId changed"));
            applyNativeStyle(QStringLiteral("winId changed"));
        }
        return result;
    }
    if (type == QEvent::DevicePixelRatioChange) {
        const bool result = QQuickWindow::event(event);
        applyGeometry(QStringLiteral("devicePixelRatio changed"));
        return result;
    }
    return QQuickWindow::event(event);
}

void BackgroundWindow::syncScreenConnections(QScreen *target)
{
    if (m_connectedScreenId == reinterpret_cast<quintptr>(target))
        return;
    for (const QMetaObject::Connection &connection : std::as_const(m_screenConnections))
        QObject::disconnect(connection);
    m_screenConnections.clear();
    m_connectedScreenId = reinterpret_cast<quintptr>(target);
    if (!target)
        return;
    m_screenConnections.append(connect(target, &QScreen::geometryChanged, this, [this](const QRect &) {
        applyGeometry(QStringLiteral("screen geometryChanged"));
        // Re-assert the bottom of the z-order after a geometry change.
        applyNativeStyle(QStringLiteral("screen geometryChanged"));
    }));
    m_screenConnections.append(connect(target, &QScreen::logicalDotsPerInchChanged, this, [this](qreal) {
        applyGeometry(QStringLiteral("screen dpi changed"));
    }));
}

void BackgroundWindow::applyGeometry(const QString &reason)
{
    Q_UNUSED(reason);
    QScreen *target = m_targetScreen ? m_targetScreen.data() : (screen() ? screen() : QGuiApplication::primaryScreen());
    if (!target)
        return;
    const QRect targetGeometry = target->geometry();
    if (geometry() != targetGeometry)
        setGeometry(targetGeometry);
}

void BackgroundWindow::applyNativeStyle(const QString &reason)
{
    if (!m_ready)
        return;
    QString error;
    if (!applyBackgroundWindowStyle(reinterpret_cast<void *>(winId()), &error)) {
        qWarning().noquote() << QStringLiteral("[BackgroundWindow] failed to apply native style (%1): %2")
                                    .arg(reason, error);
        return;
    }
    m_styleApplied = true;
}
