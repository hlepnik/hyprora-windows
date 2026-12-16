// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors
//
// Ported from upstream hyprstack-shell shell/plugin/src/Hyprstack/Images/imagecacher.cpp
// Only the cache directory differs: on Windows the original XDG cache location
// maps to %LOCALAPPDATA%\Hyprora\cache\imagecache (see qs.utils.Paths).

#include "imagecacher.hpp"

#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QImageReader>
#include <QLoggingCategory>
#include <QPainter>
#include <QSaveFile>

#include <utility>

namespace {

Q_LOGGING_CATEGORY(lcCacher, "hyprstack.images.cacher", QtInfoMsg)

QString sha256sum(const QString &path)
{
    const QFileInfo info(path);
    if (!info.isFile())
        return {};

    // Hash file identity and metadata instead of rereading the entire wallpaper
    // every time a thumbnail is requested or its dimensions change.
    const auto identity = info.canonicalFilePath().toUtf8() + '\0' + QByteArray::number(info.size()) + '\0'
        + QByteArray::number(info.lastModified().toMSecsSinceEpoch());
    return QString::fromLatin1(QCryptographicHash::hash(identity, QCryptographicHash::Sha256).toHex());
}

QString fillSuffix(ImageCacher::FillMode fillMode)
{
    switch (fillMode) {
    case ImageCacher::FillMode::Crop:
        return QStringLiteral("crop");
    case ImageCacher::FillMode::Fit:
        return QStringLiteral("fit");
    default:
        return QStringLiteral("stretch");
    }
}

} // namespace

const QString &ImageCacher::cacheDir()
{
    static const QString kDir = [] {
        QString cache = qEnvironmentVariable("LOCALAPPDATA");
        if (cache.isEmpty())
            cache = QDir::homePath() + QStringLiteral("/AppData/Local");
        cache.replace(QLatin1Char('\\'), QLatin1Char('/'));
        return cache + QStringLiteral("/Hyprora/cache/imagecache");
    }();
    return kDir;
}

QString ImageCacher::cachePathFor(const QString &sourcePath, const QSize &size, FillMode fillMode)
{
    const QString sha = sha256sum(sourcePath);
    if (sha.isEmpty())
        return {};

    const QString filename = QStringLiteral("%1@%2x%3-%4.png")
                                 .arg(sha,
                                      QString::number(size.width()),
                                      QString::number(size.height()),
                                      fillSuffix(fillMode));

    return cacheDir() + QLatin1Char('/') + filename;
}

QImage ImageCacher::load(const QString &sourcePath, const QSize &size, FillMode fillMode)
{
    if (!size.isValid() || size.isEmpty() || size.width() > 16384 || size.height() > 16384
        || static_cast<qint64>(size.width()) * size.height() > 64 * 1024 * 1024)
        return {};
    const auto cachePath = cachePathFor(sourcePath, size, fillMode);
    if (QFile::exists(cachePath)) {
        QImageReader cached(cachePath);
        auto image = cached.read();
        if (!image.isNull() && image.size() == size)
            return image;
    }
    Qt::AspectRatioMode scaleMode = Qt::IgnoreAspectRatio;
    switch (fillMode) {
    case FillMode::Crop:
        scaleMode = Qt::KeepAspectRatioByExpanding;
        break;
    case FillMode::Fit:
        scaleMode = Qt::KeepAspectRatio;
        break;
    case FillMode::Stretch:
        scaleMode = Qt::IgnoreAspectRatio;
        break;
    }

    QImageReader reader(sourcePath);
    reader.setAutoTransform(true);
    const auto sourceSize = reader.size();
    if (sourceSize.isValid()) {
        // QImageReader scales in file coordinates before applying EXIF orientation.
        const auto target = reader.transformation().testFlag(QImageIOHandler::TransformationRotate90)
            ? size.transposed()
            : size;
        auto decodedSize = sourceSize.scaled(target, scaleMode);
        if (decodedSize.width() > 16384 || decodedSize.height() > 16384
            || static_cast<qint64>(decodedSize.width()) * decodedSize.height() > 64 * 1024 * 1024)
            decodedSize = sourceSize.scaled(target, Qt::KeepAspectRatio);
        reader.setScaledSize(decodedSize.expandedTo(QSize(1, 1)));
    }
    QImage image = reader.read();

    if (image.isNull()) {
        qCWarning(lcCacher).noquote() << "Failed to scale" << sourcePath;
        return {};
    }

    // JPEG and other scaled decoders can already return exactly the requested
    // bitmap. Only allocate a second frame for cropping or padding.
    if (image.size() != size) {
        QImage canvas(size, QImage::Format_ARGB32);
        if (canvas.isNull())
            return {};
        canvas.fill(Qt::transparent);
        QPainter painter(&canvas);
        painter.setRenderHint(QPainter::SmoothPixmapTransform);
        if (fillMode == FillMode::Crop) {
            const auto factor = std::min(static_cast<qreal>(image.width()) / size.width(),
                                         static_cast<qreal>(image.height()) / size.height());
            const auto width = size.width() * factor;
            const auto height = size.height() * factor;
            painter.drawImage(QRectF(QPointF(0, 0), QSizeF(size)),
                              image,
                              QRectF((image.width() - width) / 2,
                                     (image.height() - height) / 2,
                                     width,
                                     height));
        } else {
            const auto dimensions = image.size().scaled(size, scaleMode);
            painter.drawImage(QRect(QPoint((size.width() - dimensions.width()) / 2,
                                           (size.height() - dimensions.height()) / 2),
                                    dimensions),
                              image);
        }
        painter.end();
        image = std::move(canvas);
    }

    if (cachePath.isEmpty())
        return image;

    const QString parent = QFileInfo(cachePath).absolutePath();
    if (!QDir().mkpath(parent)) {
        qCWarning(lcCacher).noquote() << "Failed to create cache dir" << parent;
        return image;
    }

    QSaveFile saveFile(cachePath);
    if (!saveFile.open(QIODevice::WriteOnly) || !image.save(&saveFile, "PNG") || !saveFile.commit()) {
        qCWarning(lcCacher).noquote() << "Failed to save to" << cachePath << saveFile.errorString();
        return image;
    }

    qCDebug(lcCacher).noquote() << "Saved to" << cachePath;
    return image;
}
