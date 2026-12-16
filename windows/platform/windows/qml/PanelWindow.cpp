// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "platform/windows/qml/PanelWindow.h"

#include "platform/windows/WindowStyle.h"

#include <QCloseEvent>
#include <QDebug>
#include <QEvent>
#include <QGuiApplication>
#include <QScreen>
#include <QShowEvent>

using Hyprora::Platform::Windows::applyPanelWindowStyle;
using Hyprora::Platform::Windows::describeStyleInfo;
using Hyprora::Platform::Windows::queryPanelWindowStyle;

PanelWindow::PanelWindow(QQuickWindow *parent)
    : QQuickWindow(parent)
{
    setFlags(Qt::FramelessWindowHint
             | Qt::WindowStaysOnTopHint
             | Qt::WindowDoesNotAcceptFocus);
    setTitle(QStringLiteral("Hyprora Panel"));

    connect(this, &QWindow::screenChanged, this, [this](QScreen *screen) {
        syncScreenConnections(screen);
        applyGeometry(QStringLiteral("screen changed"));
        qInfo().noquote() << QStringLiteral("[PanelWindow] screen changed to %1")
                                 .arg(screen ? screen->name() : QStringLiteral("<null>"));
    });

    connect(this, &QQuickWindow::devicePixelRatioChanged, this, [this]() {
        applyGeometry(QStringLiteral("devicePixelRatio changed"));
    });
}

PanelWindow::~PanelWindow() = default;

void PanelWindow::setHeightLogical(int value)
{
    const int clamped = qBound(24, value, 128);
    if (clamped != value) {
        qWarning().noquote() << QStringLiteral("[PanelWindow] heightLogical=%1 out of range, clamped to %2")
                                    .arg(value)
                                    .arg(clamped);
    }
    if (m_heightLogical == clamped)
        return;
    m_heightLogical = clamped;
    emit heightLogicalChanged();
    applyGeometry(QStringLiteral("heightLogical changed"));
}

void PanelWindow::setStackingHeightLogical(int value)
{
    const int clamped = qBound(24, value, 128);
    if (clamped != value) {
        qWarning().noquote() << QStringLiteral("[PanelWindow] stackingHeightLogical=%1 out of range, clamped to %2")
                                    .arg(value)
                                    .arg(clamped);
    }
    if (m_stackingHeightLogical == clamped)
        return;
    m_stackingHeightLogical = clamped;
    emit stackingHeightLogicalChanged();
    applyGeometry(QStringLiteral("stackingHeightLogical changed"));
}

void PanelWindow::setStackingProgress(qreal value)
{
    const qreal clamped = qBound(0.0, value, 1.0);
    if (qFuzzyCompare(m_stackingProgress + 1.0, clamped + 1.0))
        return;
    m_stackingProgress = clamped;
    emit stackingProgressChanged();
    applyGeometry(QStringLiteral("stackingProgress changed"));
}

int PanelWindow::effectiveHeightLogical() const
{
    return qRound(m_heightLogical + (m_stackingHeightLogical - m_heightLogical) * m_stackingProgress);
}

void PanelWindow::setEdge(Edge edge)
{
    if (edge != Top) {
        qWarning().noquote() << QStringLiteral("[PanelWindow] only edge=Top is supported in P1; request ignored");
        return;
    }
    if (m_edge == edge)
        return;
    m_edge = edge;
    emit edgeChanged();
}

void PanelWindow::setReserveWorkArea(bool value)
{
    if (value) {
        qCritical().noquote()
            << QStringLiteral("[PanelWindow] reserveWorkArea=true is forbidden in P1; overlay only, request ignored");
    }
    // The value always remains false; no AppBar or work-area API is called.
}

void PanelWindow::requestClose()
{
    emit closeRequested();
}

void PanelWindow::prepareForShow()
{
    if (QScreen *current = screen())
        syncScreenConnections(current);
    applyGeometry(QStringLiteral("prepare"));
    applyNativeStyle(QStringLiteral("prepare"));
}

void PanelWindow::showEvent(QShowEvent *event)
{
    QQuickWindow::showEvent(event);
    syncScreenConnections(screen());
    applyGeometry(QStringLiteral("show"));
    applyNativeStyle(QStringLiteral("show"));
}

void PanelWindow::closeEvent(QCloseEvent *event)
{
    QQuickWindow::closeEvent(event);
    // A clean window close (WM_CLOSE / Alt+F4 on the panel, or an automated
    // harness closing the host window) asks the application to quit.
    emit closeRequested();
}

bool PanelWindow::event(QEvent *event)
{
    const QEvent::Type type = event->type();

    if (type == QEvent::WinIdChange) {
        m_styleApplied = false;
        const bool result = QQuickWindow::event(event);
        if (isVisible()) {
            syncScreenConnections(screen());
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

void PanelWindow::syncScreenConnections(QScreen *target)
{
    if (m_connectedScreen == target)
        return;

    for (const QMetaObject::Connection &connection : std::as_const(m_screenConnections))
        QObject::disconnect(connection);
    m_screenConnections.clear();
    m_connectedScreen = target;

    if (!target)
        return;

    m_screenConnections.append(connect(target, &QScreen::geometryChanged, this, [this](const QRect &) {
        applyGeometry(QStringLiteral("screen geometryChanged"));
    }));
    m_screenConnections.append(connect(target, &QScreen::availableGeometryChanged, this, [this](const QRect &) {
        applyGeometry(QStringLiteral("screen availableGeometryChanged"));
    }));
    m_screenConnections.append(connect(target, &QScreen::logicalDotsPerInchChanged, this, [this](qreal) {
        applyGeometry(QStringLiteral("screen logicalDotsPerInchChanged"));
    }));
    m_screenConnections.append(connect(target, &QScreen::physicalDotsPerInchChanged, this, [this](qreal) {
        applyGeometry(QStringLiteral("screen physicalDotsPerInchChanged"));
    }));
    m_screenConnections.append(connect(target, &QObject::destroyed, this, [this]() {
        qWarning().noquote() << QStringLiteral("[PanelWindow] target screen was destroyed");
        m_connectedScreen = nullptr;
    }));
}

void PanelWindow::applyGeometry(const QString &reason)
{
    QScreen *target = screen();
    if (!target)
        target = QGuiApplication::primaryScreen();
    if (!target) {
        qWarning().noquote() << QStringLiteral("[PanelWindow] no QScreen available, geometry unchanged");
        return;
    }

    const QRect available = target->availableGeometry();
    const int height = effectiveHeightLogical();
    // 0 = flush with the top edge, 1 = flush with the bottom of the usable
    // desktop area (above the Windows taskbar; the work area is never reserved).
    const int y = available.y() + qRound((available.height() - height) * m_stackingProgress);
    const QRect requested(available.x(), y, available.width(), height);
    const QRect before = geometry();
    if (before != requested)
        setGeometry(requested);

    const auto info = queryPanelWindowStyle(reinterpret_cast<void *>(winId()));
    const QRect actual = geometry();
    qInfo().noquote()
        << QStringLiteral(
               "[PanelWindow] geometry reason=\"%1\" screen=%2 avail=(%3,%4 %5x%6) "
               "requested=(%7,%8 %9x%10) actualLogical=(%11,%12 %13x%14) "
               "physical=(%15,%16 %17x%18) dpr=%19 heightLogical=%20 dpi=%21 "
               "stackProgress=%22 effectiveHeight=%23")
               .arg(reason, target->name())
               .arg(available.x())
               .arg(available.y())
               .arg(available.width())
               .arg(available.height())
               .arg(requested.x())
               .arg(requested.y())
               .arg(requested.width())
               .arg(requested.height())
               .arg(actual.x())
               .arg(actual.y())
               .arg(actual.width())
               .arg(actual.height())
               .arg(info.physicalRect.left)
               .arg(info.physicalRect.top)
               .arg(info.physicalRect.width())
               .arg(info.physicalRect.height())
               .arg(target->devicePixelRatio(), 0, 'f', 2)
               .arg(m_heightLogical)
               .arg(info.dpi)
               .arg(m_stackingProgress, 0, 'f', 3)
               .arg(height);
}

void PanelWindow::applyNativeStyle(const QString &reason)
{
    void *nativeHandle = reinterpret_cast<void *>(winId());
    QString error;
    if (!applyPanelWindowStyle(nativeHandle, &error)) {
        qCritical().noquote() << QStringLiteral("[PanelWindow] failed to apply native style: %1").arg(error);
        return;
    }

    m_styleApplied = true;
    const auto info = queryPanelWindowStyle(nativeHandle);
    qInfo().noquote()
        << QStringLiteral("[PanelWindow] native style reason=\"%1\" %2 reserveWorkArea=false")
               .arg(reason, describeStyleInfo(info));
}
