// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "core/Logging.h"

#include "platform/windows/UserPaths.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QMutex>
#include <QMutexLocker>
#include <QString>

#include <cstdio>

namespace {

QMutex g_mutex;
QFile g_file;
QString g_logPath;
bool g_handlerInstalled = false;

const char *levelName(QtMsgType type)
{
    switch (type) {
    case QtDebugMsg:
        return "DEBUG";
    case QtInfoMsg:
        return "INFO";
    case QtWarningMsg:
        return "WARN";
    case QtCriticalMsg:
        return "CRIT";
    case QtFatalMsg:
        return "FATAL";
    }
    return "LOG";
}

void messageHandler(QtMsgType type, const QMessageLogContext &context, const QString &message)
{
    const QString category = (context.category && *context.category)
        ? QStringLiteral(" [%1]").arg(QString::fromUtf8(context.category))
        : QString();

    const QString line = QStringLiteral("%1 %2%3 %4")
        .arg(QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd HH:mm:ss.zzz")),
             QString::fromLatin1(levelName(type)),
             category,
             message);

    QMutexLocker locker(&g_mutex);
    if (g_file.isOpen()) {
        const QByteArray utf8 = line.toUtf8();
        g_file.write(utf8);
        g_file.write("\n");
        g_file.flush();
    }
    std::fprintf(stderr, "%s\n", line.toLocal8Bit().constData());
    std::fflush(stderr);
}

} // namespace

namespace Hyprora::Core::Logging {

QString logFilePath()
{
    QMutexLocker locker(&g_mutex);
    return g_logPath;
}

bool initialize()
{
    QMutexLocker locker(&g_mutex);
    if (g_handlerInstalled)
        return g_file.isOpen();

    const QString logDir = QDir(Platform::Windows::localAppDataDir()).filePath(QStringLiteral("logs"));
    if (!QDir().mkpath(logDir))
        std::fprintf(stderr, "Hyprora: could not create log directory\n");
    g_logPath = QDir(logDir).filePath(QStringLiteral("prototype.log"));

    g_file.setFileName(g_logPath);
    const bool opened = g_file.open(QIODevice::WriteOnly | QIODevice::Append);

    qInstallMessageHandler(messageHandler);
    g_handlerInstalled = true;
    return opened;
}

void shutdown()
{
    QMutexLocker locker(&g_mutex);
    if (!g_handlerInstalled)
        return;
    qInstallMessageHandler(nullptr);
    g_handlerInstalled = false;
    if (g_file.isOpen()) {
        g_file.flush();
        g_file.close();
    }
}

} // namespace Hyprora::Core::Logging
