// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "app/Application.h"

#include "app/PanelManager.h"
#include "platform/hyprstack/compat/WindowsServices.h"
#include "platform/windows/UserPaths.h"
#include "platform/windows/WindowStyle.h"
#include "platform/windows/qml/BackgroundWindow.h"
#include "platform/windows/qml/OverlayWindow.h"

#include <QColor>
#include <QCoreApplication>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QIcon>
#include <QPainter>
#include <QPixmap>
#include <QQmlEngine>
#include <QSaveFile>
#include <QScreen>
#include <QSvgRenderer>
#include <QSysInfo>
#include <QTimer>
#include <QtGlobal>

namespace Hyprora::App {

namespace {

// Registers the fonts embedded from the upstream Hyprstack assets so that QML
// can resolve "Google Sans Flex" and "Material Symbols Rounded" by family.
void registerBundledFonts()
{
    struct FontSpec {
        const char *resourcePath;
        const char *expectedFamily;
    };
    const FontSpec fonts[] = {
        {":/fonts/GoogleSansFlex.ttf", "Google Sans Flex"},
        {":/fonts/MaterialSymbolsRounded.ttf", "Material Symbols Rounded"},
    };

    for (const FontSpec &font : fonts) {
        const QString path = QString::fromLatin1(font.resourcePath);
        const QString expected = QString::fromLatin1(font.expectedFamily);
        const int id = QFontDatabase::addApplicationFont(path);
        if (id < 0) {
            qWarning().noquote()
                << QStringLiteral("[App] failed to register bundled font %1").arg(path);
            continue;
        }
        const QStringList families = QFontDatabase::applicationFontFamilies(id);
        const bool matches = families.contains(expected);
        qInfo().noquote()
            << QStringLiteral("[App] font loaded resource=%1 expected=%2 match=%3")
                   .arg(path,
                        expected,
                        matches ? QStringLiteral("true") : QStringLiteral("false"));
        if (!matches)
            qWarning().noquote()
                << QStringLiteral("[App] bundled font %1 did not report expected family %2 (got %3)")
                       .arg(path, expected, families.join(QLatin1Char(',')));
    }
}

// Renders the original Hyprora SVG (16:9 mark) into a square pixmap, letterboxed
// on its own #050505 background instead of stretching it.
QPixmap renderBrandingPixmap(QSvgRenderer &renderer, int size)
{
    QPixmap pixmap(size, size);
    pixmap.fill(QColor(QStringLiteral("#050505")));
    QPainter painter(&pixmap);
    painter.setRenderHint(QPainter::Antialiasing, true);
    painter.setRenderHint(QPainter::SmoothPixmapTransform, true);
    const QRectF viewBox = renderer.viewBoxF();
    const qreal scale = qMin(qreal(size) / viewBox.width(), qreal(size) / viewBox.height());
    const QSizeF target(viewBox.width() * scale, viewBox.height() * scale);
    const QRectF destination((size - target.width()) / 2.0, (size - target.height()) / 2.0,
                             target.width(), target.height());
    renderer.render(&painter, destination);
    return pixmap;
}

// Connects the original Hyprora SVG to the application/window icon.  The same
// mark is compiled into the executable as a multi-size .ico resource.
void applyBrandingIcon()
{
    QSvgRenderer renderer(QStringLiteral(":/branding/icon_hyprora.svg"));
    if (!renderer.isValid()) {
        qWarning().noquote() << QStringLiteral("[Branding] failed to load :/branding/icon_hyprora.svg");
        return;
    }

    QIcon icon;
    const int sizes[] = {16, 24, 32, 48, 64, 128, 256};
    for (int size : sizes)
        icon.addPixmap(renderBrandingPixmap(renderer, size));
    QGuiApplication::setWindowIcon(icon);
    qInfo().noquote() << QStringLiteral("[Branding] application icon set from :/branding/icon_hyprora.svg");
}

// The bundled default wallpaper ships as a PNG decode of the original
// hyprora-wallpaper.webp because the Qt runtime has no WebP plugin.  It is
// extracted under %LOCALAPPDATA%\Hyprora\state\wallpaper\default.png so the
// existing file-based wallpaper service and image cache can load it unchanged.
QString ensureDefaultWallpaper()
{
    const QString wallpaperDir = Platform::Windows::localAppDataDir()
        + QStringLiteral("/state/wallpaper");
    if (!QDir().mkpath(wallpaperDir)) {
        qWarning().noquote() << QStringLiteral("[Branding] failed to create %1").arg(wallpaperDir);
        return {};
    }

    const QString destination = wallpaperDir + QStringLiteral("/default.png");
    QFile source(QStringLiteral(":/branding/hyprora-wallpaper.png"));
    if (!source.open(QIODevice::ReadOnly)) {
        qWarning().noquote() << QStringLiteral("[Branding] failed to open bundled default wallpaper");
        return {};
    }
    const QByteArray payload = source.readAll();

    bool upToDate = false;
    QFile existing(destination);
    if (existing.exists() && existing.size() == payload.size() && existing.open(QIODevice::ReadOnly))
        upToDate = existing.readAll() == payload;

    if (!upToDate) {
        QSaveFile output(destination);
        if (!output.open(QIODevice::WriteOnly) || output.write(payload) != payload.size()
            || !output.commit()) {
            qWarning().noquote()
                << QStringLiteral("[Branding] failed to write default wallpaper %1").arg(destination);
            return {};
        }
    }
    qInfo().noquote() << QStringLiteral("[Branding] default wallpaper ready at %1").arg(destination);
    return destination;
}

} // namespace

Application::Application(QObject *parent)
    : QObject(parent)
{
}

Application::~Application()
{
    shutdown();
    delete m_panelManager;
    m_panelManager = nullptr;
    delete m_engine;
    m_engine = nullptr;
}

bool Application::initialize()
{
    qInfo().noquote() << QStringLiteral("[App] Hyprora %1 startup")
                             .arg(QCoreApplication::applicationVersion());
    qInfo().noquote() << QStringLiteral("[App] Qt runtime=%1 builtWith=%2")
                             .arg(QString::fromLatin1(qVersion()),
                                  QStringLiteral(QT_VERSION_STR));
    qInfo().noquote() << QStringLiteral("[App] OS=%1 kernel=%2 arch=%3")
                             .arg(QSysInfo::prettyProductName(),
                                  QSysInfo::kernelVersion(),
                                  QSysInfo::currentCpuArchitecture());
    logEnvironment();
    registerBundledFonts();
    applyBrandingIcon();
    ensureDefaultWallpaper();

    m_engine = new QQmlEngine(this);
    // Icons extracted from Windows executables/shortcuts for the taskbar and
    // launcher: image://winicon/<percent-encoded path>.
    m_engine->addImageProvider(QStringLiteral("winicon"), new WindowsIconProvider());
    // Original Hyprstack QML modules (patched minimally for Windows) live in
    // windows/qml-imports; the compiled C++ QML modules (Quickshell,
    // Hyprstack.Components, M3Shapes) land in the build qml/ directory.
    m_engine->addImportPath(QStringLiteral(HYPRORA_SOURCE_QML_IMPORT_DIR));
    m_engine->addImportPath(QStringLiteral(HYPRORA_BUILD_QML_DIR));
    m_engine->addImportPath(QCoreApplication::applicationDirPath() + QStringLiteral("/../qml"));
    qInfo().noquote() << QStringLiteral("[App] QML import paths: %1; %2")
                             .arg(QStringLiteral(HYPRORA_SOURCE_QML_IMPORT_DIR),
                                  QStringLiteral(HYPRORA_BUILD_QML_DIR));
    m_panelManager = new PanelManager(m_engine, this);
    connect(m_panelManager, &PanelManager::quitRequested, this, []() {
        qInfo().noquote() << QStringLiteral("[App] quit requested from panel");
        // Leave the current QML mouse handler before aboutToQuit destroys the
        // PanelWindow that is currently delivering the click.
        QTimer::singleShot(0, qApp, []() { QCoreApplication::quit(); });
    });
    connect(QCoreApplication::instance(), &QCoreApplication::aboutToQuit,
            this, &Application::shutdown, Qt::DirectConnection);

    if (!m_panelManager->start()) {
        qCritical().noquote() << QStringLiteral("[App] PanelManager failed to start");
        return false;
    }

    const QList<OverlayWindow *> panels = m_panelManager->panels();
    const QList<BackgroundWindow *> backgrounds = m_panelManager->backgrounds();
    qInfo().noquote() << QStringLiteral("[App] ready, visible shell windows=%1 backgrounds=%2")
                             .arg(panels.size())
                             .arg(backgrounds.size());
    for (OverlayWindow *panel : panels) {
        const auto info = Platform::Windows::queryPanelWindowStyle(reinterpret_cast<void *>(panel->winId()));
        qInfo().noquote() << QStringLiteral("[App] panel check %1")
                                 .arg(Platform::Windows::describeStyleInfo(info));
    }
    for (BackgroundWindow *background : backgrounds) {
        const auto info = Platform::Windows::queryPanelWindowStyle(reinterpret_cast<void *>(background->winId()));
        qInfo().noquote() << QStringLiteral("[App] background check %1")
                                 .arg(Platform::Windows::describeStyleInfo(info));
    }
    return true;
}

void Application::logEnvironment()
{
    const char *variables[] = {
        "QT_SCALE_FACTOR",
        "QT_SCREEN_SCALE_FACTORS",
        "QT_ENABLE_HIGHDPI_SCALING",
        "QT_SCALE_FACTOR_ROUNDING_POLICY",
    };
    for (const char *name : variables) {
        const bool present = qEnvironmentVariableIsSet(name);
        qInfo().noquote() << QStringLiteral("[App] env %1=%2")
                                 .arg(QString::fromLatin1(name),
                                      present ? qEnvironmentVariable(name) : QStringLiteral("<unset>"));
    }
}

void Application::shutdown()
{
    if (m_shutdownDone)
        return;
    m_shutdownDone = true;
    qInfo().noquote() << QStringLiteral("[App] shutdown: closing panels");
    if (m_panelManager)
        m_panelManager->shutdown();
    qInfo().noquote() << QStringLiteral("[App] shutdown complete");
}

} // namespace Hyprora::App
