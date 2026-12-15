// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#pragma once

#include <QMetaObject>
#include <QPointer>
#include <QQuickWindow>
#include <QVector>
#include <QtQml/qqmlregistration.h>

class QScreen;

// Hyprora.Ui.PanelWindow
//
// A frameless, topmost, non-activating overlay panel positioned from
// QScreen::availableGeometry() in Qt device-independent pixels. Win32
// extended styles are applied only to this window's own HWND.
class PanelWindow : public QQuickWindow
{
    Q_OBJECT
    QML_NAMED_ELEMENT(PanelWindow)

    Q_PROPERTY(QScreen *screen READ screen WRITE setScreen NOTIFY screenChanged FINAL)
    Q_PROPERTY(int heightLogical READ heightLogical WRITE setHeightLogical NOTIFY heightLogicalChanged FINAL)
    Q_PROPERTY(Edge edge READ edge WRITE setEdge NOTIFY edgeChanged FINAL)
    Q_PROPERTY(bool reserveWorkArea READ reserveWorkArea WRITE setReserveWorkArea NOTIFY reserveWorkAreaChanged FINAL)

public:
    enum Edge {
        Top = 0,
    };
    Q_ENUM(Edge)

    explicit PanelWindow(QQuickWindow *parent = nullptr);
    ~PanelWindow() override;

    int heightLogical() const { return m_heightLogical; }
    void setHeightLogical(int value);

    Edge edge() const { return m_edge; }
    void setEdge(Edge edge);

    // Overlay-only prototype: this property is always false. Setting true is
    // rejected and logged; AppBar/work-area reservation belongs to P5.
    bool reserveWorkArea() const { return false; }
    void setReserveWorkArea(bool value);

    Q_INVOKABLE void requestClose();

    // Applies the native style and geometry before the first show() so the
    // panel never appears as a normal taskbar window.
    void prepareForShow();

    // Recomputes position and size from QScreen::availableGeometry() in DIP.
    void applyGeometry(const QString &reason);

signals:
    void heightLogicalChanged();
    void edgeChanged();
    void reserveWorkAreaChanged();
    void closeRequested();

protected:
    void showEvent(QShowEvent *event) override;
    bool event(QEvent *event) override;

private:
    void syncScreenConnections(QScreen *screen);
    void applyNativeStyle(const QString &reason);

    int m_heightLogical = 40;
    Edge m_edge = Top;
    bool m_styleApplied = false;
    QPointer<QScreen> m_connectedScreen;
    QVector<QMetaObject::Connection> m_screenConnections;
};
