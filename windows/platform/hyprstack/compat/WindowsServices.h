// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#pragma once

#include <QHash>
#include <QObject>
#include <QPixmap>
#include <QPointer>
#include <QQuickImageProvider>
#include <QQuickItem>
#include <QQuickWindow>
#include <QStringList>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

class ScriptModel;

// Resolves a Windows .lnk shortcut to its target executable.  Shared by the
// application list and the icon provider.
QString resolveShellLink(const QString &path, QString *arguments = nullptr,
                         QString *workingDirectory = nullptr);

// ---------------------------------------------------------------------------
// Quickshell.QsWindow
//
// Attached type that exposes the window an item lives in.  The original QML
// uses it for popup anchors, keyboard grabs and task-target reporting; the
// Windows shell has exactly one full-screen overlay window, so the attached
// property simply walks up to that QQuickWindow.
// ---------------------------------------------------------------------------
class QsWindowAttached : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QQuickWindow *window READ window NOTIFY windowChanged FINAL)

public:
    explicit QsWindowAttached(QObject *parent = nullptr);

    QQuickWindow *window() const;

signals:
    void windowChanged();
};

class QsWindow : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(QsWindow)
    QML_UNCREATABLE("QsWindow is an attached type.")
    QML_ATTACHED(QsWindowAttached)

public:
    static QsWindowAttached *qmlAttachedProperties(QObject *object);
};


// ---------------------------------------------------------------------------
// Quickshell.PopupWindow
//
// The original bar uses Quickshell popup windows for task context menus.  On
// Windows the whole shell is one full-screen overlay window, so a PopupWindow
// is rendered as an in-scene item positioned relative to its anchor item.
// ---------------------------------------------------------------------------
class PopupAnchor : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QQuickItem *item READ item WRITE setItem NOTIFY changed FINAL)
    Q_PROPERTY(int edges READ edges WRITE setEdges NOTIFY changed FINAL)
    Q_PROPERTY(int gravity READ gravity WRITE setGravity NOTIFY changed FINAL)
    Q_PROPERTY(QRectF rect READ rect WRITE setRect NOTIFY changed FINAL)

public:
    explicit PopupAnchor(QObject *parent = nullptr) : QObject(parent) {}

    QQuickItem *item() const { return m_item; }
    void setItem(QQuickItem *item);
    int edges() const { return m_edges; }
    void setEdges(int edges) { m_edges = edges; emit changed(); }
    int gravity() const { return m_gravity; }
    void setGravity(int gravity) { m_gravity = gravity; emit changed(); }
    QRectF rect() const { return m_rect; }
    void setRect(const QRectF &rect) { m_rect = rect; emit changed(); }

signals:
    void changed();

private:
    QPointer<QQuickItem> m_item;
    int m_edges = 0;
    int m_gravity = 0;
    QRectF m_rect;
};

class PopupWindow : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(PopupAnchor *anchor READ anchor CONSTANT FINAL)
    Q_PROPERTY(bool grabFocus READ grabFocus WRITE setGrabFocus NOTIFY grabFocusChanged FINAL)
    Q_PROPERTY(QColor color READ color WRITE setColor NOTIFY colorChanged FINAL)

public:
    explicit PopupWindow(QQuickItem *parent = nullptr);

    PopupAnchor *anchor() const { return m_anchor; }
    bool grabFocus() const { return m_grabFocus; }
    void setGrabFocus(bool grabFocus);
    QColor color() const { return m_color; }
    void setColor(const QColor &color);

    void componentComplete() override;

signals:
    void grabFocusChanged();
    void colorChanged();

private:
    void reposition();
    void attachAnchor();

    PopupAnchor *m_anchor = nullptr;
    bool m_grabFocus = false;
    QColor m_color;
    QTimer m_moveTimer;
    QPointer<QQuickItem> m_attachedItem;
};

// ---------------------------------------------------------------------------
// Quickshell singleton
//
// The original QML calls Quickshell.iconPath(), Quickshell.execDetached(),
// Quickshell.env(), Quickshell.screens and Quickshell.shellDir.  On Windows
// the icon themes and process model of Quickshell do not exist, so this
// adapter maps them onto the Win32 equivalents: application icons are read
// from the executable through the "winicon" image provider, detached launches
// go through ShellExecuteW, and the screen list is the real QScreen list.
// ---------------------------------------------------------------------------
class QuickshellApi : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Quickshell)
    QML_SINGLETON

    Q_PROPERTY(QVariantList screens READ screens NOTIFY screensChanged FINAL)
    Q_PROPERTY(QString shellDir READ shellDir CONSTANT FINAL)
    Q_PROPERTY(int processId READ processId CONSTANT FINAL)

public:
    explicit QuickshellApi(QObject *parent = nullptr);

    QVariantList screens() const;
    QString shellDir() const;
    int processId() const;

    // Quickshell.iconPath(name, check): resolves an icon reference to an image
    // URL.  Paths (and executable paths produced by DesktopEntries) become
    // winicon:// URLs; unknown symbolic names return an empty string so the
    // caller can fall back to its Material Symbols icon.
    Q_INVOKABLE QString iconPath(const QString &name, bool check = false) const;
    // Quickshell.execDetached(command|{command, workingDirectory, environment})
    Q_INVOKABLE void execDetached(const QVariant &command) const;
    Q_INVOKABLE void exec(const QVariant &command) const;
    Q_INVOKABLE QString env(const QString &name) const;
    Q_INVOKABLE QObject *screenAt(qreal x, qreal y) const;

signals:
    void screensChanged();

private:
    void syncScreens();

    QVariantList m_screens;
};

// ---------------------------------------------------------------------------
// Quickshell.DesktopEntry / Quickshell.DesktopEntries
//
// The original taskbar groups Hyprland clients by their .desktop startup
// class and launches them through DesktopEntries.  On Windows the equivalent
// data is the Start Menu / AppsFolder enumeration already collected by
// WindowsInfo: one entry per application with its executable, icon and a
// stable id derived from the executable name (the same name WindowsInfo
// reports as the client "class" for running windows, so grouping matches).
// ---------------------------------------------------------------------------
class DesktopEntry : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("DesktopEntry objects are provided by DesktopEntries.")

    Q_PROPERTY(QString id READ id CONSTANT FINAL)
    Q_PROPERTY(QString name READ name CONSTANT FINAL)
    Q_PROPERTY(QString genericName READ genericName CONSTANT FINAL)
    Q_PROPERTY(QString comment READ comment CONSTANT FINAL)
    Q_PROPERTY(QString icon READ icon CONSTANT FINAL)
    Q_PROPERTY(QString exec READ exec CONSTANT FINAL)
    Q_PROPERTY(QStringList command READ command CONSTANT FINAL)
    Q_PROPERTY(QString workingDirectory READ workingDirectory CONSTANT FINAL)
    Q_PROPERTY(QString startupClass READ startupClass CONSTANT FINAL)
    Q_PROPERTY(bool runInTerminal READ runInTerminal CONSTANT FINAL)
    Q_PROPERTY(bool noDisplay READ noDisplay CONSTANT FINAL)
    Q_PROPERTY(QStringList categories READ categories CONSTANT FINAL)

public:
    explicit DesktopEntry(QObject *parent = nullptr);

    QString id() const { return m_id; }
    QString name() const { return m_name; }
    QString genericName() const { return m_genericName; }
    QString comment() const { return m_comment; }
    QString icon() const { return m_icon; }
    QString exec() const { return m_exec; }
    QStringList command() const { return m_command; }
    QString workingDirectory() const { return m_workingDirectory; }
    QString startupClass() const { return m_startupClass; }
    bool runInTerminal() const { return m_runInTerminal; }
    bool noDisplay() const { return m_noDisplay; }
    QStringList categories() const { return m_categories; }

    void setFields(const QVariantMap &fields);

private:
    QString m_id;
    QString m_name;
    QString m_genericName;
    QString m_comment;
    QString m_icon;
    QString m_exec;
    QStringList m_command;
    QString m_workingDirectory;
    QString m_startupClass;
    bool m_runInTerminal = false;
    bool m_noDisplay = false;
    QStringList m_categories;
};

class DesktopEntries : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QObject *applications READ applications CONSTANT FINAL)

public:
    explicit DesktopEntries(QObject *parent = nullptr);

    QObject *applications() const { return reinterpret_cast<QObject *>(m_model); }

    Q_INVOKABLE QObject *byId(const QString &id) const;
    Q_INVOKABLE QObject *heuristicLookup(const QString &text) const;

private:
    void load();

    ScriptModel *m_model = nullptr;
    QList<DesktopEntry *> m_entries;
};

// ---------------------------------------------------------------------------
// Quickshell.PreferenceFile
//
// Persists one string per section.  Quickshell stores preferences in files
// under the state directory; the Windows adapter uses a single JSON file in
// the application config directory, which keeps the pinned taskbar list and
// file dialog preferences across restarts.
// ---------------------------------------------------------------------------
class PreferenceFile : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString section READ section WRITE setSection NOTIFY sectionChanged FINAL)

public:
    explicit PreferenceFile(QObject *parent = nullptr);

    QString section() const { return m_section; }
    void setSection(const QString &section);

    Q_INVOKABLE QString text() const;
    Q_INVOKABLE void setText(const QString &text);
    Q_INVOKABLE void reload();

signals:
    void sectionChanged();
    void loaded();
    void fileChanged();

private:
    QString storagePath() const;
    QVariantMap readStore() const;
    void writeStore(const QVariantMap &store) const;

    QString m_section;
    bool m_complete = false;
};

// ---------------------------------------------------------------------------
// Win32 application icon provider ("image://winicon/<path>")
// ---------------------------------------------------------------------------
class WindowsIconProvider : public QQuickImageProvider
{
public:
    WindowsIconProvider();

    QPixmap requestPixmap(const QString &id, QSize *size, const QSize &requestedSize) override;

private:
    QHash<QString, QPixmap> m_cache;
};
