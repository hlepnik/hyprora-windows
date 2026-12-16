// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors
//
// Ported from upstream hyprstack-shell shell/plugin/src/Hyprstack/Images/imagecacher.hpp

#pragma once

#include <QImage>
#include <QSize>
#include <QString>

class ImageCacher
{
public:
    enum class FillMode : quint8 {
        Crop,
        Fit,
        Stretch,
    };

    static QImage load(const QString &sourcePath, const QSize &size, FillMode fillMode);

private:
    static const QString &cacheDir();
    static QString cachePathFor(const QString &sourcePath, const QSize &size, FillMode fillMode);
};
