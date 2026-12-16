// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

// Windows compatibility types for Quickshell.Wayland.  The shell is a single
// overlay window on Windows, so layer-shell keyboard focus requests are
// accepted and ignored; the enums keep the original property bindings and
// popup anchor expressions working unchanged.

class Edges : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("Edges is an enum namespace.")
public:
    enum Flags {
        None = 0,
        Top = 1,
        Bottom = 2,
        Left = 4,
        Right = 8
    };
    Q_ENUM(Flags)
};

class WlrKeyboardFocus : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("WlrKeyboardFocus is an enum namespace.")
public:
    enum Focus {
        None = 0,
        Exclusive = 1,
        OnDemand = 2,
        ExclusiveOnDemand = 3
    };
    Q_ENUM(Focus)
};

class WlrLayershell : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(WlrLayershell)
    QML_SINGLETON
    Q_PROPERTY(int keyboardFocus READ keyboardFocus WRITE setKeyboardFocus NOTIFY keyboardFocusChanged FINAL)
    Q_PROPERTY(int layer READ layer WRITE setLayer NOTIFY layerChanged FINAL)
public:
    explicit WlrLayershell(QObject *parent = nullptr) : QObject(parent) {}
    int keyboardFocus() const { return m_keyboardFocus; }
    void setKeyboardFocus(int value)
    {
        if (m_keyboardFocus == value)
            return;
        m_keyboardFocus = value;
        emit keyboardFocusChanged();
    }
    int layer() const { return m_layer; }
    void setLayer(int value)
    {
        if (m_layer == value)
            return;
        m_layer = value;
        emit layerChanged();
    }
signals:
    void keyboardFocusChanged();
    void layerChanged();
private:
    int m_keyboardFocus = 0;
    int m_layer = 0;
};
