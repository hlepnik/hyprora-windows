// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "platform/hyprstack/compat/WindowsServices.h"
#include "platform/hyprstack/compat/QmlCompat.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QProcess>
#include <QProcessEnvironment>
#include <QSaveFile>
#include <QScreen>
#include <QStandardPaths>
#include <QTimer>
#include <QUrl>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonValue>

#ifdef Q_OS_WIN
#include <windows.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <shellapi.h>
#endif

QString resolveShellLink(const QString &path, QString *arguments, QString *workingDirectory)
{
#ifdef Q_OS_WIN
    IShellLinkW *link = nullptr;
    if (FAILED(CoCreateInstance(CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&link)))
        || !link)
        return {};

    QString result;
    IPersistFile *file = nullptr;
    if (SUCCEEDED(link->QueryInterface(IID_PPV_ARGS(&file))) && file) {
        const std::wstring wide = QDir::toNativeSeparators(path).toStdWString();
        if (SUCCEEDED(file->Load(wide.c_str(), STGM_READ))) {
            wchar_t target[MAX_PATH] = {};
            WIN32_FIND_DATAW data{};
            if (SUCCEEDED(link->GetPath(target, MAX_PATH, &data, SLGP_RAWPATH)) && target[0])
                result = QString::fromWCharArray(target);
            if (arguments) {
                wchar_t args[1024] = {};
                if (SUCCEEDED(link->GetArguments(args, 1024)))
                    *arguments = QString::fromWCharArray(args);
            }
            if (workingDirectory) {
                wchar_t wd[MAX_PATH] = {};
                if (SUCCEEDED(link->GetWorkingDirectory(wd, MAX_PATH)))
                    *workingDirectory = QString::fromWCharArray(wd);
            }
        }
        file->Release();
    }
    link->Release();
    return result;
#else
    Q_UNUSED(path);
    Q_UNUSED(arguments);
    Q_UNUSED(workingDirectory);
    return {};
#endif
}

namespace {

QString encodeIconPath(const QString &path)
{
    return QString::fromUtf8(QUrl::toPercentEncoding(path));
}

} // namespace

// ---------------------------------------------------------------------------
// QuickshellApi
// ---------------------------------------------------------------------------

QuickshellApi::QuickshellApi(QObject *parent)
    : QObject(parent)
{
    syncScreens();
    connect(qGuiApp, &QGuiApplication::screenAdded, this, &QuickshellApi::syncScreens);
    connect(qGuiApp, &QGuiApplication::screenRemoved, this, &QuickshellApi::syncScreens);
}

QVariantList QuickshellApi::screens() const
{
    return m_screens;
}

QString QuickshellApi::shellDir() const
{
    return QCoreApplication::applicationDirPath();
}

int QuickshellApi::processId() const
{
    return static_cast<int>(QCoreApplication::applicationPid());
}

void QuickshellApi::syncScreens()
{
    QVariantList next;
    if (WindowsInfo *info = WindowsInfo::instance()) {
        next = info->screens();
    } else {
        const QList<QScreen *> screens = QGuiApplication::screens();
        for (QScreen *screen : screens)
            next.append(QVariant::fromValue<QObject *>(nullptr));
        Q_UNUSED(screens);
    }
    if (next != m_screens) {
        m_screens = next;
        emit screensChanged();
    }
}

QString QuickshellApi::iconPath(const QString &name, bool check) const
{
    if (name.isEmpty())
        return {};

    if (name.startsWith(QStringLiteral("image://")))
        return name;

    const QFileInfo info(name);
    if (info.exists() && info.isFile())
        return QStringLiteral("image://winicon/") + encodeIconPath(info.absoluteFilePath());

    // Symbolic icon names have no Windows equivalent here; return empty so the
    // caller renders its Material Symbols fallback instead of a broken image.
    if (check)
        return {};
    return {};
}

void QuickshellApi::execDetached(const QVariant &command) const
{
    QStringList parts;
    if (command.canConvert<QStringList>()) {
        parts = command.toStringList();
    } else if (command.canConvert<QVariantMap>()) {
        const QVariantMap map = command.toMap();
        parts = map.value(QStringLiteral("command")).toStringList();
    } else {
        parts = {command.toString()};
    }
    if (parts.isEmpty())
        return;
    QString workingDirectory;
    if (command.canConvert<QVariantMap>())
        workingDirectory = command.toMap().value(QStringLiteral("workingDirectory")).toString();
    const QVariantMap environment = command.canConvert<QVariantMap>()
        ? command.toMap().value(QStringLiteral("environment")).toMap() : QVariantMap();
    QProcess process;
    if (!workingDirectory.isEmpty())
        process.setWorkingDirectory(workingDirectory);
    if (!environment.isEmpty()) {
        QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
        for (auto it = environment.constBegin(); it != environment.constEnd(); ++it) {
            if (it.value().isNull())
                env.remove(it.key());
            else
                env.insert(it.key(), it.value().toString());
        }
        process.setProcessEnvironment(env);
    }
    if (parts.size() > 1) {
        process.setProgram(parts.at(0));
        process.setArguments(parts.mid(1));
        process.startDetached();
        return;
    }
    if (WindowsInfo *info = WindowsInfo::instance())
        info->launch(parts.at(0));
}

void QuickshellApi::exec(const QVariant &command) const
{
    execDetached(command);
}

QString QuickshellApi::env(const QString &name) const
{
    return qEnvironmentVariable(name.toUtf8().constData());
}

QObject *QuickshellApi::screenAt(qreal x, qreal y) const
{
    QScreen *screen = QGuiApplication::screenAt(QPoint(qRound(x), qRound(y)));
    if (!screen)
        screen = QGuiApplication::primaryScreen();
    if (WindowsInfo *info = WindowsInfo::instance())
        return info->screenFor(screen);
    return screen;
}

// ---------------------------------------------------------------------------
// QsWindow attached property
// ---------------------------------------------------------------------------

QsWindowAttached::QsWindowAttached(QObject *parent)
    : QObject(parent)
{
}

QQuickWindow *QsWindowAttached::window() const
{
    if (auto *window = qobject_cast<QQuickWindow *>(parent()))
        return window;
    if (auto *item = qobject_cast<QQuickItem *>(parent()))
        return item->window();
    return nullptr;
}

QsWindowAttached *QsWindow::qmlAttachedProperties(QObject *object)
{
    return new QsWindowAttached(object);
}

// ---------------------------------------------------------------------------
// PopupWindow
// ---------------------------------------------------------------------------

void PopupAnchor::setItem(QQuickItem *item)
{
    if (m_item == item)
        return;
    m_item = item;
    emit changed();
}

PopupWindow::PopupWindow(QQuickItem *parent)
    : QQuickItem(parent)
    , m_anchor(new PopupAnchor(this))
{
    setFlag(ItemHasContents, false);
    setVisible(false);
    setZ(1000);
    m_moveTimer.setInterval(30);
    connect(&m_moveTimer, &QTimer::timeout, this, &PopupWindow::reposition);
    connect(this, &QQuickItem::visibleChanged, this, [this]() {
        if (isVisible()) {
            reposition();
            m_moveTimer.start();
            if (m_grabFocus)
                forceActiveFocus();
        } else {
            m_moveTimer.stop();
        }
    });
    connect(this, &QQuickItem::implicitWidthChanged, this, [this]() { setWidth(implicitWidth()); });
    connect(this, &QQuickItem::implicitHeightChanged, this, [this]() { setHeight(implicitHeight()); });
    connect(m_anchor, &PopupAnchor::changed, this, [this]() {
        attachAnchor();
        reposition();
    });
}

void PopupWindow::setGrabFocus(bool grabFocus)
{
    if (m_grabFocus == grabFocus)
        return;
    m_grabFocus = grabFocus;
    if (m_grabFocus && isVisible())
        forceActiveFocus();
    emit grabFocusChanged();
}

void PopupWindow::setColor(const QColor &color)
{
    if (m_color == color)
        return;
    m_color = color;
    emit colorChanged();
}

void PopupWindow::componentComplete()
{
    QQuickItem::componentComplete();
    attachAnchor();
    if (QQuickWindow *win = window())
        setParentItem(win->contentItem());
    connect(window(), &QQuickWindow::widthChanged, this, [this]() { reposition(); });
    connect(window(), &QQuickWindow::heightChanged, this, [this]() { reposition(); });
    setWidth(implicitWidth());
    setHeight(implicitHeight());
    reposition();
}

void PopupWindow::attachAnchor()
{
    if (m_attachedItem == m_anchor->item())
        return;
    if (m_attachedItem) {
        disconnect(m_attachedItem, nullptr, this, nullptr);
        m_attachedItem = nullptr;
    }
    m_attachedItem = m_anchor->item();
    if (m_attachedItem) {
        connect(m_attachedItem, &QQuickItem::xChanged, this, [this]() { reposition(); });
        connect(m_attachedItem, &QQuickItem::yChanged, this, [this]() { reposition(); });
        connect(m_attachedItem, &QQuickItem::widthChanged, this, [this]() { reposition(); });
        connect(m_attachedItem, &QQuickItem::heightChanged, this, [this]() { reposition(); });
        connect(m_attachedItem, &QQuickItem::destroyed, this, [this]() { m_attachedItem = nullptr; });
    }
}

void PopupWindow::reposition()
{
    QQuickItem *anchorItem = m_anchor->item();
    QQuickWindow *win = window();
    if (!anchorItem || !win)
        return;
    const QRectF rect = m_anchor->rect();
    // Convert the anchor item origin to scene coordinates.
    QPointF scenePos = anchorItem->mapToScene(QPointF(0, 0));
    if (parentItem())
        scenePos = parentItem()->mapFromScene(scenePos);
    const qreal sw = win->width();
    const qreal w = width() > 0 ? width() : implicitWidth();
    const qreal h = height() > 0 ? height() : implicitHeight();
    qreal x = scenePos.x() + (rect.isValid() ? rect.x() : 0);
    // Taskbar buttons sit at the top edge: open the context menu below them.
    qreal y = scenePos.y() + anchorItem->height() + 8;
    if (rect.isValid() && rect.y() != 0 && rect.y() < 0)
        y = scenePos.y() + anchorItem->height() + 8;
    x = qBound(12.0, x, qMax(12.0, sw - w - 12.0));
    setX(qRound(x));
    setY(qRound(y));
    Q_UNUSED(h);
}

// ---------------------------------------------------------------------------
// DesktopEntry / DesktopEntries
// ---------------------------------------------------------------------------

DesktopEntry::DesktopEntry(QObject *parent)
    : QObject(parent)
{
}

void DesktopEntry::setFields(const QVariantMap &fields)
{
    m_id = fields.value(QStringLiteral("id")).toString();
    m_name = fields.value(QStringLiteral("name")).toString();
    m_genericName = fields.value(QStringLiteral("genericName")).toString();
    m_comment = fields.value(QStringLiteral("comment")).toString();
    m_icon = fields.value(QStringLiteral("icon")).toString();
    m_exec = fields.value(QStringLiteral("exec")).toString();
    m_command = fields.value(QStringLiteral("command")).toStringList();
    m_workingDirectory = fields.value(QStringLiteral("workingDirectory")).toString();
    m_startupClass = fields.value(QStringLiteral("startupClass")).toString();
    m_runInTerminal = fields.value(QStringLiteral("runInTerminal")).toBool();
    m_noDisplay = fields.value(QStringLiteral("noDisplay")).toBool();
    m_categories = fields.value(QStringLiteral("categories")).toStringList();
}

DesktopEntries::DesktopEntries(QObject *parent)
    : QObject(parent)
    , m_model(new ScriptModel(this))
{
    load();
}

void DesktopEntries::load()
{
    QVariantList values;
    const QVariantList apps = WindowsInfo::collectApplications();
    QSet<QString> usedIds;
    for (const QVariant &value : apps) {
        const QVariantMap app = value.toMap();
        const QString name = app.value(QStringLiteral("name")).toString();
        if (name.isEmpty())
            continue;

        auto *entry = new DesktopEntry(this);
        QVariantMap fields = app;
        QString id = fields.value(QStringLiteral("id")).toString();
        if (id.isEmpty())
            id = name.toLower();
        QString unique = id;
        int suffix = 2;
        while (usedIds.contains(unique))
            unique = id + QLatin1Char('-') + QString::number(suffix++);
        usedIds.insert(unique);
        fields.insert(QStringLiteral("id"), unique);
        entry->setFields(fields);
        m_entries.append(entry);
        values.append(QVariant::fromValue<QObject *>(entry));
    }
    m_model->setValues(values);
}

QObject *DesktopEntries::byId(const QString &id) const
{
    const QString needle = id.toLower();
    for (DesktopEntry *entry : m_entries) {
        if (entry->id().compare(needle, Qt::CaseInsensitive) == 0)
            return entry;
    }
    return nullptr;
}

QObject *DesktopEntries::heuristicLookup(const QString &text) const
{
    const QString needle = text.trimmed().toLower();
    if (needle.isEmpty())
        return nullptr;

    auto score = [&](const QString &candidate) -> int {
        const QString value = candidate.toLower();
        if (value == needle)
            return 100;
        if (value.startsWith(needle))
            return 80;
        if (value.contains(needle))
            return 60;
        if (needle.contains(value) && value.length() > 2)
            return 40;
        return 0;
    };

    DesktopEntry *best = nullptr;
    int bestScore = 0;
    for (DesktopEntry *entry : m_entries) {
        const int current = qMax(score(entry->startupClass()),
                                 qMax(score(entry->name()), score(entry->exec())));
        if (current > bestScore) {
            bestScore = current;
            best = entry;
        }
    }
    return bestScore > 0 ? best : nullptr;
}

// ---------------------------------------------------------------------------
// PreferenceFile
// ---------------------------------------------------------------------------

PreferenceFile::PreferenceFile(QObject *parent)
    : QObject(parent)
{
    QTimer::singleShot(0, this, [this]() {
        m_complete = true;
        emit loaded();
    });
}

QString PreferenceFile::storagePath() const
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation);
    QDir().mkpath(dir);
    return dir + QStringLiteral("/preferences.json");
}

QVariantMap PreferenceFile::readStore() const
{
    QFile file(storagePath());
    if (!file.open(QIODevice::ReadOnly))
        return {};
    const QJsonDocument document = QJsonDocument::fromJson(file.readAll());
    return document.object().toVariantMap();
}

void PreferenceFile::writeStore(const QVariantMap &store) const
{
    QSaveFile file(storagePath());
    if (!file.open(QIODevice::WriteOnly))
        return;
    file.write(QJsonDocument(QJsonObject::fromVariantMap(store)).toJson(QJsonDocument::Indented));
    file.commit();
}

void PreferenceFile::setSection(const QString &section)
{
    if (m_section == section)
        return;
    m_section = section;
    emit sectionChanged();
}

QString PreferenceFile::text() const
{
    return readStore().value(m_section).toString();
}

void PreferenceFile::setText(const QString &text)
{
    QVariantMap store = readStore();
    store.insert(m_section, text);
    writeStore(store);
    emit fileChanged();
}

void PreferenceFile::reload()
{
    emit loaded();
}

// ---------------------------------------------------------------------------
// WindowsIconProvider
// ---------------------------------------------------------------------------

WindowsIconProvider::WindowsIconProvider()
    : QQuickImageProvider(QQuickImageProvider::Pixmap)
{
}

QPixmap WindowsIconProvider::requestPixmap(const QString &id, QSize *size, const QSize &requestedSize)
{
    const QString raw = QUrl::fromPercentEncoding(id.toUtf8());
    if (raw.isEmpty())
        return {};

    auto cached = m_cache.constFind(raw);
    QPixmap pixmap;
    if (cached != m_cache.constEnd()) {
        pixmap = cached.value();
    } else {
#ifdef Q_OS_WIN
        // Shell icon APIs need native backslash paths; the QML side sends
        // forward-slash absolute paths (QFileInfo::absoluteFilePath).
        QString target = QDir::toNativeSeparators(raw);
        if (target.endsWith(QStringLiteral(".lnk"), Qt::CaseInsensitive)) {
            const QString resolved = resolveShellLink(target);
            if (!resolved.isEmpty())
                target = QDir::toNativeSeparators(resolved);
        }
        SHFILEINFOW info{};
        const UINT flags = SHGFI_ICON | SHGFI_LARGEICON;
        if (SHGetFileInfoW(target.toStdWString().c_str(), 0, &info, sizeof(info), flags)
            && info.hIcon) {
            const QImage image = QImage::fromHICON(info.hIcon);
            DestroyIcon(info.hIcon);
            if (!image.isNull())
                pixmap = QPixmap::fromImage(image);
        }

        // Some .lnk targets (notably .msc, Store apps and shortcuts whose
        // resolved target has no embedded icon) do not yield hIcon from
        // SHGetFileInfoW.  Fall back to ExtractIconEx on the shortcut/target
        // and, finally, to the attributes-based shell lookup.
        if (pixmap.isNull()) {
            HICON large = nullptr;
            HICON smallIcon = nullptr;
            if (ExtractIconExW(target.toStdWString().c_str(), 0, &large, &smallIcon, 1) > 0 && large) {
                const QImage image = QImage::fromHICON(large);
                DestroyIcon(large);
                if (smallIcon)
                    DestroyIcon(smallIcon);
                if (!image.isNull())
                    pixmap = QPixmap::fromImage(image);
            }
        }
        if (pixmap.isNull()) {
            SHFILEINFOW attrInfo{};
            if (SHGetFileInfoW(target.toStdWString().c_str(), FILE_ATTRIBUTE_NORMAL, &attrInfo,
                               sizeof(attrInfo), flags | SHGFI_USEFILEATTRIBUTES)
                && attrInfo.hIcon) {
                const QImage image = QImage::fromHICON(attrInfo.hIcon);
                DestroyIcon(attrInfo.hIcon);
                if (!image.isNull())
                    pixmap = QPixmap::fromImage(image);
            }
        }
        // Last resort for stubborn shortcuts: ask the shell for the .lnk itself.
        if (pixmap.isNull() && target != QDir::toNativeSeparators(raw)
            && raw.endsWith(QStringLiteral(".lnk"), Qt::CaseInsensitive)) {
            SHFILEINFOW linkInfo{};
            if (SHGetFileInfoW(QDir::toNativeSeparators(raw).toStdWString().c_str(), 0,
                               &linkInfo, sizeof(linkInfo), flags)
                && linkInfo.hIcon) {
                const QImage image = QImage::fromHICON(linkInfo.hIcon);
                DestroyIcon(linkInfo.hIcon);
                if (!image.isNull())
                    pixmap = QPixmap::fromImage(image);
            }
        }
#endif
        if (!pixmap.isNull())
            m_cache.insert(raw, pixmap);
    }

    if (pixmap.isNull())
        return {};

    if (requestedSize.isValid() && !requestedSize.isEmpty())
        pixmap = pixmap.scaled(requestedSize, Qt::KeepAspectRatio, Qt::SmoothTransformation);
    if (size)
        *size = pixmap.size();
    return pixmap;
}
