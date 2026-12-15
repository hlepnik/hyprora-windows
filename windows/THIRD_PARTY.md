# Сторонние компоненты и лицензии Windows-порта

**Дата:** 15.12.2026  
**Область:** `windows/` (изолированная сборка Windows-порта Hyprora, прототип P0–P1).

Собственный код порта распространяется под GPL-3.0-or-later; полный текст
GPL-3.0 находится в корневом файле [`../LICENSE`](../LICENSE) репозитория и не
дублируется в `windows/`. Новые файлы порта содержат SPDX-идентификатор
`GPL-3.0-or-later` и строку авторских прав.

## Qt 6.12.1

| Параметр | Значение |
| --- | --- |
| Компонент | Qt 6.12.1, kit `msvc2022_64` (Qt for Windows, open-source сборка) |
| Используемые модули | Qt Core, Qt Gui, Qt Qml, Qt Quick; QML-модули QtQuick.Shapes и QtQuick.Effects; Qt Test (только unit-тест `test_panelwindow`) |
| Источник | <https://www.qt.io/> / <https://code.qt.io/cgit/qt/> |
| Лицензия | GNU Lesser General Public License v3.0 (LGPL-3.0) |
| Полный текст лицензии | [`LICENSES/LGPL-3.0.txt`](LICENSES/LGPL-3.0.txt) — официальный текст с <https://www.gnu.org/licenses/lgpl-3.0.txt> |
| Способ связывания | Динамическая линковка с DLL Qt (`Qt6Core.dll`, `Qt6Gui.dll`, `Qt6Qml.dll`, `Qt6Quick.dll`, `Qt6QuickShapes.dll`, `Qt6QuickEffects.dll`, `Qt6Test.dll`); статическая линковка Qt не используется |
| Изменения Qt | Не вносились |
| Исходники Qt | Доступны от проекта Qt; при распространении сборки необходимо accompanying предложение исходников и возможность замены DLL (перелинковка) в соответствии с LGPL-3.0 |

DLL Qt не входят в репозиторий и не копируются в `windows/`: при локальном
запуске они берутся из установленного kit `C:\Qt\6.12.1\msvc2022_64\bin`.
Упаковка/распространение прототипа (включая выполнение требований LGPL-3.0 для
бинарной поставки) в P1 не выполнялась и относится к последующим этапам.

## Компилятор и системные библиотеки

| Компонент | Назначение | Примечание |
| --- | --- | --- |
| MSVC 2022 Build Tools (`cl`, `link`, `rc`), Windows SDK 10.0.26100.0 | Компиляция и линковка | Инструменты разработки; в состав исходников не входят |
| `user32`, `shell32`, `ole32`, `kernel32` | Системные Win32-библиотеки Windows | Импортируются ОС; поставляются вместе с Windows |
| MSVC C++ Runtime (`MSVCP140.dll`, `VCRUNTIME140*.dll`, UCRT) | Runtime-зависимость сборки MSVC | Поставляется с системой/Visual C++ Redistributable |

## Upstream-ресурсы, используемые Windows-портом

Начиная с визуального редизайна P1 (15.12.2026) `windows/` использует три
небольших upstream-ресурса Hyprstack. Linux-исходники не собираются и не
изменяются: `windows/CMakeLists.txt` читает только перечисленные ниже файлы из
`../shell/assets/` и `../shell/components/` (только для чтения) и встраивает
шрифты в ресурсы `Hyprora.exe`.

| Ресурс | Путь в репозитории | Лицензия | Использование в Windows-порте |
| --- | --- | --- | --- |
| Google Sans Flex (вариативный TTF) | `shell/assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf` | SIL Open Font License 1.1 — [`LICENSE`](../shell/assets/google-sans-flex/LICENSE) | Весь текст панели (`qml/components/HyprText.qml`); ресурс `:/fonts/GoogleSansFlex.ttf` |
| Material Symbols Rounded (TTF) | `shell/assets/material-symbols/MaterialSymbolsRounded.ttf` | Apache License 2.0 — [`LICENSE`](../shell/assets/material-symbols/LICENSE) | Иконки панели (`qml/components/HyprIcon.qml`); ресурс `:/fonts/MaterialSymbolsRounded.ttf` |
| Форма знака Hyprstack | `shell/components/Logo.qml` | GPL-3.0-or-later (тот же проект и та же лицензия, что у порта) | Векторные path data портированы в `qml/components/HyprLogo.qml`; upstream-файл не изменялся |

Шрифты не модифицировались, их имена файлов сохранены. При распространении
бинарной сборки необходимо приложить тексты OFL-1.1 и Apache-2.0 (файлы
`LICENSE` рядом со шрифтами) и уведомление об использовании GPL-3.0
path data знака. Остальные upstream-исходники, QML-модули, изображения и темы
по-прежнему не входят в сборку `windows/`; `native/`, `third_party/` и
`distribution/` не читаются. При переносе любого нового upstream-компонента он
должен быть добавлен в эту таблицу и в `docs/upstream-map.md`.
