// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors
//
// Ported from upstream hyprstack-shell shell/plugin/src/Hyprstack/Images/cachingimageprovider.hpp

#pragma once

#include <QQuickImageProvider>

#include "imagecacher.hpp"

class CachingImageProvider : public QQuickAsyncImageProvider
{
public:
    using FillMode = ImageCacher::FillMode;

    explicit CachingImageProvider(FillMode fillMode);

    QQuickImageResponse *requestImageResponse(const QString &id, const QSize &requestedSize) override;

private:
    FillMode m_fillMode;
};
