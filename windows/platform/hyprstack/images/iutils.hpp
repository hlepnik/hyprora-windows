// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors
//
// Ported from upstream hyprstack-shell shell/plugin/src/Hyprstack/Images/iutils.hpp

#pragma once

#include <QObject>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

class QQmlEngine;
class QJSEngine;

// Hyprstack.Images.IUtils
//
// Registers the original asynchronous image providers used by
// qs.components.images.CachingImage (ccache / fcache / scache) on the QML
// engine and builds the image:// URLs for a local wallpaper path.
class IUtils : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    static IUtils *create(QQmlEngine *engine, QJSEngine *jsEngine);

    Q_INVOKABLE static QUrl urlForPath(const QString &path, int fillMode);

private:
    explicit IUtils(QObject *parent = nullptr);
};
