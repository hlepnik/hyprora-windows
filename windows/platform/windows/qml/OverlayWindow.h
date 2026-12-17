// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#pragma once

#include <QColor>
#include <QMetaObject>
#include <QPointer>
#include <QQuickWindow>
#include <QRegion>
#include <QScreen>
#include <QVariantList>
#include <QVector>
#include <QtQml/qqmlregistration.h>

class QScreen;

// Hyprora.Ui.OverlayWindow
//
// Full-screen, transparent, non-activating topmost window used to host
// Hyprstack popouts and drawers above the 60 DIP bar window.  It is
// click-through everywhere except the rectangles listed in `maskRects`
// (logical pixels relative to the window): those are applied as the native
// window region, so clicks outside the active popout/drawer reach the
// desktop or application underneath.  An empty mask hides the window.
class OverlayWindow : public QQuickWindow
{
    Q_OBJECT
    QML_NAMED_ELEMENT(OverlayWindow)

    Q_PROPERTY(QScreen *targetScreen READ targetScreen WRITE setTargetScreen NOTIFY targetScreenChanged FINAL)
    Q_PROPERTY(QVariantList maskRects READ maskRects WRITE setMaskRects NOTIFY maskRectsChanged FINAL)
    Q_PROPERTY(QVariantList maskSubtractRects READ maskSubtractRects WRITE setMaskSubtractRects NOTIFY maskSubtractRectsChanged FINAL)
    Q_PROPERTY(bool maskFullScreen READ maskFullScreen WRITE setMaskFullScreen NOTIFY maskFullScreenChanged FINAL)
    Q_PROPERTY(bool keyboardFocusActive READ keyboardFocusActive NOTIFY keyboardFocusActiveChanged FINAL)

public:
    explicit OverlayWindow(QQuickWindow *parent = nullptr);
    ~OverlayWindow() override;

    QScreen *targetScreen() const { return m_targetScreen; }
    void setTargetScreen(QScreen *screen);

    QVariantList maskRects() const { return m_maskRects; }
    void setMaskRects(const QVariantList &rects);

    QVariantList maskSubtractRects() const { return m_maskSubtractRects; }
    void setMaskSubtractRects(const QVariantList &rects);

    bool maskFullScreen() const { return m_maskFullScreen; }
    void setMaskFullScreen(bool full);
    bool keyboardFocusActive() const { return m_keyboardFocusActive; }

    Q_INVOKABLE void prepareForShow();
    Q_INVOKABLE void requestClose();
    // Keyboard drawers (launcher, session, dashboard, sidebar) temporarily
    // take foreground activation; releaseKeyboardFocus() restores the window
    // that was active before and re-enables click-through.
    Q_INVOKABLE bool acquireKeyboardFocus();
    Q_INVOKABLE void releaseKeyboardFocus();

signals:
    void maskRectsChanged();
    void maskSubtractRectsChanged();
    void maskFullScreenChanged();
    void targetScreenChanged();
    void keyboardFocusActiveChanged();
    void closeRequested();
    // Emitted for every global mouse button press while the overlay exists,
    // including presses that pass through the transparent desktop hole.
    void globalMousePressed(qreal x, qreal y, int button);

protected:
    void showEvent(QShowEvent *event) override;
    bool event(QEvent *event) override;

private:
    void applyGeometry(const QString &reason);
    void applyNativeStyle(const QString &reason);
    void applyMask();
    void syncScreenConnections(QScreen *screen);

    QPointer<QScreen> m_targetScreen;
    QVariantList m_maskRects;
    QVariantList m_maskSubtractRects;
    bool m_maskFullScreen = false;
    QRegion m_lastRegion;
    bool m_hasLastRegion = false;
    bool m_styleApplied = false;
    bool m_ready = false;
    bool m_keyboardFocusActive = false;
    quintptr m_previousForeground = 0;
    quintptr m_connectedScreenId = 0;
    QVector<QMetaObject::Connection> m_screenConnections;
};
