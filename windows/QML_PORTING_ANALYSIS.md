# Анализ переноса QML и QML-модулей Hyprstack на Windows

**Дата:** 15.12.2026  
**Статус:** анализ исходников upstream; код не портировался, Qt-сборка не выполнялась.  
**База:** исходники upstream в корне репозитория (`shell/`, `native/`, `distribution/`), тег `v1.6.0`, коммит `260752a75b12922dd301b03804ac03502ccbdd3e`.  
**Обозначения:** Ф — факт (подтверждён чтением исходников/документации), П — предположение/оценка, Р — рекомендация.  
**Связанные документы:** `WINDOWS_ARCHITECTURE.md`, `DEVELOPMENT_ROADMAP.md`, `RISKS_AND_LIMITATIONS.md`, `WINDOWS_COMPATIBILITY.md`, `ANALYSIS_REPORT.md` — рабочие аналитические материалы, не входящие в репозиторий; ссылки на них носят справочный характер. Архитектура, границы и ограничения безопасности порта в репозитории зафиксированы в `windows/ARCHITECTURE.md` и `windows/README.md`.

---

## 1. Зачем этот документ и что из него следует для прототипа

Этот анализ отвечает на два вопроса:

1. **Можно ли взять QML-компоненты Hyprstack v1.6.0 и сразу использовать их в Windows-прототипе?** Нет. По исходникам v1.6.0 подавляющая часть QML завязана на Quickshell, Hyprland/Wayland, сервисы Linux и C++-модули, которые сами требуют несовместимых с Windows зависимостей.
2. **В каком порядке и с какой сложностью их переносить после прототипа?** Ниже — инвентаризация, классификация «переиспользовать / адаптировать / переписать», оценки сложности и рекомендуемая последовательность.

**Главный вывод для прототипа (Р):** минимальный прототип P0–P4 (см. `PROTOTYPE_PLAN.md`) **не импортирует и не копирует QML/C++-файлы upstream**. Он проверяет собственную компактную панель (`Hyprora.Prototype` + `Hyprora.Ui`), а перенос upstream-модулей начинается только после приёмки прототипа и шлюза безопасности P5. Это не отказ от переиспользования: модули ниже классифицированы, и значительная часть C++-логики и базовых QML-компонентов пригодна для адаптации.

### 1.1. Инвентарь upstream (Ф)

| Показатель | Значение |
|---|---|
| Всего `.qml` в `shell/` | 374 |
| `.qml` с `import Quickshell…` | 202 |
| Каталогов модулей в `shell/modules/` | 23 (`areapicker` … `windowinfo`) |
| QML-сервисов в `shell/services/` | 35 (в каталоге 41 файл, включая вспомогательные) |
| Каталог `shell/components/` | 75 файлов, ~6039 строк (включая вложенные каталоги) |
| Каталог `shell/utils/` | 18 файлов, ~6525 строк |
| Каталог `shell/modules/bar/` | 39 файлов, ~6102 строки |
| Каталог `shell/modules/bar/components/` | 20 файлов, ~2381 строка |
| Каталог `shell/modules/drawers/` | 7 файлов, ~1256 строк |
| C++ `Hyprstack/Settings` | 23 файла, ~2243 строки |
| C++ `Hyprstack/Config` | 39 файлов, ~3149 строк |
| C++ `Hyprstack/I18n` | 9 файлов, ~11751 строка (включая ресурсы/локализацию) |
| C++ `Hyprstack/Images` | 9 файлов, ~588 строк |
| C++ `Hyprstack/Models` | 5 файлов, ~1035 строк |
| C++ `Hyprstack/Components` | 19 файлов, ~3101 строка |
| C++ `Hyprstack/Blobs` | 20 файлов, ~2165 строк |

> Подсчёт строк — механический (включает пустые строки, заголовки и комментарии) и приведён как ориентир объёма, а не как точная метрика трудоёмкости.

### 1.2. Частота импортов (Ф)

Число `.qml`-файлов с соответствующим импортом (по данным поиска по `shell/`):

| Импорт | Файлов | Что означает |
|---|---|---|
| `Quickshell` | 179 | Базовые типы Quickshell: `Singleton`, `PanelWindow`, `ShellScreen`, `ShellRoot`, `PersistentProperties`, `Process`, `Quickshell.env/execDetached` и др. |
| `Quickshell.Io` | 48 | Процессы/потоки ввода-вывода (`Process`, `FileView`, `StdioCollector` и т. п.) |
| `Quickshell.Wayland` | 27 | `WlrLayershell`, `WlrLayer`, `WlrKeyboardFocus`, Wayland-окна/регионы |
| `Quickshell.Hyprland` | 20 | `HyprlandFocusGrab`, окна/воркспейсы Hyprland |
| `Quickshell.Widgets` | 19 | Готовые виджеты Quickshell |
| `Quickshell.Bluetooth`, `Quickshell.Services.UPower` | по 8 | Bluetooth и питание через сервисы Quickshell |
| `Quickshell.Services.Notifications`, `Pipewire`, `SystemTray`, `Mpris`, `Polkit`, `Pam` | 6, 4, 4, 3, 1, 1 | Системные сервисы Linux/Quickshell |
| `Hyprstack.Config` | 301 | Настройки и токены (`Config`, `Tokens`, `GlobalConfig` и attached-свойства) |
| `qs.services` | 268 | QML-сервисы оболочки |
| `qs.components` | 240 | Базовые QML-компоненты |
| `Hyprstack.I18n` | 162 | Локализация (`Tr`, `Units`) |

**Вывод (Ф/П):** даже «простые» часы (`Clock.qml`) находятся в центре плотной сети зависимостей. Изолированно перенести один QML-файл нельзя; нужен либо слой совместимости Quickshell (что противоречит выбранной стратегии замены на `Hyprora.*`), либо сначала портировать фундамент (`Settings` → `Config`/`Tokens` → `I18n` → базовые компоненты → окно/экран).

---

## 2. Критерии классификации

| Вердикт | Значение |
|---|---|
| **Переиспользовать (Reuse)** | Код можно взять почти без изменений (допустимы минимальные правки импортов/путей), зависимости доступны на Windows. |
| **Адаптировать (Adapt)** | Сохраняются структура, API и большая часть логики, но требуется заменить платформенные зависимости (блокировки, пути, `Quickshell.*`, `DBus`, `PkgConfig`, шрифты/ресурсы) и проверить поведение. |
| **Переписать (Rewrite)** | Платформенная или архитектурная основа непригодна (Wayland/Quickshell-окна, Hyprland-логика, Python-помощники, Linux-сервисы); переносится только идея/контракт, код пишется заново. |
| **Отложить (Defer)** | Не входит в ближайшие этапы; решение принимается после спайка (например, шейдеры Goop/Blob). |

**Оценки сложности (П):** Н — низкая (ориентир: один—несколько файлов, локальная адаптация); С — средняя (несколько связанных компонентов, замена подсистемы); В — высокая (крупный модуль или сквозная платформенная замена); ОВ — очень высокая (сотни/тысячи строк, несколько подсистем, высокая неопределённость). Оценки не являются обязательствами по срокам.

---

## 3. Сводная таблица по C++-модулям QML (`shell/plugin`)

| Модуль / URI | Путь в upstream | Объём (Ф) | Ключевые зависимости (Ф) | Вердикт | Сложность (П) | В прототипе |
|---|---|---|---|---|---|---|
| `Hyprstack.Settings` | `shell/plugin/src/Hyprstack/Settings/` | 23 файла, ~2243 строки | Qt Core (`QSaveFile`, `QFileSystemWatcher`, `QJson*`, `QStandardPaths`); `flock(2)` и `<sys/file.h>`; debounce/merge | **Адаптировать** | С | Нет (первый кандидат после прототипа) |
| `Hyprstack.Config` | `shell/plugin/src/Hyprstack/Config/` | 39 файлов, ~3149 строк | `Qt::Quick`, `Qt::QuickControls2`, `Qt::Gui`; `Hyprstack.Settings`, `hyprstack-core` (через `Toaster`), `hyprstack-util`; `QML_ELEMENT`/`QML_SINGLETON`/`QML_ATTACHED`; `shell.json`, `shell-tokens.json` | **Адаптировать** | В | Нет |
| `Hyprstack.I18n` | `shell/plugin/src/Hyprstack/I18n/` | 9 файлов, ~11751 строка | `translator.cpp`, `Tr.qml`, `Units.qml`, `.mo` в Qt resources; `hyprstack-util`, `hyprstack-config` (`Hyprstack.Config`); `MSGFMT_EXECUTABLE` (`msgfmt REQUIRED`), `scripts/trs.fish` (тесты, при `HYPRSTACK_TEST_TRS`) | **Адаптировать** | С | Нет |
| `Hyprstack.Images` | `shell/plugin/src/Hyprstack/Images/` | 9 файлов, ~588 строк | `QFutureWatcher`, `QImageReader`, `QtConcurrent`, `QQuickItemGrabResult`, `QQuickWindow`; `hyprstack-images` зависит от `Gui/Quick/Concurrent` | **Адаптировать / переиспользовать** | Н–С | Нет |
| `Hyprstack.Components` | `shell/plugin/src/Hyprstack/Components/` | 19 файлов, ~3101 строка | `Qt::Gui`, `Qt::Quick`, `hyprstack-core`, QML-модуль `Hyprstack`; опционально `LayerShellQt` 6.6 (при наличии цели `LayerShellQt::Interface`) | **Адаптировать** (исключить LayerShellQt) | С | Нет |
| `Hyprstack.Models` | `shell/plugin/src/Hyprstack/Models/` | 5 файлов, ~1035 строк | `QSqlDatabase`/`QSqlQuery` (SQLite), `QDirListing`, `QtConcurrent`, `.desktop`-записи приложений | **Адаптировать** | В | Нет |
| `Hyprstack.Blobs` | `shell/plugin/src/Hyprstack/Blobs/` | 20 файлов, ~2165 строк | `qt_add_shaders(... BATCHABLE OPTIMIZED NOHLSL NOMSL GLSL "300es,330")`, 7 шейдеров, `Qt6::Quick` | **Отложить / переписать под D3D11** | В–ОВ | Нет |
| `hyprstack-core`, `animationclock` | `shell/plugin/src/…` (в составе core) | — | `Qt6::QuickPrivate`, `PkgConfig::Qalculate`, `Qt::Concurrent` | **Переписать анимационные часы; Qalculate исключить** | С–В | Нет |

### 3.1. `Hyprstack.Settings` — адаптировать

**Факты:**

- `SettingsFile` использует `QSaveFile` для атомарной записи, debounce записи 500 мс, debounce чтения 50 мс с 3 повторами, слияние изменений и `QFileSystemWatcher` для перечитывания после замены файла.
- Блокировка реализована через `flock()` и `#include <sys/file.h>` — POSIX-зависимость, под MSVC отсутствует.
- Для Windows доступен `QLockFile` (Qt Core; подтверждено документацией `qlockfile.html`).

**Решение (Р):** сохранить логику слияния, debounce и `QSaveFile`; заменить `flock` на `QLockFile` (или Win32 `LockFileEx` при необходимости); проверить поведение `QFileSystemWatcher` при атомарной замене файла на Windows; путь и формат файла привести к Windows-профилю.

**Риск (П):** гонки при одновременном чтении/записи и поведение антивируса/синхронизации; закрывается unit-тестами и тестом с блокировкой файла.

### 3.2. `Hyprstack.Config` — адаптировать

**Факты:**

- URI `Hyprstack.Config`; зарегистрированы `QML_ELEMENT`, `QML_SINGLETON`, `QML_ATTACHED`; `ConfigRoot` содержит 18 субобъектов.
- `ConfigSingleton`/`TokensSingleton` читают `shell.json` и `shell-tokens.json` из `QStandardPaths::GenericConfigLocation + "/hyprstack"`.
- Есть зависимость от `Hyprstack.Settings` и от `hyprstack-core` (через `Toaster`).
- `userpaths.hpp` задаёт Linux-подобные значения по умолчанию (`Pictures/Wallpapers`, `Music/Lyrics`, ресурсы `root:/assets/...`).

**Решение (Р):** сохранить URI и структуру `Config`/`Tokens` как переносимый контракт; вынести платформенные пути в отдельный слой (`%APPDATA%\Hyprora`, `%LOCALAPPDATA%\Hyprora`); проверить, что именно даёт `GenericConfigLocation` на Windows, и не полагаться на неявное совпадение; убрать/локализовать зависимость от `Toaster`/`hyprstack-core`; отключить/игнорировать неприменимые Linux-ключи с предупреждением в лог, а не падать.

**Объём (П):** высокий: 39 файлов и 18 субобъектов, но большая часть — описания свойств и attached-обвязка, которые переносятся механически после решения по путям и зависимостям.

### 3.3. `Hyprstack.I18n` — адаптировать

**Факты:**

- `Tr.qml`, `Units.qml`, C++ `translator.cpp`, `.mo` в Qt resources.
- CMake требует `find_program(MSGFMT_EXECUTABLE NAMES msgfmt REQUIRED)`; `scripts/trs.fish` используется только для тестов.

**Решение (Р):** заменить `msgfmt` на `lrelease` (Qt LinguistTools) с конвертацией `.po` → `.ts`/`.qm` либо на предварительно собранные `.qm`, если не хочется менять формат; fish-скрипты не переносить; сохранить URI `Hyprstack.I18n` и контракт `Tr`/`Units`. Для локализации самого прототипа модуль не нужен.

### 3.4. `Hyprstack.Images` — адаптировать/переиспользовать

**Факты:** `ImageAnalyser` использует `QImageReader`, `QFutureWatcher<AnalyseResult>`, `QtConcurrent::run`, `QQuickItemGrabResult`/`QQuickWindow`; C++-код на Qt, без явных Linux API в прочитанной части.

**Решение (Р):** кандидат на раннее переиспользование после прототипа (анализ доминирующего цвета/яркости для обоев и схем). Проверить производительность на больших изображениях и корректность `QQuickItemGrabResult` на Windows/D3D11.

### 3.5. `Hyprstack.Models` — адаптировать

**Факты:** `AppDb` работает через `QSqlDatabase`/`QSqlQuery` и метаданные QML-объектов; `FileSystemModel` использует `QDirListing` и `QtConcurrent`. Логика приложений upstream опирается на `.desktop`-записи (Linux).

**Решение (Р):** SQLite-слой (`AppDb`) в основном переносим после подключения `Qt6::Sql` и драйвера QSQLITE; источник приложений нужно заменить на Windows-перечисление (Start Menu/App Paths/реестр/ярлыки) — это отдельная задача; `FileSystemModel` адаптировать для путей и производительности Windows.

### 3.6. `Hyprstack.Components` — адаптировать

**Факты:** C++-модуль QML-компонентов (`animatedrepeater`, `edgereservation`, `lazylistview`, `wavyline`, `buttonrow`, `circularindicatormanager`, `linearindicatormanager`, `sparklineitem`, `visualiserbars`); зависит от `Qt::Gui`, `Qt::Quick`, `hyprstack-core` и QML-модуля `Hyprstack`; опционально подключает `LayerShellQt` 6.6 (`find_package(... QUIET)`, при наличии цели `LayerShellQt::Interface`). На Windows `LayerShellQt` неприменим (Wayland layer-shell).

**Решение (Р):** исключить `LayerShellQt`; проверить каждый C++-компонент на скрытые Linux-зависимости и зависимость от `hyprstack-core`; URI `Hyprstack.Components` сохранить для переносимых типов.

### 3.7. `Hyprstack.Blobs` — отложить / переписать под D3D11

**Факты:** сборка вызывает `qt_add_shaders(... BATCHABLE OPTIMIZED NOHLSL NOMSL GLSL "300es,330" ...)` для 7 шейдеров. `NOHLSL`/`NOMSL` отключает генерацию HLSL/MSL-вариантов; на Windows Qt Quick/RHI по умолчанию использует D3D11, которому нужен подходящий вариант шейдера (П: точное поведение QSB/RHI для таких шейдеров требует проверки).

**Решение (Р):** не включать в прототип; отдельный спайк: собрать шейдеры с HLSL-профилем/без `NOHLSL`, проверить на D3D11 и в VM/RDP; при невозможности — упрощённые эффекты без шейдеров (тени/полупрозрачность). Не тратить время на это до прототипа и P5.

### 3.8. `hyprstack-core` и `animationclock` — переписать/исключить

**Факты:** `hyprstack-core` зависит от `Qt6::QuickPrivate` и `PkgConfig::Qalculate`; `animationclock.cpp` использует приватный API Qt Quick.

**Решение (Р):** заменить анимационные часы на публичные Qt-анимации/таймеры с привязкой к кадру (или на `QElapsedTimer`/`QTimer`); `libqalculate` в прототип и ближайшие этапы не включать; если калькулятор понадобится позже — собственный минимальный парсер или отдельная Windows-сборка с проверкой лицензии.

---

## 4. Сводная таблица по QML-компонентам и сервисам

### 4.1. Базовые компоненты (`shell/components/`)

| Компонент | Путь в upstream | Фактические зависимости (Ф) | Вердикт | Сложность (П) | Комментарий |
|---|---|---|---|---|---|
| `StyledRect` | `shell/components/StyledRect.qml` | `QtQuick`; `CAnim` | **Переиспользовать/адаптировать** | Н | `Rectangle` с `Behavior on color { CAnim {} }`; после появления `CAnim`/`Tokens` почти готов |
| `StyledText` | `shell/components/StyledText.qml` | `QtQuick`, `Hyprstack.Config`, `qs.services`; `Colours.palette.m3onSurface`, `Tokens.font.body.small`, `CAnim`, `Anim` | **Адаптировать** | Н–С | Зависит от `Colours`/`Tokens`; `renderType: Text.QtRendering`, `textFormat: PlainText`; сохранить визуальные свойства |
| `CAnim` | `shell/components/CAnim.qml` | `QtQuick`, `Hyprstack.Config`; `Tokens.anim.durations.expressiveSlowEffects`, `Tokens.anim.expressiveSlowEffects` | **Адаптировать** | Н | `ColorAnimation`; нужна только рабочая часть `Tokens.anim` |
| `Anim` | `shell/components/Anim.qml` | `QtQuick`, `Hyprstack.Config`; enum `Type`, `Tokens.anim.durations.*`, `bounded` | **Адаптировать** | Н | `NumberAnimation` с ролями таймингов; переносится после `Tokens` |
| `StyledAnim` | `shell/components/StyledAnim.qml` | `QtQuick`, `Hyprstack.Config`; `GlobalConfig.appearance.anim.shellPreset` (`goop`, `fluent`, `snappy`, `cinematic`, `reduced`), `Tokens` | **Адаптировать** | Н–С | Нужно решить, какие пресеты сохранять на Windows; `goop` зависит от Blobs |
| `MaterialIcon` | `shell/components/MaterialIcon.qml` | `QtQuick`, `Hyprstack.Config`, `qs.services`; `StyledText`, `Colours.light`, `Tokens.font.icon.*`, вариативные оси шрифта (`fill`, `grade`) | **Адаптировать** | С | Требует совместимого вариативного шрифта Material Symbols и проверки отрисовки `Text.NativeRendering` на Windows |
| `GroupBackground` | `shell/modules/bar/components/GroupBackground.qml` | `QtQuick`, `Hyprstack.Config`, `qs.components`, `qs.services`; `StyledRect`, `Hypr.stacking`, `Colours.tPalette`, `Tokens` | **Адаптировать** | Н–С | После появления `Hypr`-заглушки/сервиса и `Colours` |
| `PanelLoader` | `shell/components/PanelLoader.qml` | Только `QtQuick` (`Loader`, `Timer`); свойства `available`, `requested`, `retained`; удержание 15 с | **Переиспользовать/адаптировать** | Н | Почти чистый Qt Quick; комментарий указывает, что состоянием владеет обёртка/`ScreenState` |
| `ScreenState` | `shell/components/ScreenState.qml` | `Quickshell` (`PersistentProperties`, `ShellScreen`); флаги drawer/dashboard | **Переписать** | С | Заменить на собственный C++/QML-объект состояния на `QScreen`/`QObject` и персистентность через настройки; сохранить контракт свойств для будущих компонентов |
| `StyledWindow` | `shell/components/containers/StyledWindow.qml` | `Quickshell`, `Quickshell.Wayland`, `Hyprstack.Config`; `PanelWindow`, `WlrLayershell.namespace`, `contentItem.Config.screen`/`Tokens.screen` | **Переписать** | С–В | На Windows — `Hyprora.Ui.PanelWindow`/аналог на `QQuickWindow`; Wayland-атрибуты отсутствуют; нужно пробросить `QScreen` в контекст `Config`/`Tokens` |
| `GoopSurface` | `shell/components/GoopSurface.qml` | `QtQuick`, `QtQuick.Window`, `Quickshell`, `Hyprstack.Blobs`, `Hyprstack.Config`, `qs.services`, `goopui/core.js` | **Переписать / отложить** | ОВ | Зависит от Blobs/шейдеров и JS-библиотеки; вне прототипа и ближайших фаз |

### 4.2. Окна, бар и выдвижные панели (`modules/`)

| Компонент | Путь в upstream | Фактические зависимости (Ф) | Вердикт | Сложность (П) | Комментарий |
|---|---|---|---|---|---|
| `Bar.qml` | `shell/modules/bar/Bar.qml` | `QtQuick`, `QtQuick.Layouts`, `Quickshell`, `Quickshell.Services.SystemTray`, `Hyprstack.Config`, `qs.components`, `qs.services`; `ShellScreen`, `ScreenState`, `BarPopouts.Wrapper`, `fullscreen`, `Hypr`, `ScriptModel`, `DelegateChooser`, `Tray`, `Workspaces`, `ActiveWindow`, `Tasks`, `StatusIcons`, `Clock` | **Переписать / адаптировать по частям** | ОВ | Каталог `modules/bar` — 39 файлов, ~6102 строки; это не изолированный компонент, а композиция сервисов. Переносить только отдельные подкомпоненты (сначала `Clock`) после фундамента |
| `Clock.qml` | `shell/modules/bar/components/Clock.qml` | `QtQuick`, `QtQuick.Layouts`, `Quickshell`, `Hyprstack.Config`, `Hyprstack.I18n`, `qs.components`, `qs.components.misc`, `qs.services`; `StyledRect`, `StyledText`, `MaterialIcon`, `ScreenState`, `Colours`, `Tokens`, `Units`, `GroupBackground` | **Адаптировать после фундамента** | С | В прототипе используется собственный `Clock.qml` без upstream-зависимостей; upstream-версию портировать после `Config`/`Tokens`/`I18n`/`Styled*`/`ScreenState` |
| `ContentWindow.qml` | `shell/modules/drawers/ContentWindow.qml` | `QtQuick`, `QtQuick.Controls`, `Quickshell`, `Quickshell.Hyprland`, `Quickshell.Wayland`, `Hyprstack.Blobs`, `Hyprstack.Config`, `qs.components`, `qs.components.containers`, `qs.services`, `qs.modules.bar`; `WlrLayershell`, `HyprlandFocusGrab`, `Regions`, `Goop*`, `WlrLayer`, `WlrKeyboardFocus`, маска ввода | **Переписать** | В–ОВ | Wayland/Quickshell-контейнер ввода и окон; на Windows нужна собственная архитектура попапов/фокуса/регионов ввода; каталог `modules/drawers` — 7 файлов, ~1256 строк |
| `shell.qml` (корень) | `shell/shell.qml` | `ShellRoot` Quickshell, `ServiceLoader`, `Polkit`, `Askpass`, `Portals`, `Background`, `Drawers`, `Lock`, `OverviewWindows`, `WindowSwitcher`, `IdleMonitors`; прагмы `QS_*`, `IconTheme Adwaita` | **Переписать** | ОВ | Новая Windows-композиция: `QGuiApplication` + `PanelManager` + собственные сервисы; ни `ShellRoot`, ни Linux-сервисы не переносятся |

### 4.3. Сервисы и утилиты

| Компонент | Путь в upstream | Фактические зависимости/особенности (Ф) | Вердикт | Сложность (П) | Комментарий |
|---|---|---|---|---|---|
| `Time.qml` | `shell/services/Time.qml` | `Quickshell` (`Singleton`, `SystemClock` с `Seconds`/`Minutes`), `Hyprstack.I18n` (`Units`, `Tr.locale`); ~26 строк | **Переписать** | Н | Заменить на Qt `Timer` + `Date` + `toLocaleString`/`Qt.formatDateTime`; в прототипе — собственный `Clock.qml` |
| `Colours.qml` | `shell/services/Colours.qml` | `M3Palette`/`M3TPalette` (локальные компоненты), загрузка `scheme.json` через `FileView`, `Hyprstack.Images`, `Transparency`; одновременно `Hypr.extras`, layer rules, `Effects`, `Wallpapers`/`ImageAnalyser` | **Адаптировать (палитра) + переписать (платформа)** | В | Разделить на переносимый слой палитры/ролей и Windows-сервис темы; убрать вызовы Hyprland |
| `ThemeSchemes.qml` | `shell/services/ThemeSchemes.qml` | `Quickshell`, `Quickshell.Io` (`Process`), `Hyprstack.I18n`, `qs.services`, `qs.utils`; запускает Python `theme_manager.py`; `Paths.toLocalFile(...)` | **Переписать оркестрацию; логику палитр портировать** | С–В | Python в рантайме запрещён; `presets.json` (18 тем, dark/light) и функции `palette()`, `custom_theme()`, `catalogue()`, `import_theme()`, `atomic_json()` — источник спецификации для C++/Qt-порта |
| `ThemeSync.qml` | `shell/services/ThemeSync.qml` | `Quickshell`, `Quickshell.Io`, `Hyprstack`, `Hyprstack.Config`, `Hyprstack.I18n`, `qs.utils`; запускает `theme_sync.py`, `Quickshell.execDetached`; переменные `HYPRSTACK_DEFAULT_MALLOC_CONF`; опции gtk/qt/java/terminals | **Переписать** | С | Синхронизация тем с приложениями Windows (реестр `AppsUseLightTheme`, файлы конфигурации приложений) — отдельная задача; Linux-терминалы/GTK-переменные не переносить |
| `Wallpapers.qml` | `shell/services/Wallpapers.qml` | `Quickshell`, `Quickshell.Io`, `Hyprstack.Config`, `Hyprstack.Models`, `qs.services`, `qs.utils`; CLI `hyprstack wallpaper`, `FileSystemModel`, `Paths.state/wallpaper/path.txt` | **Переписать** | В | На Windows — `SystemParametersInfoW(SPI_SETDESKWALLPAPER)`/WinRT или отказ от обоев на ранних этапах; CLI и Wayland-пути не переносятся |
| `Animations.qml` | `shell/services/Animations.qml` | `Quickshell`, `Hyprstack.Config`; `GlobalConfig.appearance.anim.*`, `Hypr.extras`/`Hypr.usingLua`, `GameMode` | **Адаптировать/переписать** | Н–С | Оставить только пресеты длительностей/снижение анимаций; применение анимаций Hyprland через Lua исключить |
| `Effects.qml` | `shell/services/Effects.qml` | `Quickshell`, `qs.utils`; свойства blur/shadows/wobble/motionBlur, `GameMode.blurSuppressed`, `GameMode.decorationOverrides`, `set(...)` | **Переписать** | С | Блюр/ wobble/ motion blur — эффекты Hyprland/композитора; на Windows допустимы тени/полупрозрачность средствами Qt Quick или заглушка |
| `Paths.qml` | `shell/utils/Paths.qml` | `Quickshell.env("HOME")`, `XDG_*`, `HYPRSTACK_*`, `~/.local/{share,state,cache,config}`, `CUtils.userDirectory`, `/usr/lib/hyprstack` | **Переписать** | Н (код) / критично | Заменить на `%APPDATA%\Hyprora`, `%LOCALAPPDATA%\Hyprora`, известные папки Windows (`QStandardPaths`/`SHGetKnownFolderPath`); путь к ресурсам — `:/` |
| `settings_store.py` | `shell/assets/settings_store.py` | Python; миграция legacy-секций (`schemaVersion`), `fcntl.flock`, `os.fchmod`, `tempfile.NamedTemporaryFile`, `os.fsync`, `os.replace` | **Только как спецификация; переписать на C++** | С | В рантайме Python запрещён; логику миграции и атомарной записи перенести в `SettingsFile`/`PrototypeSettings`-подобный код |
| `theme_manager.py` | `shell/assets/theme_manager.py` | Python; 18 встроенных тем в `shell/assets/schemes/presets.json` (Catppuccin, Gruvbox, Kanagawa, Everforest, Rosé Pine, Tokyo Night, Dracula, Nord, Solarized, One, GitHub, Ayu, Nightfox, Monokai, Horizon, Oxocarbon, PaperColor, Vesper), у всех dark/light; `palette()`, `custom_theme()`, `catalogue()`, `import_theme()`, `atomic_json()` | **Портировать логику позже** | С–В | Не запускать Python; на первом этапе темы прототипа — собственные три палитры; полноценный движок тем — после прототипа |
| `userpaths.hpp` | `shell/plugin/src/Hyprstack/Config/userpaths.hpp` | Linux-подобные значения по умолчанию (`Pictures/Wallpapers`, `Music/Lyrics`, `root:/assets/...`) | **Адаптировать** | Н–С | Заменить на Windows-папки и ресурсы `:/`; проверить все места использования |

> **Примечание о `paths`/`CUtils`:** в `Paths.qml` используется C++-утилита `CUtils.userDirectory(...)`; её реализация отдельно не проверялась (П: вероятно, опирается на XDG/`QStandardPaths`). При порте проверить, что она возвращает корректные пути Windows, или заменить на `QStandardPaths::writableLocation(...)`.

---

## 5. Минимальный набор для прототипа и его отличия от upstream

Для прототипа P0–P4 **не требуется ни один из компонентов upstream** (Р). Соответствие требований и собственных компонентов:

| Требование прототипа | Компонент прототипа | Где | Что из upstream не используется и почему |
|---|---|---|---|
| Панель на мониторах | `Hyprora.Ui.PanelWindow`, `PanelManager` | `windows/platform/windows/qml/PanelWindow.h/.cpp`, `windows/app/PanelManager.h/.cpp` | `StyledWindow`/`PanelWindow`/`ShellScreen`/`WlrLayershell` — Wayland/Quickshell-зависимости |
| Часы и дата | `windows/qml/Hyprora/Prototype/Clock.qml` | `windows/qml/Hyprora/Prototype/` | `Time.qml` (`SystemClock`), `Clock.qml` (тянет `Hyprstack.Config`, `I18n`, `Colours`, `ScreenState`, `MaterialIcon`) |
| Тестовая система тем | `Theme.qml` (3 палитры, семантические роли) | `windows/qml/Hyprora/Prototype/Theme.qml` | `Colours.qml` (Hyprland-логика, `FileView`, `scheme.json`), `ThemeSchemes.qml` (Python) |
| Простые настройки | `PrototypeSettings` (C++) | `windows/core/PrototypeSettings.h/.cpp` | `Hyprstack.Settings` (`flock`), `Hyprstack.Config` (схема v1.6.0 и Linux-пути) |
| Запуск тестовых приложений | `AppLaunchBridge` + `ShellLauncher` (`ShellExecuteExW`) | `windows/app/AppLaunchBridge.h/.cpp`, `windows/platform/windows/ShellLauncher.h/.cpp` | `Hyprstack.Models`/`.desktop`-записи, `Quickshell.Io` |
| Кнопки/текст | `PanelButton.qml`, `Text`/`Rectangle` | `windows/qml/Hyprora/Prototype/PanelButton.qml` | `StyledRect`/`StyledText`/`CAnim`/`Anim` — завязаны на `Tokens`/`Colours`/`Config` |

**Почему не сделать «тонкий адаптер» и не импортировать upstream уже в прототипе (Р):** это потребовало бы одновременно заменить `Quickshell.*`, `Hyprstack.Settings` (`flock`), `Config` (пути/зависимости), `I18n` (`msgfmt`), `Colours` (Hyprland), `ScreenState`/`StyledWindow` и создать `Tokens`/`Config`-слой. Такой объём превышает минимальный прототип в несколько раз и смешивает проверку платформы с крупным портом. Прототип должен сначала доказать жизнеспособность собственного окна/DPI/настроек/запуска приложений; перенос upstream — следующий, отдельно управляемый этап.

**Что из upstream всё же переиспользуется концептуально (Ф/Р):**

- идея семантических ролей палитры (`m3*`-роли) и формат `presets.json` — как ориентир для будущего `ThemeService`, но не как код прототипа;
- структура `ConfigRoot` (18 субобъектов) и разделение `Config`/`Tokens`/`Settings` — как контракт будущих модулей;
- `PanelLoader` (чистый `Loader` + `Timer`) — кандидат на прямое переиспользование после прототипа;
- `ImageAnalyser` — кандидат на переиспользование после прототипа.

---

## 6. Рекомендуемая последовательность порта после прототипа

Последовательность согласована с `PROTOTYPE_PLAN.md` (раздел 8) и детализирует часть фаз 0–2 `DEVELOPMENT_ROADMAP.md`. Каждый шаг заканчивается проверяемым результатом; переходить к следующему, не закрыв предыдущий, не рекомендуется (Р).

| Шаг | Что портируется | Предварительные условия | Критерий выхода | Сложность (П) |
|---|---|---|---|---|
| **S0. `Hyprstack.Settings`** | `Settings/` (23 файла): замена `flock` на `QLockFile`/Win32-блокировку, Windows-пути, тесты debounce/merge/аварийной записи | Базовая сборка Qt-проекта (P0) | Unit-тесты чтения/записи/блокировки/повреждённого файла проходят под MSVC; сборка без POSIX-заголовков | С |
| **S1. `Hyprstack.Config` + `Tokens` (минимум)** | `Config/` (39 файлов): пути `%APPDATA%\Hyprora`, Windows-профиль `shell.json`, отключение/замена `Toaster`/`hyprstack-core`, `userpaths.hpp` | S0; `Qt6::QuickControls2` (нужен `hyprstack-config`; см. `QT_DEPENDENCIES.md`) | `Hyprstack.Config` импортируется в QML; читает/сохраняет профиль; неприменимые ключи не роняют приложение; `Tokens` доступны компонентам | В |
| **S2. Базовые компоненты и I18n** | `StyledRect`, `StyledText`, `CAnim`, `Anim`, `StyledAnim`, `PanelLoader`, `GroupBackground`; `Hyprstack.I18n` с `lrelease`/`.qm` | S1 | Компоненты собираются и отрисовываются в тестовом окне; строки локализации переключаются | С |
| **S3. Экран/окно и минимальный фрагмент бара** | `ScreenState` → собственный C++/QML-объект; `StyledWindow` → `Hyprora.Ui.PanelWindow`; `Clock.qml`, `GroupBackground`, затем по одному `StatusIcons`/`Workspaces`-подобные элементы | S2 + P5 (если включается резервирование края) | Панель с upstream-`Clock` на каждом мониторе; часы/дата работают; нет Quickshell-импортов в цепочке | В |
| **S4. Темы и `Colours`** | Палитровая часть `Colours.qml`; логика `theme_manager.py`/`presets.json` → C++/Qt-сервис; `ThemeSchemes`-оркестрация без Python; `ThemeSync` — по необходимости для Windows-приложений | S1–S3 | 18 тем (или согласованное подмножество) читаются из `presets.json`; смена темы применяется без Python; `Colours` не вызывает Hyprland | В |
| **S5. `Bar` целиком и остальные модули** | `Bar.qml` и подкомпоненты по мере готовности сервисов (трей, активное окно, задачи, воркспейсы); `ContentWindow`/попапы — по собственной Windows-архитектуре | S3–S4 + Windows-сервисы (фазы 4+) | Бар собирается из перенесённых компонентов; попапы не используют Wayland/Quickshell | ОВ |
| **S6. Шейдеры/Blobs, обои, модели** | Спайк `Hyprstack.Blobs`/`GoopSurface`; `Hyprstack.Images`; `Models/AppDb` + Windows-перечисление приложений; обои через Win32 | S1, S5; отдельные спайки | Решение по шейдерам зафиксировано в ADR; модели работают с Windows-источниками; отказ от непреодолимых частей оформлен явно | В–ОВ |

**Правила порта (Р):**

1. Сохранять URI `Hyprstack.Config`, `Hyprstack.I18n` и других переносимых C++-модулей; `Quickshell.*` заменять собственными `Hyprora.*`-типами и адаптерным слоем, а не эмулировать Quickshell.
2. Каждый перенесённый файл upstream фиксировать в `windows/docs/upstream-map.md` (источник, коммит `260752a…`, лицензия GPL-3.0, что изменено) и в `THIRD_PARTY.md`; добавлять отметку об изменении (GPLv3 §5a).
3. Не тащить в Windows-рантайм Python, Lua, `systemd`, `Quickshell`, `Hyprland`, `DBus`, PipeWire, `PkgConfig`; всё это заменяется C++/Qt/Win32/WinRT.
4. Не смешивать порт upstream с прототипом: `Hyprora.Prototype` — временный модуль, который после появления `Settings`/`Config`/`ThemeService` удаляется или остаётся только в тестах.
5. `AppBar`/резервирование края, автоскрытие taskbar, watchdog и журнал восстановления — **только после P5** (`PROTOTYPE_PLAN.md`, раздел 4.6); перенос `StyledWindow`/`Bar` сам по себе не даёт права менять рабочую область.

---

## 7. Риски переноса QML

| ID | Риск | В | И | Меры (Р) |
|---|---|---|---|---|
| **QP-1** | Попытка импортировать upstream-QML целиком до готовности фундамента | В | В | Жёсткое правило: в P0–P4 upstream не импортируется; порт — по шагам S0–S6 |
| **QP-2** | `Hyprstack.Settings`/`Config` не собираются под MSVC из-за POSIX-заголовков и скрытых зависимостей | С | В | Начать с S0; компилировать под MSVC пофайлово; `flock` → `QLockFile`; `PkgConfig`/`Qalculate` не подключать |
| **QP-3** | `Colours`/темы требуют Python и Hyprland; перенос затягивается | С | С | Разделить палитру и платформу; темы прототипа — собственные; Python-логика — только спецификация; `ThemeSync` для Windows — отдельная задача |
| **QP-4** | Шейдеры `NOHLSL NOMSL` не работают на D3D11 | С | С | Спайк S6; запасной вариант — без Blobs/Goop; не блокировать прототип и базовый бар |
| **QP-5** | Скрытые зависимости `Clock`/`Bar` (MaterialIcon, шрифты, `ScreenState`, `GroupBackground`) | С | С | Переносить `Clock` последним в S3 после базовых компонентов; проверять импорты по одному; шрифты — с проверкой лицензии |
| **QP-6** | `QuickPrivate`/приватные API ломаются при обновлении Qt | С | С | Заменить `animationclock` на публичные API; зафиксировать версию Qt |
| **QP-7** | Неполная лицензионная трассировка при копировании upstream-файлов | С | В | `upstream-map.md` + отметки изменений + `THIRD_PARTY.md`/`LICENSES/` для каждого файла; проверка перед распространением |
| **QP-8** | Оценки сложности занижены (нет компиляции upstream под MSVC) | С | С | Считать оценки П; уточнять после S0/S1; закладывать буфер |
| **QP-9** | Смешение логических координат Qt и Win32 при переносе `StyledWindow` | С | В | Использовать `QScreen`/DIP; Wayland-специфичные размеры/регионы не копировать; проверять на multi-DPI |

---

## 8. Что не проверено

- Компиляция и запуск upstream-QML/C++ под Windows/Qt 6.9+/MSVC **не выполнялись**; все вердикты и оценки основаны на чтении исходников v1.6.0 и документации Qt (Ф — по исходникам, П — по переносимости и трудоёмкости).
- Не проверялись построчно все 374 QML-файла и все C++-файлы `shell/plugin`; подробно изучены перечисленные в таблицах ключевые файлы, `CMakeLists.txt`, импорты и структура модулей.
- Не проверялись: работа `QFileSystemWatcher` при атомарной замене на Windows, поведение `QSqlDatabase`/QSQLITE в составе Qt kit, совместимость шрифта Material Symbols с `Text.NativeRendering`, точные требования `qsb` для D3D11, наличие всех WinRT-заголовков.
- Не выполнялась юридическая экспертиза лицензий; см. `RISKS_AND_LIMITATIONS.md`.

---

## 9. Связь с документами

- `PROTOTYPE_PLAN.md` — состав P0–P4, запрет импорта upstream в прототип, шлюз P5.
- `PROJECT_STRUCTURE.md` — куда помещаются `Hyprora.Prototype`, `Hyprora.Ui` и будущие `Hyprstack.*`.
- `QT_DEPENDENCIES.md` — Qt-компоненты, исключённые зависимости upstream (`DBus`, `PkgConfig`, `QuickPrivate`, `libqalculate`, `LayerShellQt`, шейдеры), лицензии.
- `WINDOWS_ARCHITECTURE.md` — архитектура варианта B, подсистемы, безопасность, структура.
- `DEVELOPMENT_ROADMAP.md` — фазы 0–7 и ворота G0–G7; S0–S6 детализируют часть фаз 0–2.
- `ACCEPTANCE_CRITERIA.md` — проверяемые критерии прототипа.
- `RISKS_AND_LIMITATIONS.md` — общий реестр рисков и лицензионные оговорки.
