// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "platform/windows/qml/OverlayWindow.h"

#include "platform/windows/WindowStyle.h"

#include <QBitmap>
#include <QDebug>
#include <QCursor>
#include <QCoreApplication>
#include <QSet>
#include <QPointer>
#include <QEvent>
#include <QGuiApplication>
#include <QMetaObject>
#include <QPainter>
#include <QPainterPath>
#include <QRectF>
#include <QScreen>
#include <QShowEvent>
#include <QVariantMap>
#include <QVector>
#include <cmath>

#ifdef Q_OS_WIN
#include <windows.h>
#endif

using Hyprora::Platform::Windows::applyPanelWindowStyle;

namespace {

// Exact rounded-rectangle region used for the desktop frame hole: the input
// region follows the same radius as the SDF frame (Config.border.rounding).
QRegion roundedRectRegion(const QRectF &rect, qreal radius)
{
    if (rect.width() <= 0 || rect.height() <= 0)
        return {};
    const int left = static_cast<int>(std::floor(rect.x()));
    const int top = static_cast<int>(std::floor(rect.y()));
    const int right = static_cast<int>(std::ceil(rect.x() + rect.width()));
    const int bottom = static_cast<int>(std::ceil(rect.y() + rect.height()));
    const QRect bounds(left, top, right - left, bottom - top);
    if (radius <= 0.0)
        return QRegion(bounds);
    const qreal maxRadius = std::min(rect.width(), rect.height()) * 0.5;
    radius = std::min(radius, maxRadius);
    if (radius < 0.5)
        return QRegion(bounds);

    QBitmap bitmap(bounds.size());
    bitmap.clear();
    QPainter painter(&bitmap);
    painter.setRenderHint(QPainter::Antialiasing, false);
    painter.setBrush(Qt::color1);
    painter.setPen(Qt::NoPen);
    QPainterPath path;
    path.addRoundedRect(QRectF(rect.x() - left, rect.y() - top, rect.width(), rect.height()), radius, radius);
    painter.fillPath(path, Qt::color1);
    painter.end();
    const QRegion region(bitmap);
    return region.translated(left, top);
}

#ifdef Q_OS_WIN
QSet<OverlayWindow *> s_overlayWindows;
HHOOK s_mouseHook = nullptr;

LRESULT CALLBACK hyproraOverlayMouseProc(int code, WPARAM wParam, LPARAM lParam)
{
    if (code == HC_ACTION && (wParam == WM_LBUTTONDOWN || wParam == WM_RBUTTONDOWN || wParam == WM_MBUTTONDOWN)) {
        const int qtButton = wParam == WM_LBUTTONDOWN ? 1 : wParam == WM_RBUTTONDOWN ? 2 : 4;
        const QPoint globalPos = QCursor::pos();
        const QList<OverlayWindow *> windows = s_overlayWindows.values();
        for (OverlayWindow *window : windows) {
            if (!window)
                continue;
            QPointer<OverlayWindow> guard(window);
            QMetaObject::invokeMethod(window, [guard, globalPos, qtButton]() {
                if (!guard)
                    return;
                const QPointF local = guard->mapFromGlobal(QPointF(globalPos));
                emit guard->globalMousePressed(local.x(), local.y(), qtButton);
            }, Qt::QueuedConnection);
        }
    }
    return CallNextHookEx(s_mouseHook, code, wParam, lParam);
}
#endif

} // namespace

OverlayWindow::OverlayWindow(QQuickWindow *parent)
    : QQuickWindow(parent)
{
    setFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint | Qt::WindowDoesNotAcceptFocus);
    setColor(Qt::transparent);
    setTitle(QStringLiteral("Hyprora Overlay"));

    connect(this, &QWindow::screenChanged, this, [this](QScreen *screen) {
        syncScreenConnections(screen);
        applyGeometry(QStringLiteral("screen changed"));
    });
    connect(this, &QQuickWindow::devicePixelRatioChanged, this, [this]() {
        applyGeometry(QStringLiteral("devicePixelRatio changed"));
    });
#ifdef Q_OS_WIN
    s_overlayWindows.insert(this);
    if (!s_mouseHook && QCoreApplication::instance()) {
        s_mouseHook = SetWindowsHookExW(WH_MOUSE_LL, hyproraOverlayMouseProc, GetModuleHandleW(nullptr), 0);
    }
#endif
}

OverlayWindow::~OverlayWindow()
{
#ifdef Q_OS_WIN
    s_overlayWindows.remove(this);
    if (s_overlayWindows.isEmpty() && s_mouseHook) {
        UnhookWindowsHookEx(s_mouseHook);
        s_mouseHook = nullptr;
    }
#endif
}

void OverlayWindow::setTargetScreen(QScreen *target)
{
    if (m_targetScreen == target)
        return;
    m_targetScreen = target;
    emit targetScreenChanged();
    syncScreenConnections(target);
    applyGeometry(QStringLiteral("target screen changed"));
}

void OverlayWindow::setMaskRects(const QVariantList &rects)
{
    if (m_maskRects == rects)
        return;
    m_maskRects = rects;
    emit maskRectsChanged();
    applyMask();
}

void OverlayWindow::setMaskSubtractRects(const QVariantList &rects)
{
    if (m_maskSubtractRects == rects)
        return;
    m_maskSubtractRects = rects;
    emit maskSubtractRectsChanged();
    applyMask();
}

void OverlayWindow::setMaskFullScreen(bool full)
{
    if (m_maskFullScreen == full)
        return;
    m_maskFullScreen = full;
    emit maskFullScreenChanged();
    applyMask();
}

void OverlayWindow::requestClose()
{
    emit closeRequested();
}

bool OverlayWindow::acquireKeyboardFocus()
{
#ifdef Q_OS_WIN
    const HWND hwnd = reinterpret_cast<HWND>(winId());
    if (!hwnd)
        return false;
    if (!m_keyboardFocusActive) {
        const HWND previous = GetForegroundWindow();
        m_previousForeground = (previous && previous != hwnd)
            ? reinterpret_cast<quintptr>(previous) : 0;
        LONG_PTR exStyle = GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
        exStyle &= ~static_cast<LONG_PTR>(WS_EX_NOACTIVATE);
        SetWindowLongPtrW(hwnd, GWL_EXSTYLE, exStyle);
        m_keyboardFocusActive = true;
        emit keyboardFocusActiveChanged();
    }
    SetWindowPos(hwnd, HWND_TOPMOST, 0, 0, 0, 0,
                 SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_FRAMECHANGED);
    const HWND foreground = GetForegroundWindow();
    const DWORD foregroundThread = foreground ? GetWindowThreadProcessId(foreground, nullptr) : 0;
    const DWORD currentThread = GetCurrentThreadId();
    const bool attached = foregroundThread && foregroundThread != currentThread
        && AttachThreadInput(currentThread, foregroundThread, TRUE);
    BringWindowToTop(hwnd);
    SetForegroundWindow(hwnd);
    SetActiveWindow(hwnd);
    SetFocus(hwnd);
    if (attached)
        AttachThreadInput(currentThread, foregroundThread, FALSE);
    return GetForegroundWindow() == hwnd;
#else
    return false;
#endif
}

void OverlayWindow::releaseKeyboardFocus()
{
#ifdef Q_OS_WIN
    if (!m_keyboardFocusActive)
        return;
    const HWND hwnd = reinterpret_cast<HWND>(winId());
    if (hwnd) {
        LONG_PTR exStyle = GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
        exStyle |= static_cast<LONG_PTR>(WS_EX_NOACTIVATE);
        SetWindowLongPtrW(hwnd, GWL_EXSTYLE, exStyle);
    }
    const HWND previous = reinterpret_cast<HWND>(m_previousForeground);
    m_previousForeground = 0;
    if (previous && IsWindow(previous))
        SetForegroundWindow(previous);
    m_keyboardFocusActive = false;
    emit keyboardFocusActiveChanged();
#endif
}

void OverlayWindow::prepareForShow()
{
    m_ready = true;
    syncScreenConnections(screen());
    applyGeometry(QStringLiteral("prepare"));
    applyMask();
}

void OverlayWindow::showEvent(QShowEvent *event)
{
    QQuickWindow::showEvent(event);
    applyGeometry(QStringLiteral("show"));
    applyNativeStyle(QStringLiteral("show"));
}

bool OverlayWindow::event(QEvent *event)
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

void OverlayWindow::syncScreenConnections(QScreen *target)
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
    }));
    m_screenConnections.append(connect(target, &QScreen::availableGeometryChanged, this, [this](const QRect &) {
        applyGeometry(QStringLiteral("screen availableGeometryChanged"));
    }));
    m_screenConnections.append(connect(target, &QScreen::logicalDotsPerInchChanged, this, [this](qreal) {
        applyGeometry(QStringLiteral("screen dpi changed"));
    }));
}

void OverlayWindow::applyGeometry(const QString &reason)
{
    Q_UNUSED(reason);
    QScreen *target = m_targetScreen ? m_targetScreen.data() : (screen() ? screen() : QGuiApplication::primaryScreen());
    if (!target)
        return;
    // Host the frame and bar inside the Windows work area so the Stacking bar
    // and the bottom frame edge sit above the taskbar instead of underneath it
    // (the P1.2 PanelWindow sat at availableGeometry as well).
    const QRect targetGeometry = target->availableGeometry();
    if (geometry() != targetGeometry)
        setGeometry(targetGeometry);
}

void OverlayWindow::applyNativeStyle(const QString &reason)
{
    if (m_styleApplied)
        return;
    QString error;
    if (!applyPanelWindowStyle(reinterpret_cast<void *>(winId()), &error)) {
        qWarning().noquote() << QStringLiteral("[OverlayWindow] failed to apply native style (%1): %2")
                                    .arg(reason, error);
        return;
    }
    m_styleApplied = true;
}

void OverlayWindow::applyMask()
{
    if (!m_ready)
        return;

    QRegion region;
    if (m_maskFullScreen) {
        if (width() > 0 && height() > 0)
            region = QRegion(0, 0, width(), height());
        if (region.isEmpty()) {
            QScreen *target = m_targetScreen ? m_targetScreen.data()
                                             : (screen() ? screen() : QGuiApplication::primaryScreen());
            if (target) {
                const QRect g = target->availableGeometry();
                region = QRegion(0, 0, g.width(), g.height());
            }
        }
    }
    // Subtract the desktop hole first, then add back open panels: panels sit
    // inside the hole and must remain interactive.
    for (const QVariant &value : std::as_const(m_maskSubtractRects)) {
        const QVariantMap map = value.toMap();
        QRectF rect;
        if (map.contains(QStringLiteral("rect"))) {
            rect = map.value(QStringLiteral("rect")).toRectF();
        } else {
            rect = QRectF(map.value(QStringLiteral("x")).toReal(),
                          map.value(QStringLiteral("y")).toReal(),
                          map.value(QStringLiteral("width")).toReal(),
                          map.value(QStringLiteral("height")).toReal());
        }
        const qreal radius = map.value(QStringLiteral("radius"), 0.0).toReal();
        region -= roundedRectRegion(rect, radius);
    }
    for (const QVariant &value : std::as_const(m_maskRects)) {
        const QRectF rect = value.toRectF();
        if (rect.width() <= 0 || rect.height() <= 0)
            continue;
        const int left = static_cast<int>(std::floor(rect.x()));
        const int top = static_cast<int>(std::floor(rect.y()));
        const int right = static_cast<int>(std::ceil(rect.x() + rect.width()));
        const int bottom = static_cast<int>(std::ceil(rect.y() + rect.height()));
        region += QRect(left, top, right - left, bottom - top);
    }

    if (m_hasLastRegion && region == m_lastRegion) {
        // Geometry unchanged.
    } else {
        m_lastRegion = region;
        m_hasLastRegion = true;
        if (region.isEmpty())
            setMask(QRegion());
        else
            setMask(region);
    }

    if (region.isEmpty()) {
        if (isVisible())
            hide();
        return;
    }
    if (!isVisible()) {
        syncScreenConnections(screen());
        applyGeometry(QStringLiteral("mask show"));
        setVisible(true);
        applyNativeStyle(QStringLiteral("mask show"));
    }
}
