// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#pragma once

#include <QAbstractListModel>
#include <QHash>
#include <QObject>
#include <QPointer>
#include <QQmlEngine>
#include <QScreen>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

// Windows compatibility layer for the Quickshell QML imports used by the
// original Hyprstack QML.  These classes intentionally implement only the
// public surface that the ported components actually consume.

class ScriptModel : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariantList values READ values WRITE setValues NOTIFY valuesChanged FINAL)
    Q_PROPERTY(int count READ count NOTIFY valuesChanged FINAL)

public:
    explicit ScriptModel(QObject *parent = nullptr);

    QVariantList values() const { return m_values; }
    void setValues(const QVariantList &values);
    int count() const { return static_cast<int>(m_values.size()); }

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

signals:
    void valuesChanged();

private:
    static QVariant plain(const QVariant &value);
    void rebuildRoles();

    QVariantList m_values;
    QHash<int, QByteArray> m_roles;
    QHash<QByteArray, int> m_roleIds;
    int m_modelDataRole = Qt::UserRole + 1;
    int m_nextRole = Qt::UserRole + 2;
};

// Quickshell's `PersistentProperties` is a plain QObject-derived base whose
// properties are declared by the QML component that inherits it.
class PersistentProperties : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString reloadableId READ reloadableId WRITE setReloadableId NOTIFY reloadableIdChanged FINAL)
public:
    explicit PersistentProperties(QObject *parent = nullptr) : QObject(parent) {}

    QString reloadableId() const { return m_reloadableId; }
    void setReloadableId(const QString &id)
    {
        if (m_reloadableId == id)
            return;
        m_reloadableId = id;
        emit reloadableIdChanged();
    }
signals:
    void reloadableIdChanged();
private:
    QString m_reloadableId;
};

// Quickshell's `Singleton` QML base type.
class QmlSingleton : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Singleton)
    Q_CLASSINFO("DefaultProperty", "data")
    Q_PROPERTY(QQmlListProperty<QObject> data READ data NOTIFY dataChanged FINAL)
public:
    explicit QmlSingleton(QObject *parent = nullptr) : QObject(parent) {}
    ~QmlSingleton() override;

    QQmlListProperty<QObject> data();
    void appendChild(QObject *object);

signals:
    void dataChanged();

private:
    QList<QObject *> m_children;
};

// Quickshell's `ShellScreen`: a thin wrapper around a QScreen that is handed
// to the original Hyprstack QML (which expects the ShellScreen type).
class ShellScreen : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(ShellScreen)
    QML_UNCREATABLE("ShellScreen is provided by Hyprora.")

    Q_PROPERTY(QString name READ name NOTIFY changed FINAL)
    Q_PROPERTY(int width READ width NOTIFY changed FINAL)
    Q_PROPERTY(int height READ height NOTIFY changed FINAL)
    Q_PROPERTY(int x READ x NOTIFY changed FINAL)
    Q_PROPERTY(int y READ y NOTIFY changed FINAL)
    Q_PROPERTY(qreal devicePixelRatio READ devicePixelRatio NOTIFY changed FINAL)
    Q_PROPERTY(QObject *screen READ screenObject CONSTANT FINAL)

public:
    explicit ShellScreen(QScreen *screen, QObject *parent = nullptr);

    QString name() const;
    int width() const;
    int height() const;
    int x() const;
    int y() const;
    qreal devicePixelRatio() const;
    QObject *screenObject() const;
    QScreen *qscreen() const { return m_screen; }

signals:
    void changed();

private:
    QPointer<QScreen> m_screen;
};

// Windows data adapter exposed to QML as a singleton `WindowsInfo`
// (import Quickshell).  Polls the real Win32 foreground window and shell
// indicators and owns the ShellScreen wrappers for QGuiApplication screens.
class WindowsInfo : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QVariantList screens READ screens NOTIFY screensChanged FINAL)
    Q_PROPERTY(QString activeWindowTitle READ activeWindowTitle NOTIFY changed FINAL)
    Q_PROPERTY(QString activeWindowClass READ activeWindowClass NOTIFY changed FINAL)
    Q_PROPERTY(QString activeWindowAddress READ activeWindowAddress NOTIFY changed FINAL)
    Q_PROPERTY(int activeWindowPid READ activeWindowPid NOTIFY changed FINAL)
    Q_PROPERTY(bool capsLock READ capsLock NOTIFY changed FINAL)
    Q_PROPERTY(bool numLock READ numLock NOTIFY changed FINAL)
    Q_PROPERTY(QString keyboardLayout READ keyboardLayout NOTIFY changed FINAL)
    Q_PROPERTY(bool hasBattery READ hasBattery NOTIFY changed FINAL)
    Q_PROPERTY(double batteryPercent READ batteryPercent NOTIFY changed FINAL)
    Q_PROPERTY(bool batteryCharging READ batteryCharging NOTIFY changed FINAL)
    Q_PROPERTY(bool onBattery READ onBattery NOTIFY changed FINAL)
    Q_PROPERTY(bool networkConnected READ networkConnected NOTIFY changed FINAL)

public:
    explicit WindowsInfo(QObject *parent = nullptr);

    QVariantList screens() const;
    Q_INVOKABLE QObject *screenFor(QObject *screen);
    Q_INVOKABLE QString env(const QString &name) const;

    QString activeWindowTitle() const { return m_title; }
    QString activeWindowClass() const { return m_class; }
    QString activeWindowAddress() const { return m_address; }
    int activeWindowPid() const { return m_pid; }
    bool capsLock() const { return m_caps; }
    bool numLock() const { return m_num; }
    QString keyboardLayout() const { return m_layout; }
    bool hasBattery() const { return m_hasBattery; }
    double batteryPercent() const { return m_battery; }
    bool batteryCharging() const { return m_charging; }
    bool onBattery() const { return m_onBattery; }
    bool networkConnected() const { return m_network; }

    Q_INVOKABLE void refresh();

signals:
    void changed();
    void screensChanged();

private:
    void poll();
    void syncScreens();
    void updateScreen(const QPointer<ShellScreen> &wrapper);

    QTimer m_timer;
    QList<ShellScreen *> m_screens;
    QString m_title;
    QString m_class;
    QString m_address;
    int m_pid = 0;
    bool m_caps = false;
    bool m_num = false;
    QString m_layout;
    bool m_hasBattery = false;
    double m_battery = 1.0;
    bool m_charging = false;
    bool m_onBattery = false;
    bool m_network = false;
};
