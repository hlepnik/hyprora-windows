// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#pragma once

#include <QString>

namespace Hyprora::App {

// Named mutex Local\Hyprora.SingleInstance. The first instance owns the mutex
// for the lifetime of the object; later instances see alreadyRunning() == true.
class SingleInstance
{
public:
    explicit SingleInstance(const QString &mutexName = QStringLiteral("Local\\Hyprora.SingleInstance"));
    ~SingleInstance();

    SingleInstance(const SingleInstance &) = delete;
    SingleInstance &operator=(const SingleInstance &) = delete;

    bool isPrimary() const { return m_primary; }
    bool alreadyRunning() const { return m_alreadyRunning; }
    QString errorString() const { return m_error; }

private:
    void *m_mutex = nullptr;
    bool m_primary = true;
    bool m_alreadyRunning = false;
    QString m_error;
};

} // namespace Hyprora::App
