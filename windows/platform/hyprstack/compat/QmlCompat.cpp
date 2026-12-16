// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "platform/hyprstack/compat/QmlCompat.h"

#include <QGuiApplication>
#include <QJSValue>
#include <QScreen>
#include <QVariant>
#include <QtMath>

#ifdef Q_OS_WIN
#include <windows.h>
#include <wininet.h>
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

WindowsInfo::WindowsInfo(QObject *parent)
    : QObject(parent)
{
    if (auto *app = qobject_cast<QGuiApplication *>(QCoreApplication::instance())) {
        connect(app, &QGuiApplication::screenAdded, this, [this](QScreen *) { syncScreens(); });
        connect(app, &QGuiApplication::screenRemoved, this, [this](QScreen *) { syncScreens(); });
    }
    syncScreens();

    m_timer.setInterval(500);
    connect(&m_timer, &QTimer::timeout, this, &WindowsInfo::poll);
    m_timer.start();
    poll();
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
    }

    DWORD networkFlags = 0;
    network = InternetGetConnectedState(&networkFlags, 0) != FALSE;
#endif

    const bool didChange = title != m_title || className != m_class || address != m_address
        || pid != m_pid || caps != m_caps || num != m_num || layout != m_layout
        || hasBattery != m_hasBattery || !qFuzzyCompare(battery + 1.0, m_battery + 1.0)
        || charging != m_charging || onBattery != m_onBattery || network != m_network;
    if (!didChange)
        return;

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
    m_network = network;
    emit changed();
}
