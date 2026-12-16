// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors
//
// Ported from upstream hyprstack-shell shell/plugin/src/Hyprstack/Images/iutils.cpp

#include "iutils.hpp"

#include "cachingimageprovider.hpp"

#include <QJSEngine>
#include <QQmlEngine>

IUtils::IUtils(QObject *parent)
    : QObject(parent)
{
}

IUtils *IUtils::create(QQmlEngine *engine, QJSEngine *jsEngine)
{
    Q_UNUSED(jsEngine);

    engine->addImageProvider(QStringLiteral("ccache"),
                             new CachingImageProvider(CachingImageProvider::FillMode::Crop));
    engine->addImageProvider(QStringLiteral("fcache"),
                             new CachingImageProvider(CachingImageProvider::FillMode::Fit));
    engine->addImageProvider(QStringLiteral("scache"),
                             new CachingImageProvider(CachingImageProvider::FillMode::Stretch));

    return new IUtils(engine);
}

QUrl IUtils::urlForPath(const QString &path, int fillMode)
{
    if (path.isEmpty())
        return {};

    QString normalized = path;
    normalized.replace(QLatin1Char('\\'), QLatin1Char('/'));

    QString prefix;
    switch (fillMode) {
    case 1: // Image.PreserveAspectFit
        prefix = QStringLiteral("fcache");
        break;
    case 2: // Image.PreserveAspectCrop
        prefix = QStringLiteral("ccache");
        break;
    default: // Image.Stretch or any other ones
        prefix = QStringLiteral("scache");
        break;
    }

    QUrl url;
    url.setScheme(QStringLiteral("image"));
    url.setHost(prefix);
    url.setPath(normalized.startsWith(QLatin1Char('/')) ? normalized : QLatin1Char('/') + normalized);
    return url;
}
