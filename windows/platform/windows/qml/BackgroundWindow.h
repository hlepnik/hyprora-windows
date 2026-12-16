// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#pragma once

#include <QMetaObject>
#include <QPointer>
#include <QQuickWindow>
#include <QScreen>
#include <QVector>
#include <QtQml/qqmlregistration.h>

// Hyprora.Ui.BackgroundWindow
//
// Windows equivalent of the upstream Hyprstack per-screen background layer
// (`modules/background/Background.qml`).  It is a full-screen, click-through,
// non-activating window parked at the bottom of the normal window z-order:
// desktop icons remain reachable through it, normal application windows cover
// it, and the topmost shell overlay reveals it through the desktop frame hole.
class BackgroundWindow : public QQuickWindow
{
    Q_OBJECT
    QML_NAMED_ELEMENT(BackgroundWindow)

    Q_PROPERTY(QScreen *targetScreen READ targetScreen WRITE setTargetScreen NOTIFY targetScreenChanged FINAL)

public:
    explicit BackgroundWindow(QQuickWindow *parent = nullptr);

    QScreen *targetScreen() const { return m_targetScreen; }
    void setTargetScreen(QScreen *screen);

    Q_INVOKABLE void prepareForShow();

signals:
    void targetScreenChanged();

protected:
    void showEvent(QShowEvent *event) override;
    bool event(QEvent *event) override;

private:
    void applyGeometry(const QString &reason);
    void applyNativeStyle(const QString &reason);
    void syncScreenConnections(QScreen *screen);

    QPointer<QScreen> m_targetScreen;
    bool m_styleApplied = false;
    bool m_ready = false;
    quintptr m_connectedScreenId = 0;
    QVector<QMetaObject::Connection> m_screenConnections;
};
