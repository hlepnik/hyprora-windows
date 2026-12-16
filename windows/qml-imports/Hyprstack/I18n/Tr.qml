// Windows adapter for Hyprstack.I18n.Tr.  The upstream shell compiles the
// ru_RU.po catalogue into a Qt translator; the Windows port carries the
// strings used by the ported bar in a small lookup table with the same
// tr()/trCtx()/trN() API.
pragma Singleton

import QtQuick
import Quickshell
import Hyprstack.Config

Singleton {
    id: root

    readonly property var locale: Qt.locale(GlobalConfig.general.language || "ru_RU")

    readonly property var _ru: ({
        "Desktop": "Рабочий стол",
        "Notification center": "Центр уведомлений",
        "Unread notifications: %1": "Непрочитанных уведомлений: %1",
        "%1%": "%1%",
        "Unknown": "Неизвестно",
        "Unknown application": "Неизвестное приложение",
        "Unknown device": "Неизвестное устройство",
        "Clear all notifications": "Очистить все уведомления",
        "Audio output changed": "Выход аудио изменён",
        "Audio input changed": "Вход аудио изменён",
        "Now using: %1": "Теперь используется: %1",
        "Do not disturb enabled": "Режим «Не беспокоить» включён",
        "Do not disturb disabled": "Режим «Не беспокоить» выключен",
        "Popup notifications are now disabled": "Всплывающие уведомления отключены",
        "Popup notifications are now enabled": "Всплывающие уведомления включены"
    })

    function _lookup(text: string): string {
        return _ru[text] ?? text;
    }

    function tr(text: string): string {
        return _lookup(text);
    }

    function trCtx(text: string, context: string): string {
        return _lookup(text);
    }

    function trN(text: string, plural: string, n: int): string {
        return _lookup(text);
    }

    function trCtxN(text: string, plural: string, n: int, context: string): string {
        return _lookup(text);
    }

    function trMarked(text: string): string {
        return _lookup(text);
    }
}
