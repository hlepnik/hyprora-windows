// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "platform/hyprstack/compat/QmlCompat.h"
#include "platform/hyprstack/compat/WindowsServices.h"

#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <QFileSystemWatcher>
#include <QGuiApplication>
#include <QJSValue>
#include <QProcess>
#include <QSaveFile>
#include <QScreen>
#include <QSet>
#include <QStandardPaths>
#include <QVariant>
#include <QtMath>
#include <algorithm>
#include <array>
#include <iterator>

#ifdef Q_OS_WIN
#include <windows.h>
#include <dwmapi.h>
#include <endpointvolume.h>
#include <mmdeviceapi.h>
#include <powrprof.h>
#include <ras.h>
#include <shobjidl_core.h>
#include <shellapi.h>
#include <shlobj.h>
#include <wininet.h>
#endif

#ifdef Q_OS_WIN
namespace {

QString hwndAddress(HWND hwnd)
{
    return QStringLiteral("0x%1").arg(static_cast<qulonglong>(reinterpret_cast<quintptr>(hwnd)), 0, 16);
}

HWND hwndFromAddress(const QString &address)
{
    bool ok = false;
    qulonglong value = address.toULongLong(&ok, 16);
    if (!ok || value == 0)
        return nullptr;
    return reinterpret_cast<HWND>(static_cast<quintptr>(value));
}

bool enableShutdownPrivilege()
{
    HANDLE token = nullptr;
    if (!OpenProcessToken(GetCurrentProcess(), TOKEN_ADJUST_PRIVILEGES | TOKEN_QUERY, &token))
        return false;
    TOKEN_PRIVILEGES privileges {};
    privileges.PrivilegeCount = 1;
    privileges.Privileges[0].Attributes = SE_PRIVILEGE_ENABLED;
    const BOOL looked = LookupPrivilegeValueW(nullptr, SE_SHUTDOWN_NAME, &privileges.Privileges[0].Luid);
    BOOL adjusted = FALSE;
    if (looked)
        adjusted = AdjustTokenPrivileges(token, FALSE, &privileges, sizeof(privileges), nullptr, nullptr);
    const DWORD error = GetLastError();
    CloseHandle(token);
    return looked && adjusted && error == ERROR_SUCCESS;
}

bool isShellSurfaceClass(const QString &name)
{
    static const QSet<QString> skipped = {
        QStringLiteral("Shell_TrayWnd"),
        QStringLiteral("Shell_SecondaryTrayWnd"),
        QStringLiteral("Progman"),
        QStringLiteral("WorkerW"),
        QStringLiteral("Windows.UI.Core.CoreWindow"),
        QStringLiteral("ApplicationManager_DesktopShellWindow"),
        QStringLiteral("MultitaskingViewFrame"),
        QStringLiteral("TaskListThumbnailWnd"),
        QStringLiteral("ForegroundStaging"),
        QStringLiteral("XamlExplorerHostIslandWindow"),
        QStringLiteral("SysShadow"),
        QStringLiteral("tooltips_class32"),
        QStringLiteral("#32768"),
    };
    return skipped.contains(name);
}

} // namespace
#endif

ScriptModel::ScriptModel(QObject *parent)
    : QAbstractListModel(parent)
{
    m_roles.insert(m_modelDataRole, QByteArrayLiteral("modelData"));
    m_roleIds.insert(QByteArrayLiteral("modelData"), m_modelDataRole);
}

QVariant ScriptModel::plain(const QVariant &value)
{
    if (value.metaType().id() == qMetaTypeId<QJSValue>())
        return value.value<QJSValue>().toVariant();
    return value;
}

void ScriptModel::setValues(const QVariantList &values)
{
    beginResetModel();
    m_values.clear();
    m_values.reserve(values.size());
    for (const QVariant &value : values)
        m_values.append(plain(value));
    rebuildRoles();
    endResetModel();
    emit valuesChanged();
}

void ScriptModel::rebuildRoles()
{
    m_roles.clear();
    m_roleIds.clear();
    m_roles.insert(m_modelDataRole, QByteArrayLiteral("modelData"));
    m_roleIds.insert(QByteArrayLiteral("modelData"), m_modelDataRole);
    m_nextRole = m_modelDataRole + 1;

    for (const QVariant &value : std::as_const(m_values)) {
        if (value.metaType().id() != QMetaType::QVariantMap && !value.canConvert<QVariantMap>())
            continue;
        const QVariantMap map = value.toMap();
        for (auto it = map.constBegin(); it != map.constEnd(); ++it) {
            const QByteArray name = it.key().toUtf8();
            if (name.isEmpty() || m_roleIds.contains(name))
                continue;
            const int id = m_nextRole++;
            m_roles.insert(id, name);
            m_roleIds.insert(name, id);
        }
    }
}

int ScriptModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : static_cast<int>(m_values.size());
}

QVariant ScriptModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_values.size())
        return {};
    const QVariant &value = m_values.at(index.row());
    if (role == m_modelDataRole)
        return value;
    const QByteArray name = m_roles.value(role);
    if (name.isEmpty())
        return {};
    const QVariantMap map = value.toMap();
    return map.value(QString::fromUtf8(name));
}

QHash<int, QByteArray> ScriptModel::roleNames() const
{
    return m_roles;
}

// QmlSingleton (Quickshell.Singleton): accepts child objects as the default
// property, like the upstream Quickshell Singleton base type.

QmlSingleton::~QmlSingleton()
{
    for (QObject *child : std::as_const(m_children)) {
        if (child && child->parent() == this)
            delete child;
    }
    m_children.clear();
}

QQmlListProperty<QObject> QmlSingleton::data()
{
    return QQmlListProperty<QObject>(
        this,
        this,
        [](QQmlListProperty<QObject> *list, QObject *object) {
            static_cast<QmlSingleton *>(list->data)->appendChild(object);
        },
        [](QQmlListProperty<QObject> *list) -> qsizetype {
            return static_cast<QmlSingleton *>(list->data)->m_children.size();
        },
        [](QQmlListProperty<QObject> *list, qsizetype index) -> QObject * {
            auto *self = static_cast<QmlSingleton *>(list->data);
            return index >= 0 && index < self->m_children.size() ? self->m_children.at(index) : nullptr;
        },
        [](QQmlListProperty<QObject> *list) {
            auto *self = static_cast<QmlSingleton *>(list->data);
            self->m_children.clear();
            emit self->dataChanged();
        });
}

void QmlSingleton::appendChild(QObject *object)
{
    if (!object)
        return;
    if (!object->parent())
        object->setParent(this);
    m_children.append(object);
    emit dataChanged();
}

// ShellScreen

ShellScreen::ShellScreen(QScreen *screen, QObject *parent)
    : QObject(parent)
    , m_screen(screen)
{
    if (screen) {
        connect(screen, &QScreen::geometryChanged, this, &ShellScreen::changed);
        connect(screen, &QScreen::logicalDotsPerInchChanged, this, &ShellScreen::changed);
        connect(screen, &QObject::destroyed, this, [this]() {
            m_screen = nullptr;
            emit changed();
        });
    }
}

QString ShellScreen::name() const
{
    return m_screen ? m_screen->name() : QString();
}

int ShellScreen::width() const
{
    return m_screen ? m_screen->geometry().width() : 0;
}

int ShellScreen::height() const
{
    return m_screen ? m_screen->geometry().height() : 0;
}

int ShellScreen::x() const
{
    return m_screen ? m_screen->geometry().x() : 0;
}

int ShellScreen::y() const
{
    return m_screen ? m_screen->geometry().y() : 0;
}

qreal ShellScreen::devicePixelRatio() const
{
    return m_screen ? m_screen->devicePixelRatio() : 1.0;
}

QObject *ShellScreen::screenObject() const
{
    return m_screen.data();
}

// WindowsInfo

namespace {
WindowsInfo *s_windowsInfoInstance = nullptr;
}

WindowsInfo *WindowsInfo::instance()
{
    return s_windowsInfoInstance;
}

WindowsInfo::WindowsInfo(QObject *parent)
    : QObject(parent)
{
    s_windowsInfoInstance = this;
    if (auto *app = qobject_cast<QGuiApplication *>(QCoreApplication::instance())) {
        connect(app, &QGuiApplication::screenAdded, this, [this](QScreen *) { syncScreens(); });
        connect(app, &QGuiApplication::screenRemoved, this, [this](QScreen *) { syncScreens(); });
    }
    syncScreens();

#ifdef Q_OS_WIN
    const HRESULT comResult = CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    m_comInitialized = SUCCEEDED(comResult);
    IVirtualDesktopManager *manager = nullptr;
    if (SUCCEEDED(CoCreateInstance(__uuidof(VirtualDesktopManager), nullptr, CLSCTX_INPROC_SERVER,
                                   IID_PPV_ARGS(&manager)))) {
        m_virtualDesktopManager = manager;
    }
#endif

    m_timer.setInterval(500);
    connect(&m_timer, &QTimer::timeout, this, &WindowsInfo::poll);
    m_timer.start();
#ifdef Q_OS_WIN
    m_windowsPollTimer.setSingleShot(true);
    m_windowsPollTimer.setInterval(15);
    connect(&m_windowsPollTimer, &QTimer::timeout, this, &WindowsInfo::pollWindows);
    installWinEventHooks();
#endif
    poll();
}

WindowsInfo::~WindowsInfo()
{
    if (s_windowsInfoInstance == this)
        s_windowsInfoInstance = nullptr;
#ifdef Q_OS_WIN
    uninstallWinEventHooks();
    if (m_audioEndpoint) {
        static_cast<IAudioEndpointVolume *>(m_audioEndpoint)->Release();
        m_audioEndpoint = nullptr;
    }
    if (m_virtualDesktopManager) {
        static_cast<IVirtualDesktopManager *>(m_virtualDesktopManager)->Release();
        m_virtualDesktopManager = nullptr;
    }
    if (m_comInitialized)
        CoUninitialize();
#endif
}

void WindowsInfo::syncScreens()
{
    const QList<QScreen *> current = QGuiApplication::screens();
    QList<ShellScreen *> next;
    next.reserve(current.size());
    for (QScreen *screen : current) {
        ShellScreen *found = nullptr;
        for (ShellScreen *existing : std::as_const(m_screens)) {
            if (existing && existing->qscreen() == screen) {
                found = existing;
                break;
            }
        }
        if (!found) {
            found = new ShellScreen(screen, this);
            connect(found, &ShellScreen::changed, this, &WindowsInfo::screensChanged);
        }
        next.append(found);
    }
    for (ShellScreen *existing : std::as_const(m_screens)) {
        if (existing && !next.contains(existing))
            existing->deleteLater();
    }
    m_screens = next;
    emit screensChanged();
}

QVariantList WindowsInfo::screens() const
{
    QVariantList result;
    result.reserve(m_screens.size());
    for (ShellScreen *screen : m_screens)
        result.append(QVariant::fromValue<QObject *>(screen));
    return result;
}

QObject *WindowsInfo::screenFor(QObject *screen)
{
    QScreen *qscreen = qobject_cast<QScreen *>(screen);
    if (!qscreen)
        qscreen = QGuiApplication::primaryScreen();
    for (ShellScreen *existing : std::as_const(m_screens)) {
        if (existing && existing->qscreen() == qscreen)
            return existing;
    }
    syncScreens();
    for (ShellScreen *existing : std::as_const(m_screens)) {
        if (existing && existing->qscreen() == qscreen)
            return existing;
    }
    return nullptr;
}

QString WindowsInfo::env(const QString &name) const
{
    return qEnvironmentVariable(name.toUtf8().constData());
}

namespace {

QString normalizedPath(const QString &path)
{
    return QDir::cleanPath(QDir::fromNativeSeparators(path));
}

QString folderWithHyprora(const char *envVariable, const QString &fallbackBase)
{
    QString base = qEnvironmentVariable(envVariable);
    if (base.isEmpty())
        base = fallbackBase;
    return normalizedPath(QDir(base).filePath(QStringLiteral("Hyprora")));
}

} // namespace

QString WindowsInfo::appDataDir() const
{
    const QString fallback = QDir(QDir::homePath()).filePath(QStringLiteral("AppData/Roaming"));
    return folderWithHyprora("APPDATA", fallback);
}

QString WindowsInfo::localAppDataDir() const
{
    const QString fallback = QDir(QDir::homePath()).filePath(QStringLiteral("AppData/Local"));
    return folderWithHyprora("LOCALAPPDATA", fallback);
}

QString WindowsInfo::userDirectory(const QString &kind) const
{
    const QString key = kind.toLower();
    QStandardPaths::StandardLocation location = QStandardPaths::HomeLocation;
    if (key == QStringLiteral("desktop"))
        location = QStandardPaths::DesktopLocation;
    else if (key == QStringLiteral("documents"))
        location = QStandardPaths::DocumentsLocation;
    else if (key == QStringLiteral("downloads"))
        location = QStandardPaths::DownloadLocation;
    else if (key == QStringLiteral("music"))
        location = QStandardPaths::MusicLocation;
    else if (key == QStringLiteral("pictures"))
        location = QStandardPaths::PicturesLocation;
    else if (key == QStringLiteral("videos") || key == QStringLiteral("movies"))
        location = QStandardPaths::MoviesLocation;

    QString result = QStandardPaths::writableLocation(location);
    if (result.isEmpty()) {
        if (key == QStringLiteral("pictures"))
            result = QDir::homePath() + QStringLiteral("/Pictures");
        else if (key == QStringLiteral("desktop"))
            result = QDir::homePath() + QStringLiteral("/Desktop");
        else if (key == QStringLiteral("documents"))
            result = QDir::homePath() + QStringLiteral("/Documents");
        else if (key == QStringLiteral("downloads"))
            result = QDir::homePath() + QStringLiteral("/Downloads");
        else if (key == QStringLiteral("music"))
            result = QDir::homePath() + QStringLiteral("/Music");
        else if (key == QStringLiteral("videos") || key == QStringLiteral("movies"))
            result = QDir::homePath() + QStringLiteral("/Videos");
        else
            result = QDir::homePath();
    }
    return normalizedPath(result);
}

QString WindowsInfo::readTextFile(const QString &path) const
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        return {};
    return QString::fromUtf8(file.readAll());
}

bool WindowsInfo::writeTextFile(const QString &path, const QString &content) const
{
    const QString parent = QFileInfo(path).absolutePath();
    if (!parent.isEmpty() && !QDir().mkpath(parent))
        return false;
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly))
        return false;
    const QByteArray bytes = content.toUtf8();
    if (file.write(bytes) != bytes.size()) {
        file.cancelWriting();
        return false;
    }
    return file.commit();
}

bool WindowsInfo::fileExists(const QString &path) const
{
    return !path.isEmpty() && QFileInfo::exists(path);
}

QVariantList WindowsInfo::imageFiles(const QString &dir) const
{
    QVariantList result;
    if (dir.isEmpty() || !QDir(dir).exists())
        return result;

    const QString root = normalizedPath(QDir(dir).absolutePath());
    QStringList files;
    QDirIterator it(root,
                    {QStringLiteral("*.png"), QStringLiteral("*.jpg"), QStringLiteral("*.jpeg"),
                     QStringLiteral("*.webp"), QStringLiteral("*.gif"), QStringLiteral("*.bmp")},
                    QDir::Files,
                    QDirIterator::Subdirectories);
    while (it.hasNext())
        files.append(normalizedPath(it.next()));
    std::sort(files.begin(), files.end(), [](const QString &a, const QString &b) {
        return a.compare(b, Qt::CaseInsensitive) < 0;
    });

    const QString rootPrefix = root.endsWith(QLatin1Char('/')) ? root : root + QLatin1Char('/');
    for (const QString &file : files) {
        QVariantMap entry;
        entry.insert(QStringLiteral("path"), file);
        entry.insert(QStringLiteral("relativePath"), file.startsWith(rootPrefix) ? file.mid(rootPrefix.size()) : file);
        entry.insert(QStringLiteral("parentDir"), QFileInfo(file).absolutePath().replace(QLatin1Char('\\'), QLatin1Char('/')));
        entry.insert(QStringLiteral("name"), QFileInfo(file).fileName());
        result.append(entry);
    }
    return result;
}

void WindowsInfo::ensureFileWatcher()
{
    if (m_fileWatcher)
        return;
    m_fileWatcher = new QFileSystemWatcher(this);
    connect(m_fileWatcher, &QFileSystemWatcher::fileChanged, this, [this](const QString &path) {
        qInfo().noquote() << QStringLiteral("[WindowsInfo] watched file changed: %1").arg(path);
        armWatchedFile();
        emit watchedFileChanged();
    });
    connect(m_fileWatcher, &QFileSystemWatcher::directoryChanged, this, [this](const QString &path) {
        qInfo().noquote() << QStringLiteral("[WindowsInfo] watched dir changed: %1").arg(path);
        armWatchedFile();
        emit watchedFileChanged();
    });
}

void WindowsInfo::armWatchedFile()
{
    if (!m_fileWatcher || m_watchedFilePath.isEmpty())
        return;
    // Atomic replacement (as done by the upstream CLI) creates a new inode /
    // file handle, so re-add the file path whenever the parent dir changes.
    if (QFileInfo::exists(m_watchedFilePath) && !m_fileWatcher->files().contains(m_watchedFilePath)) {
        qInfo().noquote() << QStringLiteral("[WindowsInfo] watching file: %1 -> %2")
                                 .arg(m_watchedFilePath)
                                 .arg(m_fileWatcher->addPath(m_watchedFilePath));
    }

    // Watch the closest existing ancestor directory so first-time directory
    // creation (e.g. state/wallpaper created by the CLI) is observed too.
    QString dir = QFileInfo(m_watchedFilePath).absolutePath();
    while (!dir.isEmpty() && !QDir(dir).exists())
        dir = QFileInfo(dir).absolutePath();
    if (dir.isEmpty())
        return;
    const QStringList watchedDirs = m_fileWatcher->directories();
    if (watchedDirs.size() == 1 && normalizedPath(watchedDirs.first()) == normalizedPath(dir))
        return;
    if (!watchedDirs.isEmpty())
        m_fileWatcher->removePaths(watchedDirs);
    if (QDir(dir).exists()) {
        qInfo().noquote() << QStringLiteral("[WindowsInfo] watching dir: %1 -> %2")
                                 .arg(dir)
                                 .arg(m_fileWatcher->addPath(dir));
    }
}

void WindowsInfo::watchFile(const QString &path)
{
    ensureFileWatcher();
    const QString normalized = normalizedPath(path);
    qInfo().noquote() << QStringLiteral("[WindowsInfo] watchFile: %1 (normalized %2)").arg(path, normalized);
    if (m_watchedFilePath == normalized && !m_fileWatcher->directories().isEmpty())
        return;
    const QStringList oldFiles = m_fileWatcher->files();
    const QStringList oldDirs = m_fileWatcher->directories();
    if (!oldFiles.isEmpty())
        m_fileWatcher->removePaths(oldFiles);
    if (!oldDirs.isEmpty())
        m_fileWatcher->removePaths(oldDirs);
    m_watchedFilePath = normalized;
    // QFileSystemWatcher cannot watch a path that does not exist yet.  The
    // state directory belongs to Hyprora, so create it eagerly and watch its
    // exact directory; otherwise the very first external wallpaper change
    // could create the file before the ancestor watcher has re-armed.
    const QString parent = QFileInfo(normalized).absolutePath();
    if (!parent.isEmpty())
        QDir().mkpath(parent);
    armWatchedFile();
}

void WindowsInfo::refresh()
{
    poll();
}

void WindowsInfo::updateScreen(const QPointer<ShellScreen> &wrapper)
{
    Q_UNUSED(wrapper);
}

void WindowsInfo::poll()
{
    QString title;
    QString className;
    QString address;
    int pid = 0;
    bool caps = false;
    bool num = false;
    QString layout;
    bool hasBattery = false;
    double battery = 1.0;
    bool charging = false;
    bool onBattery = false;
    int batteryLifeTime = 0;
    int powerProfile = 1;
    bool network = false;

#ifdef Q_OS_WIN
    const HWND hwnd = GetForegroundWindow();
    if (hwnd) {
        wchar_t titleBuf[512] = {};
        GetWindowTextW(hwnd, titleBuf, 512);
        title = QString::fromWCharArray(titleBuf);

        wchar_t classBuf[256] = {};
        GetClassNameW(hwnd, classBuf, 256);
        className = QString::fromWCharArray(classBuf);

        DWORD windowPid = 0;
        const DWORD threadId = GetWindowThreadProcessId(hwnd, &windowPid);
        pid = static_cast<int>(windowPid);
        address = QStringLiteral("0x%1").arg(reinterpret_cast<quintptr>(hwnd), 0, 16);

        const HKL hkl = GetKeyboardLayout(threadId);
        const LANGID langId = LOWORD(reinterpret_cast<quintptr>(hkl));
        const quint16 primary = PRIMARYLANGID(langId);
        if (primary == LANG_ENGLISH)
            layout = QStringLiteral("EN");
        else if (primary == LANG_RUSSIAN)
            layout = QStringLiteral("RU");
        else {
            wchar_t localeName[LOCALE_NAME_MAX_LENGTH] = {};
            if (LCIDToLocaleName(MAKELCID(langId, SORT_DEFAULT), localeName, LOCALE_NAME_MAX_LENGTH, 0) > 0)
                layout = QString::fromWCharArray(localeName).left(2).toUpper();
            else
                layout = QStringLiteral("EN");
        }
    } else {
        layout = QStringLiteral("EN");
    }

    caps = (GetKeyState(VK_CAPITAL) & 1) != 0;
    num = (GetKeyState(VK_NUMLOCK) & 1) != 0;

    SYSTEM_POWER_STATUS power {};
    if (GetSystemPowerStatus(&power)) {
        hasBattery = power.BatteryFlag != 128 && power.BatteryFlag != 255;
        if (power.BatteryLifePercent != 255)
            battery = qBound(0.0, static_cast<double>(power.BatteryLifePercent) / 100.0, 1.0);
        charging = power.ACLineStatus == 1;
        onBattery = power.ACLineStatus == 0;
        batteryLifeTime = power.BatteryLifeTime == static_cast<DWORD>(-1) ? 0 : static_cast<int>(power.BatteryLifeTime);
    }

    {
        GUID *active = nullptr;
        if (SUCCEEDED(PowerGetActiveScheme(nullptr, &active)) && active) {
            if (IsEqualGUID(*active, GUID_MAX_POWER_SAVINGS))
                powerProfile = 0;
            else if (IsEqualGUID(*active, GUID_MIN_POWER_SAVINGS))
                powerProfile = 2;
            else
                powerProfile = 1;
            CoTaskMemFree(active);
        }
    }

    DWORD networkFlags = 0;
    network = InternetGetConnectedState(&networkFlags, 0) != FALSE;

    // Real CPU / memory / uptime samples (used by the Dashboard).
    double cpuUsage = m_cpuUsage;
    double memoryPercent = m_memoryPercent;
    int memoryUsedMb = m_memoryUsedMb;
    int memoryTotalMb = m_memoryTotalMb;
    int uptimeSeconds = m_uptimeSeconds;
    {
        FILETIME idleTime {}, kernelTime {}, userTime {};
        if (GetSystemTimes(&idleTime, &kernelTime, &userTime)) {
            auto toU64 = [](const FILETIME &ft) -> quint64 {
                ULARGE_INTEGER value;
                value.LowPart = ft.dwLowDateTime;
                value.HighPart = ft.dwHighDateTime;
                return value.QuadPart;
            };
            const quint64 idle = toU64(idleTime);
            const quint64 kernel = toU64(kernelTime);
            const quint64 user = toU64(userTime);
            if (m_cpuPrimed) {
                const quint64 idleDelta = idle - m_prevIdleTime;
                const quint64 kernelDelta = kernel - m_prevKernelTime;
                const quint64 userDelta = user - m_prevUserTime;
                const quint64 total = kernelDelta + userDelta;
                if (total > 0) {
                    const double usage = 1.0 - static_cast<double>(idleDelta) / static_cast<double>(total);
                    cpuUsage = qBound(0.0, usage, 1.0);
                }
            }
            m_prevIdleTime = idle;
            m_prevKernelTime = kernel;
            m_prevUserTime = user;
            m_cpuPrimed = true;
        }
        MEMORYSTATUSEX memory {};
        memory.dwLength = sizeof(memory);
        if (GlobalMemoryStatusEx(&memory)) {
            memoryTotalMb = static_cast<int>(memory.ullTotalPhys / (1024 * 1024));
            memoryUsedMb = static_cast<int>((memory.ullTotalPhys - memory.ullAvailPhys) / (1024 * 1024));
            memoryPercent = memoryTotalMb > 0 ? static_cast<double>(memoryUsedMb) / memoryTotalMb : 0.0;
        }
        uptimeSeconds = static_cast<int>(GetTickCount64() / 1000ULL);
    }
#endif

    const bool didChange = title != m_title || className != m_class || address != m_address
        || pid != m_pid || caps != m_caps || num != m_num || layout != m_layout
        || hasBattery != m_hasBattery || !qFuzzyCompare(battery + 1.0, m_battery + 1.0)
        || charging != m_charging || onBattery != m_onBattery || batteryLifeTime != m_batteryLifeTime
        || powerProfile != m_powerProfile || network != m_network;
    if (didChange) {
        m_title = title;
        m_class = className;
        m_address = address;
        m_pid = pid;
        m_caps = caps;
        m_num = num;
        m_layout = layout;
        m_hasBattery = hasBattery;
        m_battery = battery;
        m_charging = charging;
        m_onBattery = onBattery;
        m_batteryLifeTime = batteryLifeTime;
        m_powerProfile = powerProfile;
        m_network = network;
        emit changed();
    }

#ifdef Q_OS_WIN
    if (!qFuzzyCompare(cpuUsage + 0.001, m_cpuUsage + 0.001)
        || !qFuzzyCompare(memoryPercent + 0.001, m_memoryPercent + 0.001)
        || memoryUsedMb != m_memoryUsedMb || memoryTotalMb != m_memoryTotalMb
        || uptimeSeconds != m_uptimeSeconds) {
        m_cpuUsage = cpuUsage;
        m_memoryPercent = memoryPercent;
        m_memoryUsedMb = memoryUsedMb;
        m_memoryTotalMb = memoryTotalMb;
        m_uptimeSeconds = uptimeSeconds;
        emit systemStatsChanged();
    }
    pollWindows();
    pollAudio();
#endif
}

#ifdef Q_OS_WIN

namespace {

void CALLBACK hyproraWinEventProc(HWINEVENTHOOK, DWORD event, HWND hwnd, LONG idObject, LONG idChild,
                                  DWORD, DWORD)
{
    WindowsInfo *self = WindowsInfo::instance();
    if (!self)
        return;
    switch (event) {
    case EVENT_SYSTEM_FOREGROUND:
    case EVENT_SYSTEM_MINIMIZESTART:
    case EVENT_SYSTEM_MINIMIZEEND:
    case EVENT_SYSTEM_MOVESIZEEND:
    case EVENT_OBJECT_CLOAKED:
    case EVENT_OBJECT_UNCLOAKED:
        break;
    case EVENT_OBJECT_LOCATIONCHANGE:
        if (idObject != OBJID_WINDOW || idChild != CHILDID_SELF || !hwnd)
            return;
        // Only the foreground top-level window's geometry can change the
        // fullscreen / maximized state the bar reacts to.
        if (GetAncestor(hwnd, GA_ROOT) != GetForegroundWindow())
            return;
        break;
    default:
        return;
    }
    self->scheduleWindowsPoll();
}

} // namespace

void WindowsInfo::installWinEventHooks()
{
    if (m_winEventHookCount > 0)
        return;
    const DWORD flags = WINEVENT_OUTOFCONTEXT | WINEVENT_SKIPOWNPROCESS;
    auto add = [this, flags](DWORD minEvent, DWORD maxEvent) {
        if (m_winEventHookCount >= static_cast<int>(std::size(m_winEventHooks)))
            return;
        if (HWINEVENTHOOK hook = SetWinEventHook(minEvent, maxEvent, nullptr, hyproraWinEventProc, 0, 0, flags))
            m_winEventHooks[m_winEventHookCount++] = hook;
    };
    // Foreground change, minimize/restore, move/size end.
    add(EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_MINIMIZEEND);
    // Borderless fullscreen toggles (e.g. F11) resize the foreground window
    // without changing focus.
    add(EVENT_OBJECT_LOCATIONCHANGE, EVENT_OBJECT_LOCATIONCHANGE);
    // Virtual desktop switches cloak/uncloak windows.
    add(EVENT_OBJECT_CLOAKED, EVENT_OBJECT_UNCLOAKED);
}

void WindowsInfo::uninstallWinEventHooks()
{
    for (int i = 0; i < m_winEventHookCount; ++i) {
        if (m_winEventHooks[i])
            UnhookWinEvent(static_cast<HWINEVENTHOOK>(m_winEventHooks[i]));
        m_winEventHooks[i] = nullptr;
    }
    m_winEventHookCount = 0;
}

void WindowsInfo::scheduleWindowsPoll()
{
    // Restarting the single-shot timer coalesces bursts (drag, snap animation)
    // into one enumeration right after the event settles.
    m_windowsPollTimer.start();
}

void WindowsInfo::pollWindows()
{
    struct Collect {
        DWORD ownPid = 0;
        HWND foreground = nullptr;
        IVirtualDesktopManager *desktopManager = nullptr;
        WindowsInfo *self = nullptr;
        QVariantList result;
    } collect;

    collect.ownPid = GetCurrentProcessId();
    collect.foreground = GetForegroundWindow();
    collect.desktopManager = static_cast<IVirtualDesktopManager *>(m_virtualDesktopManager);
    collect.self = this;

    const qulonglong foregroundKey = reinterpret_cast<qulonglong>(collect.foreground);
    if (foregroundKey != 0 && foregroundKey != m_lastForeground) {
        m_lastForeground = foregroundKey;
        m_focusOrder.insert(foregroundKey, ++m_focusCounter);
    }

    EnumWindows(
        [](HWND hwnd, LPARAM lParam) -> BOOL {
            auto *ctx = reinterpret_cast<Collect *>(lParam);
            if (!IsWindowVisible(hwnd))
                return TRUE;

            const LONG_PTR exStyle = GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
            if ((exStyle & WS_EX_TOOLWINDOW) != 0)
                return TRUE;
            const HWND owner = GetWindow(hwnd, GW_OWNER);
            if (owner && (exStyle & WS_EX_APPWINDOW) == 0)
                return TRUE;

            DWORD windowPid = 0;
            GetWindowThreadProcessId(hwnd, &windowPid);
            if (windowPid == ctx->ownPid || windowPid == 0)
                return TRUE;

            DWORD cloaked = 0;
            if (SUCCEEDED(DwmGetWindowAttribute(hwnd, DWMWA_CLOAKED, &cloaked, sizeof(cloaked))) && cloaked != 0)
                return TRUE;

            const int titleLength = GetWindowTextLengthW(hwnd);
            if (titleLength <= 0)
                return TRUE;
            wchar_t titleBuf[512] = {};
            const int copied = GetWindowTextW(hwnd, titleBuf, 511);
            if (copied <= 0)
                return TRUE;
            const QString title = QString::fromWCharArray(titleBuf, copied);

            wchar_t classBuf[256] = {};
            GetClassNameW(hwnd, classBuf, 256);
            const QString className = QString::fromWCharArray(classBuf);
            if (isShellSurfaceClass(className))
                return TRUE;

            RECT frame {};
            if (FAILED(DwmGetWindowAttribute(hwnd, DWMWA_EXTENDED_FRAME_BOUNDS, &frame, sizeof(frame))))
                GetWindowRect(hwnd, &frame);
            const int width = frame.right - frame.left;
            const int height = frame.bottom - frame.top;
            if (width < 24 || height < 24)
                return TRUE;

            bool onCurrent = true;
            if (ctx->desktopManager) {
                BOOL current = TRUE;
                if (SUCCEEDED(ctx->desktopManager->IsWindowOnCurrentVirtualDesktop(hwnd, &current)))
                    onCurrent = current != FALSE;
            }

            const UINT dpi = GetDpiForWindow(hwnd);
            const double scale = static_cast<double>(dpi > 0 ? dpi : 96) / 96.0;

            // Fullscreen detection: a borderless (no caption, no thick frame),
            // non-minimized window that covers its entire monitor and is not a
            // plain Win32 maximized window (IsZoomed).  Maximized windows in
            // Windows cover only the work area / keep their resize frame and
            // must not hide the bar or desktop frame.
            const BOOL minimized = IsIconic(hwnd) != FALSE;
            const BOOL zoomed = IsZoomed(hwnd) != FALSE;
            const LONG_PTR style = GetWindowLongPtrW(hwnd, GWL_STYLE);
            const bool hasCaption = (style & WS_CAPTION) == WS_CAPTION;
            const bool hasThickFrame = (style & WS_THICKFRAME) != 0;
            RECT monitorRect {};
            bool hasMonitorRect = false;
            if (const HMONITOR monitor = MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST)) {
                MONITORINFO monitorInfo {};
                monitorInfo.cbSize = sizeof(monitorInfo);
                if (GetMonitorInfoW(monitor, &monitorInfo)) {
                    monitorRect = monitorInfo.rcMonitor;
                    hasMonitorRect = true;
                }
            }
            const int tolerance = qMax(2, qRound(2.0 * scale));
            const bool coversMonitor = hasMonitorRect
                && frame.left <= monitorRect.left + tolerance
                && frame.top <= monitorRect.top + tolerance
                && frame.right >= monitorRect.right - tolerance
                && frame.bottom >= monitorRect.bottom - tolerance;
            const bool fullscreen = !minimized && !zoomed && coversMonitor
                && !hasCaption && !hasThickFrame;

            // Executable path and application id (the executable base name) used
            // to group taskbar buttons per application and resolve their icons.
            QString executable;
            HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, windowPid);
            if (process) {
                wchar_t pathBuf[MAX_PATH * 2] = {};
                DWORD pathSize = static_cast<DWORD>(std::size(pathBuf));
                if (QueryFullProcessImageNameW(process, 0, pathBuf, &pathSize) && pathSize > 0)
                    executable = QString::fromWCharArray(pathBuf, static_cast<int>(pathSize));
                CloseHandle(process);
            }
            QString appId = QFileInfo(executable).completeBaseName().toLower();
            if (appId.isEmpty())
                appId = className.toLower();

            const qulonglong key = reinterpret_cast<qulonglong>(hwnd);
            const int focusOrder = ctx->self->m_focusOrder.value(key, 0);

            QVariantMap entry;
            entry.insert(QStringLiteral("title"), title);
            entry.insert(QStringLiteral("class"), className);
            entry.insert(QStringLiteral("appId"), appId);
            entry.insert(QStringLiteral("executable"), executable);
            entry.insert(QStringLiteral("address"), hwndAddress(hwnd));
            entry.insert(QStringLiteral("hwnd"), static_cast<qlonglong>(reinterpret_cast<qintptr>(hwnd)));
            entry.insert(QStringLiteral("pid"), static_cast<int>(windowPid));
            entry.insert(QStringLiteral("x"), qRound(frame.left / scale));
            entry.insert(QStringLiteral("y"), qRound(frame.top / scale));
            entry.insert(QStringLiteral("width"), qRound(width / scale));
            entry.insert(QStringLiteral("height"), qRound(height / scale));
            entry.insert(QStringLiteral("minimized"), minimized != FALSE);
            entry.insert(QStringLiteral("maximized"), zoomed != FALSE);
            entry.insert(QStringLiteral("fullscreen"), fullscreen);
            entry.insert(QStringLiteral("focused"), hwnd == ctx->foreground);
            entry.insert(QStringLiteral("focusOrder"), focusOrder);
            entry.insert(QStringLiteral("currentDesktop"), onCurrent);
            ctx->result.append(entry);
            return TRUE;
        },
        reinterpret_cast<LPARAM>(&collect));

    if (collect.result != m_windows) {
        m_windows = collect.result;
        emit windowsChanged();
    }
}

bool WindowsInfo::setPowerProfile(int profile)
{
    const GUID *scheme = nullptr;
    if (profile == 0)
        scheme = &GUID_MAX_POWER_SAVINGS;
    else if (profile == 2)
        scheme = &GUID_MIN_POWER_SAVINGS;
    else
        scheme = &GUID_TYPICAL_POWER_SAVINGS;
    const bool ok = SUCCEEDED(PowerSetActiveScheme(nullptr, scheme));
    poll();
    return ok;
}

void WindowsInfo::pollAudio()
{
    if (!m_audioEndpoint) {
        IMMDeviceEnumerator *enumerator = nullptr;
        if (FAILED(CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL,
                                    IID_PPV_ARGS(&enumerator))))
            return;
        IMMDevice *device = nullptr;
        const HRESULT deviceResult = enumerator->GetDefaultAudioEndpoint(eRender, eConsole, &device);
        enumerator->Release();
        if (FAILED(deviceResult) || !device)
            return;
        IAudioEndpointVolume *endpoint = nullptr;
        const HRESULT activateResult = device->Activate(__uuidof(IAudioEndpointVolume), CLSCTX_ALL, nullptr,
                                                        reinterpret_cast<void **>(&endpoint));
        device->Release();
        if (FAILED(activateResult) || !endpoint)
            return;
        m_audioEndpoint = endpoint;
    }

    auto *endpoint = static_cast<IAudioEndpointVolume *>(m_audioEndpoint);
    float scalar = 0.0f;
    BOOL mute = FALSE;
    if (FAILED(endpoint->GetMasterVolumeLevelScalar(&scalar)) || FAILED(endpoint->GetMute(&mute))) {
        endpoint->Release();
        m_audioEndpoint = nullptr;
        return;
    }
    const int percent = qBound(0, qRound(scalar * 100.0f), 100);
    const bool muted = mute != FALSE;
    if (percent != m_volumePercent || muted != m_muted) {
        m_volumePercent = percent;
        m_muted = muted;
        emit audioChanged();
    }
}

bool WindowsInfo::sessionCommand(const QString &rawCommand)
{
    QString command = rawCommand;
    command.remove(QLatin1Char('-'));
    command.remove(QLatin1Char('_'));
    command = command.toLower();
    if (command.isEmpty())
        return false;

    if (command == QStringLiteral("logout") || command == QStringLiteral("logoff")
        || command == QStringLiteral("terminate") || command == QStringLiteral("terminateuser")) {
        enableShutdownPrivilege();
        return ExitWindowsEx(EWX_LOGOFF, 0) != FALSE;
    }
    if (command == QStringLiteral("lock") || command == QStringLiteral("lockscreen")) {
        return LockWorkStation() != FALSE;
    }
    if (command == QStringLiteral("suspend") || command == QStringLiteral("sleep")) {
        enableShutdownPrivilege();
        return SetSuspendState(FALSE, FALSE, FALSE) != FALSE;
    }
    if (command == QStringLiteral("hibernate")) {
        enableShutdownPrivilege();
        return SetSuspendState(TRUE, FALSE, FALSE) != FALSE;
    }
    if (command == QStringLiteral("suspendthenhibernate")) {
        enableShutdownPrivilege();
        return SetSuspendState(FALSE, FALSE, FALSE) != FALSE;
    }
    if (command == QStringLiteral("poweroff") || command == QStringLiteral("shutdown")) {
        enableShutdownPrivilege();
        return ExitWindowsEx(EWX_POWEROFF | EWX_FORCEIFHUNG, 0) != FALSE;
    }
    if (command == QStringLiteral("reboot") || command == QStringLiteral("restart")) {
        enableShutdownPrivilege();
        return ExitWindowsEx(EWX_REBOOT | EWX_FORCEIFHUNG, 0) != FALSE;
    }
    return false;
}

void WindowsInfo::launch(const QString &command)
{
    const QString trimmed = command.trimmed();
    if (trimmed.isEmpty())
        return;

    const QFileInfo fileInfo(trimmed);
    if (trimmed.startsWith(QStringLiteral("shell:"), Qt::CaseInsensitive)) {
        QProcess::startDetached(QStringLiteral("explorer.exe"), {trimmed});
        return;
    }
    if (fileInfo.exists() || trimmed.contains(QStringLiteral("://"))
        || trimmed.startsWith(QStringLiteral("mailto:"), Qt::CaseInsensitive)) {
        const QString native = fileInfo.exists() ? QDir::toNativeSeparators(fileInfo.absoluteFilePath()) : trimmed;
        const std::wstring wide = native.toStdWString();
        ShellExecuteW(nullptr, L"open", wide.c_str(), nullptr, nullptr, SW_SHOWNORMAL);
        return;
    }
    ShellExecuteW(nullptr, L"open", trimmed.toStdWString().c_str(), nullptr, nullptr, SW_SHOWNORMAL);
}

QVariantList WindowsInfo::collectApplications()
{
    QVariantList result;
    QSet<QString> seenIds;
    QSet<QString> seenNames;

    const auto knownFolderPath = [](REFKNOWNFOLDERID folder) {
        PWSTR path = nullptr;
        QString out;
        if (SUCCEEDED(SHGetKnownFolderPath(folder, 0, nullptr, &path)) && path) {
            out = QString::fromWCharArray(path);
            CoTaskMemFree(path);
        }
        return out;
    };
    const QStringList roots = {
        knownFolderPath(FOLDERID_Programs),
        knownFolderPath(FOLDERID_CommonPrograms),
    };

    for (const QString &root : roots) {
        if (root.isEmpty() || !QDir(root).exists())
            continue;
        QDirIterator it(root, {QStringLiteral("*.lnk")}, QDir::Files, QDirIterator::Subdirectories);
        while (it.hasNext()) {
            const QString path = it.next();
            const QString name = QFileInfo(path).completeBaseName();
            if (name.isEmpty() || name.contains(QStringLiteral("Uninstall"), Qt::CaseInsensitive))
                continue;

            QString arguments;
            QString workingDirectory;
            QString target = resolveShellLink(path, &arguments, &workingDirectory);
            const bool hasTarget = !target.isEmpty() && QFileInfo::exists(target);
            QString iconPath = hasTarget ? target : path;

            QString appId;
            if (hasTarget)
                appId = QFileInfo(target).completeBaseName().toLower();
            else
                appId = name.toLower().simplified().replace(QLatin1Char(' '), QLatin1Char('-'));
            if (appId.isEmpty() || seenIds.contains(appId) || seenNames.contains(name.toLower()))
                continue;
            seenIds.insert(appId);
            seenNames.insert(name.toLower());

            QStringList command;
            if (hasTarget) {
                command << QDir::toNativeSeparators(target);
                if (!arguments.trimmed().isEmpty())
                    command << arguments.trimmed();
            } else {
                command << QDir::toNativeSeparators(path);
            }

            QVariantMap entry;
            entry.insert(QStringLiteral("id"), appId);
            entry.insert(QStringLiteral("name"), name);
            entry.insert(QStringLiteral("genericName"), QString());
            entry.insert(QStringLiteral("comment"), QString());
            entry.insert(QStringLiteral("exec"), QDir::toNativeSeparators(hasTarget ? target : path));
            entry.insert(QStringLiteral("command"), command);
            entry.insert(QStringLiteral("workingDirectory"), workingDirectory);
            entry.insert(QStringLiteral("icon"), iconPath);
            entry.insert(QStringLiteral("startupClass"), appId);
            entry.insert(QStringLiteral("runInTerminal"), false);
            entry.insert(QStringLiteral("noDisplay"), false);
            entry.insert(QStringLiteral("categories"), QStringList());
            entry.insert(QStringLiteral("source"), QStringLiteral("startmenu"));
            result.append(entry);
        }
    }

    IShellItem *appsFolder = nullptr;
    if (SUCCEEDED(SHGetKnownFolderItem(FOLDERID_AppsFolder, KF_FLAG_DEFAULT, nullptr, IID_PPV_ARGS(&appsFolder)))
        && appsFolder) {
        IEnumShellItems *items = nullptr;
        if (SUCCEEDED(appsFolder->BindToHandler(nullptr, BHID_EnumItems, IID_PPV_ARGS(&items))) && items) {
            IShellItem *item = nullptr;
            while (items->Next(1, &item, nullptr) == S_OK && item) {
                PWSTR displayName = nullptr;
                PWSTR parsingName = nullptr;
                const bool hasName = SUCCEEDED(item->GetDisplayName(SIGDN_NORMALDISPLAY, &displayName)) && displayName;
                const bool hasParsing = SUCCEEDED(item->GetDisplayName(SIGDN_PARENTRELATIVEPARSING, &parsingName))
                    && parsingName;
                if (hasName && hasParsing) {
                    const QString name = QString::fromWCharArray(displayName);
                    const QString parsing = QString::fromWCharArray(parsingName);
                    const QString exec = QStringLiteral("shell:AppsFolder\\") + parsing;
                    const QString key = name.toLower();
                    if (!name.isEmpty() && !seenIds.contains(key) && !seenNames.contains(key)) {
                        // UWP ids look like "FamilyName!AppId"; start menu shortcuts
                        // have already claimed plain executable ids.
                        QString appId = parsing.section(QLatin1Char('!'), 0, 0).toLower();
                        if (appId.isEmpty() || seenIds.contains(appId))
                            appId = key.simplified().replace(QLatin1Char(' '), QLatin1Char('-'));
                        if (!seenIds.contains(appId)) {
                            seenIds.insert(appId);
                            seenNames.insert(key);
                            QVariantMap entry;
                            entry.insert(QStringLiteral("id"), appId);
                            entry.insert(QStringLiteral("name"), name);
                            entry.insert(QStringLiteral("genericName"), QString());
                            entry.insert(QStringLiteral("comment"), QString());
                            entry.insert(QStringLiteral("exec"), exec);
                            entry.insert(QStringLiteral("command"), QStringList{exec});
                            entry.insert(QStringLiteral("workingDirectory"), QString());
                            entry.insert(QStringLiteral("icon"), QString());
                            entry.insert(QStringLiteral("startupClass"), appId);
                            entry.insert(QStringLiteral("runInTerminal"), false);
                            entry.insert(QStringLiteral("noDisplay"), false);
                            entry.insert(QStringLiteral("categories"), QStringList());
                            entry.insert(QStringLiteral("source"), QStringLiteral("apps"));
                            result.append(entry);
                        }
                    }
                }
                if (displayName)
                    CoTaskMemFree(displayName);
                if (parsingName)
                    CoTaskMemFree(parsingName);
                item->Release();
                item = nullptr;
            }
            items->Release();
        }
        appsFolder->Release();
    }

    std::sort(result.begin(), result.end(), [](const QVariant &a, const QVariant &b) {
        return a.toMap().value(QStringLiteral("name")).toString().compare(
                   b.toMap().value(QStringLiteral("name")).toString(), Qt::CaseInsensitive)
            < 0;
    });
    return result;
}

QVariantList WindowsInfo::applications()
{
    if (m_applicationsLoaded)
        return m_applications;
    m_applications = collectApplications();
    m_applicationsLoaded = true;
    return m_applications;
}

QVariantList WindowsInfo::vpnConnections() const
{
    QVariantList result;
#ifdef Q_OS_WIN
    struct Active {
        QString name;
        QString state;
    };
    QList<Active> active;
    DWORD connSize = 0;
    DWORD connCount = 0;
    RasEnumConnectionsW(nullptr, &connSize, &connCount);
    if (connSize > 0) {
        QByteArray connBuffer(static_cast<int>(connSize), '\0');
        auto *connections = reinterpret_cast<RASCONNW *>(connBuffer.data());
        connections[0].dwSize = sizeof(RASCONNW);
        if (RasEnumConnectionsW(connections, &connSize, &connCount) == ERROR_SUCCESS) {
            for (DWORD i = 0; i < connCount; ++i) {
                Active a;
                a.name = QString::fromWCharArray(connections[i].szEntryName);
                RASCONNSTATUSW status {};
                status.dwSize = sizeof(RASCONNSTATUSW);
                if (RasGetConnectStatusW(connections[i].hrasconn, &status) == ERROR_SUCCESS
                    && status.rasconnstate == RASCS_Connected)
                    a.state = QStringLiteral("connected");
                else if (status.rasconnstate == RASCS_Disconnected)
                    a.state = QStringLiteral("disconnected");
                else
                    a.state = QStringLiteral("connecting");
                active.append(a);
            }
        }
    }
    auto stateFor = [&](const QString &name) {
        for (const Active &a : std::as_const(active))
            if (a.name.compare(name, Qt::CaseInsensitive) == 0)
                return a.state;
        return QStringLiteral("disconnected");
    };

    DWORD size = 0;
    DWORD count = 0;
    QSet<QString> emitted;
    RasEnumEntriesW(nullptr, nullptr, nullptr, &size, &count);
    if (size > 0) {
        QByteArray buffer(static_cast<int>(size), '\0');
        auto *entries = reinterpret_cast<RASENTRYNAMEW *>(buffer.data());
        entries[0].dwSize = sizeof(RASENTRYNAMEW);
        if (RasEnumEntriesW(nullptr, nullptr, entries, &size, &count) == ERROR_SUCCESS) {
            for (DWORD i = 0; i < count; ++i) {
                const QString name = QString::fromWCharArray(entries[i].szEntryName);
                emitted.insert(name.toLower());
                const QString state = stateFor(name);
                QVariantMap item;
                item.insert(QStringLiteral("name"), name);
                item.insert(QStringLiteral("connected"), state == QStringLiteral("connected"));
                item.insert(QStringLiteral("state"), state);
                result.append(item);
            }
        }
    }
    for (const Active &a : std::as_const(active)) {
        if (emitted.contains(a.name.toLower()))
            continue;
        QVariantMap item;
        item.insert(QStringLiteral("name"), a.name);
        item.insert(QStringLiteral("connected"), a.state == QStringLiteral("connected"));
        item.insert(QStringLiteral("state"), a.state);
        result.append(item);
    }
#endif
    return result;
}

bool WindowsInfo::focusWindow(const QString &address)
{
    HWND hwnd = hwndFromAddress(address);
    if (!hwnd || !IsWindow(hwnd))
        return false;
    if (IsIconic(hwnd))
        ShowWindow(hwnd, SW_RESTORE);
    const HWND foreground = GetForegroundWindow();
    const DWORD foregroundThread = foreground ? GetWindowThreadProcessId(foreground, nullptr) : 0;
    const DWORD targetThread = GetWindowThreadProcessId(hwnd, nullptr);
    const DWORD currentThread = GetCurrentThreadId();
    if (foregroundThread && foregroundThread != currentThread)
        AttachThreadInput(currentThread, foregroundThread, TRUE);
    if (targetThread && targetThread != currentThread)
        AttachThreadInput(currentThread, targetThread, TRUE);
    keybd_event(VK_MENU, 0, 0, 0);
    keybd_event(VK_MENU, 0, KEYEVENTF_KEYUP, 0);
    BringWindowToTop(hwnd);
    SetForegroundWindow(hwnd);
    SetFocus(hwnd);
    if (targetThread && targetThread != currentThread)
        AttachThreadInput(currentThread, targetThread, FALSE);
    if (foregroundThread && foregroundThread != currentThread)
        AttachThreadInput(currentThread, foregroundThread, FALSE);
    return GetForegroundWindow() == hwnd;
}

bool WindowsInfo::minimizeWindow(const QString &address)
{
    HWND hwnd = hwndFromAddress(address);
    if (!hwnd || !IsWindow(hwnd))
        return false;
    return ShowWindow(hwnd, SW_MINIMIZE) != FALSE;
}

bool WindowsInfo::maximizeWindow(const QString &address)
{
    HWND hwnd = hwndFromAddress(address);
    if (!hwnd || !IsWindow(hwnd))
        return false;
    return ShowWindow(hwnd, IsZoomed(hwnd) ? SW_RESTORE : SW_MAXIMIZE) != FALSE;
}

bool WindowsInfo::closeWindow(const QString &address)
{
    HWND hwnd = hwndFromAddress(address);
    if (!hwnd || !IsWindow(hwnd))
        return false;
    return PostMessageW(hwnd, WM_CLOSE, 0, 0) != FALSE;
}

bool WindowsInfo::switchDesktop(int delta)
{
    if (delta == 0)
        return true;
    const WORD arrow = delta > 0 ? VK_RIGHT : VK_LEFT;
    const int steps = qMin(qAbs(delta), 10);
    INPUT inputs[4] = {};
    inputs[0].type = INPUT_KEYBOARD;
    inputs[0].ki.wVk = VK_LWIN;
    inputs[1].type = INPUT_KEYBOARD;
    inputs[1].ki.wVk = VK_CONTROL;
    inputs[2].type = INPUT_KEYBOARD;
    inputs[2].ki.wVk = arrow;
    inputs[3].type = INPUT_KEYBOARD;
    inputs[3].ki.wVk = arrow;
    inputs[3].ki.dwFlags = KEYEVENTF_KEYUP;
    BOOL sent = TRUE;
    for (int step = 0; step < steps && sent; ++step)
        sent = SendInput(4, inputs, sizeof(INPUT)) == 4;
    INPUT ups[3] = {};
    ups[0].type = INPUT_KEYBOARD;
    ups[0].ki.wVk = arrow;
    ups[0].ki.dwFlags = KEYEVENTF_KEYUP;
    ups[1].type = INPUT_KEYBOARD;
    ups[1].ki.wVk = VK_CONTROL;
    ups[1].ki.dwFlags = KEYEVENTF_KEYUP;
    ups[2].type = INPUT_KEYBOARD;
    ups[2].ki.wVk = VK_LWIN;
    ups[2].ki.dwFlags = KEYEVENTF_KEYUP;
    SendInput(3, ups, sizeof(INPUT));
    return sent != FALSE;
}

void WindowsInfo::setVolumePercent(int percent)
{
    pollAudio();
    auto *endpoint = static_cast<IAudioEndpointVolume *>(m_audioEndpoint);
    if (!endpoint)
        return;
    const int clamped = qBound(0, percent, 100);
    endpoint->SetMasterVolumeLevelScalar(static_cast<float>(clamped) / 100.0f, nullptr);
    pollAudio();
}

void WindowsInfo::toggleMute()
{
    pollAudio();
    auto *endpoint = static_cast<IAudioEndpointVolume *>(m_audioEndpoint);
    if (!endpoint)
        return;
    BOOL mute = FALSE;
    if (FAILED(endpoint->GetMute(&mute)))
        return;
    endpoint->SetMute(mute ? FALSE : TRUE, nullptr);
    pollAudio();
}

#endif
