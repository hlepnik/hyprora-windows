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

class QFileSystemWatcher;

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
    // Not FINAL: upstream qs.utils.Paths intentionally shadows `data` with a
    // string property (its app-data directory).
    Q_PROPERTY(QQmlListProperty<QObject> data READ data NOTIFY dataChanged)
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
    Q_PROPERTY(int batteryLifeTime READ batteryLifeTime NOTIFY changed FINAL)
    Q_PROPERTY(int powerProfile READ powerProfile NOTIFY changed FINAL)
    Q_PROPERTY(bool networkConnected READ networkConnected NOTIFY changed FINAL)
    Q_PROPERTY(QVariantList windows READ windows NOTIFY windowsChanged FINAL)
    Q_PROPERTY(int volumePercent READ volumePercent NOTIFY audioChanged FINAL)
    Q_PROPERTY(bool muted READ muted NOTIFY audioChanged FINAL)
    Q_PROPERTY(double cpuUsage READ cpuUsage NOTIFY systemStatsChanged FINAL)
    Q_PROPERTY(double memoryPercent READ memoryPercent NOTIFY systemStatsChanged FINAL)
    Q_PROPERTY(int memoryUsedMb READ memoryUsedMb NOTIFY systemStatsChanged FINAL)
    Q_PROPERTY(int memoryTotalMb READ memoryTotalMb NOTIFY systemStatsChanged FINAL)
    Q_PROPERTY(int uptimeSeconds READ uptimeSeconds NOTIFY systemStatsChanged FINAL)

public:
    explicit WindowsInfo(QObject *parent = nullptr);
    ~WindowsInfo() override;

    static WindowsInfo *instance();
    // Enumerates Start Menu shortcuts / AppsFolder entries as application
    // records ({id, name, exec, command, icon, startupClass, ...}).
    static QVariantList collectApplications();

    QVariantList screens() const;
    Q_INVOKABLE QObject *screenFor(QObject *screen);
    Q_INVOKABLE QString env(const QString &name) const;

    // Windows folder/state helpers backing qs.utils.Paths and
    // qs.services.Wallpapers (the Windows equivalent of Quickshell.env,
    // CUtils.userDirectory and FileView/FileSystemModel).
    Q_INVOKABLE QString appDataDir() const;
    Q_INVOKABLE QString localAppDataDir() const;
    Q_INVOKABLE QString userDirectory(const QString &kind) const;
    Q_INVOKABLE QString readTextFile(const QString &path) const;
    Q_INVOKABLE bool writeTextFile(const QString &path, const QString &content) const;
    Q_INVOKABLE bool fileExists(const QString &path) const;
    Q_INVOKABLE QVariantList imageFiles(const QString &dir) const;
    Q_INVOKABLE void watchFile(const QString &path);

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
    int batteryLifeTime() const { return m_batteryLifeTime; }
    int powerProfile() const { return m_powerProfile; }
    bool networkConnected() const { return m_network; }
    QVariantList windows() const { return m_windows; }
    int volumePercent() const { return m_volumePercent; }
    bool muted() const { return m_muted; }
    double cpuUsage() const { return m_cpuUsage; }
    double memoryPercent() const { return m_memoryPercent; }
    int memoryUsedMb() const { return m_memoryUsedMb; }
    int memoryTotalMb() const { return m_memoryTotalMb; }
    int uptimeSeconds() const { return m_uptimeSeconds; }

    Q_INVOKABLE void refresh();

    // Coalesces native window events (foreground, move/size, minimize) into a
    // single window-state poll so fullscreen changes are picked up immediately
    // instead of waiting for the 500 ms timer.
    void scheduleWindowsPoll();

    // Real Windows actions backing the ported Hyprstack services.
    // sessionCommand() mirrors SessionManager.exec()/Hyprstack's commands:
    // logout/logoff, lock, suspend, hibernate, poweroff/shutdown, reboot.
    Q_INVOKABLE bool sessionCommand(const QString &command);
    // Quickshell.execDetached equivalent (URLs via ShellExecute, otherwise
    // QProcess::startDetached).
    Q_INVOKABLE void launch(const QString &command);
    // Start Menu shortcuts and UWP app entries ({name, exec}).
    Q_INVOKABLE QVariantList applications();
    Q_INVOKABLE bool focusWindow(const QString &address);
    Q_INVOKABLE bool minimizeWindow(const QString &address);
    Q_INVOKABLE bool maximizeWindow(const QString &address);
    Q_INVOKABLE bool closeWindow(const QString &address);
    // Windows RAS VPN connections ({name, connected, state}).
    Q_INVOKABLE QVariantList vpnConnections() const;
    // Windows virtual desktop switching (Win+Ctrl+Left/Right input).
    Q_INVOKABLE bool switchDesktop(int delta);
    Q_INVOKABLE void setVolumePercent(int percent);
    Q_INVOKABLE void toggleMute();
    Q_INVOKABLE bool setPowerProfile(int profile);

signals:
    void changed();
    void screensChanged();
    void windowsChanged();
    void audioChanged();
    void systemStatsChanged();
    void watchedFileChanged();

private:
    void poll();
    void pollWindows();
    void installWinEventHooks();
    void uninstallWinEventHooks();
    void pollAudio();
    void syncScreens();
    void updateScreen(const QPointer<ShellScreen> &wrapper);
    void ensureFileWatcher();
    void armWatchedFile();

    QTimer m_timer;
    QTimer m_windowsPollTimer;
    void *m_winEventHooks[4] = {nullptr, nullptr, nullptr, nullptr};
    int m_winEventHookCount = 0;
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
    int m_batteryLifeTime = 0;
    int m_powerProfile = 1;
    bool m_network = false;
    QVariantList m_windows;
    int m_volumePercent = 0;
    bool m_muted = false;
    double m_cpuUsage = 0.0;
    double m_memoryPercent = 0.0;
    int m_memoryUsedMb = 0;
    int m_memoryTotalMb = 0;
    int m_uptimeSeconds = 0;
    quint64 m_prevIdleTime = 0;
    quint64 m_prevKernelTime = 0;
    quint64 m_prevUserTime = 0;
    bool m_cpuPrimed = false;
    bool m_comInitialized = false;
    void *m_virtualDesktopManager = nullptr;
    void *m_audioEndpoint = nullptr;
    QVariantList m_applications;
    bool m_applicationsLoaded = false;
    QHash<qulonglong, int> m_focusOrder;
    int m_focusCounter = 0;
    qulonglong m_lastForeground = 0;
    QFileSystemWatcher *m_fileWatcher = nullptr;
    QString m_watchedFilePath;
};
