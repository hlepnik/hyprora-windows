# Hyprora Windows — P1: панель, DPI и мониторы

> **Актуальный статус полосы бара:** [`P1_BAR_PORT_REPORT.md`](P1_BAR_PORT_REPORT.md).
> Здесь описаны геометрия окна, DPI и мониторы; визуальный слой панели с тех
> пор заменён оригинальным QML Hyprstack.

**Дата:** 15.12.2026  
**Ветка:** `windows-port`  
**Статус:** P1 реализован и проверен на одном дисплее 1920×1080 при 100 % (см. [`P1_TEST_REPORT.md`](P1_TEST_REPORT.md)). Проверки 150 % и второго монитора — **BLOCKED** (стенд с одним дисплеем). P2/P3 не реализовывались.

---

## 1. Что реализовано

Так как в репозитории на момент начала P1 существовали только документы `windows/`, в рамках P0/P1 создан минимальный каркас приложения и собственно P1-панель:

- приложение `Hyprora.exe` (Qt 6.12.1 MSVC 2022 x64, C++20, CMake + Ninja);
- QML-модуль `Hyprora.Ui` со встроенным в ресурсы `PanelSurface.qml` и зарегистрированным C++-типом `PanelWindow`;
- менеджер панелей `Hyprora::App::PanelManager` (по одному окну на выбранный `QScreen`, режимы `all`/`primary`);
- Win32-граница `Hyprora::Platform::Windows` (стили только собственного HWND, запросы состояния, пути пользователя, single-instance);
- лог в `%LOCALAPPDATA%\Hyprora\logs\prototype.log` (и в stderr);
- манифест `asInvoker` + `PerMonitorV2` + `longPathAware`;
- unit-тест `test_panelwindow` (Qt Test);
- визуальный слой панели в стиле Hyprstack: прозрачное окно 40 DIP, внутри которого плавает скруглённая капсула с мягкой тенью, палитрой Kanagawa Wave, знаком Hyprstack, Google Sans Flex, Material Symbols Rounded и пилюлями групп; интерактивна только кнопка выхода (остальные подписи честно неинтерактивны);
- переиспользуемые QML-компоненты `HyprSurface`, `HyprText`, `HyprIcon`, `HyprLogo`, `HyprStateLayer`, `HyprIconButton`, `HyprChip` и синглтон `Theme`;
- встроенные в `Hyprora.exe` шрифты Google Sans Flex (OFL-1.1) и Material Symbols Rounded (Apache-2.0) из upstream-ассетов Hyprstack (только чтение, см. [`THIRD_PARTY.md`](../THIRD_PARTY.md)).

Визуальный аудит и обоснование решений — [`P1_VISUAL_AUDIT.md`](P1_VISUAL_AUDIT.md); результат, скриншоты «до/после» и повторные проверки — [`P1_VISUAL_REDESIGN.md`](P1_VISUAL_REDESIGN.md).

Намеренно **не** реализовано в P1: часы/дата, темы, настройки, `prototype.json`, лаунчер, Wi-Fi, тестовые приложения A/B/C, AppBar, watchdog, трей, автозапуск, отслеживание активного окна, рабочие столы, системные индикаторы и уведомления.

## 2. Структура файлов

```text
windows/
├── CMakeLists.txt                  # цели Hyprora и test_panelwindow
├── CMakePresets.json               # windows-x64-release / windows-x64-debug
├── THIRD_PARTY.md                  # уведомления (Qt LGPL-3.0 и др.)
├── LICENSES/LGPL-3.0.txt           # официальный текст LGPL-3.0
├── app/
│   ├── main.cpp                    # QGuiApplication, лог, single-instance, жизненный цикл
│   ├── Application.h/.cpp          # QQmlEngine, PanelManager, aboutToQuit, обработка quit
│   ├── PanelManager.h/.cpp         # владение панелями, синхронизация с QScreen
│   └── SingleInstance.h/.cpp       # именованный мьютекс Local\Hyprora.SingleInstance
├── core/
│   └── Logging.h/.cpp              # qt-обработчик сообщений → файл + stderr
├── platform/windows/
│   ├── UserPaths.h/.cpp            # %LOCALAPPDATA%\Hyprora\logs\prototype.log
│   ├── WindowStyle.h/.cpp          # применение/запрос Win32-стилей собственного HWND
│   └── qml/
│       ├── PanelWindow.h/.cpp      # Hyprora.Ui.PanelWindow (QQuickWindow)
├── qml/
│   ├── theme/Theme.qml             # синглтон: палитра, радиусы, отступы, motion-токены
│   ├── components/                 # HyprSurface/Text/Icon/Logo/StateLayer/IconButton/Chip
│   └── panels/PanelSurface.qml     # композиция панели: капсула, тень, группы, выход
├── resources/windows/
│   ├── app.manifest                # asInvoker, PerMonitorV2, Win10/11, longPathAware
│   └── app.rc                      # версия файла
├── tests/
│   ├── unit/test_panelwindow.cpp   # Qt Test: 6 тестовых методов
│   └── manual/                     # PowerShell-стенд P1 (p1_acceptance.ps1, fg_window.ps1)
└── docs/
    ├── P1_PANEL.md                 # этот документ
    ├── P1_TEST_REPORT.md           # отчёт о фактических проверках (до редизайна)
    ├── P1_VISUAL_AUDIT.md          # аудит и план визуального редизайна
    ├── P1_VISUAL_REDESIGN.md       # реализованный редизайн, «до/после», повторные проверки
    ├── evidence/p1/                # исходные логи, скриншоты, manifest, dumpbin, вывод тестов
    └── evidence/p1-redesign/       # доказательства после редизайна (22 PASS, 0 FAIL)
```

Linux-исходники `shell/`, `native/`, `third_party/` и `distribution/` не собираются и не изменяются. Из `shell/` только читаются шрифты и path data знака для встраивания в `Hyprora.exe` (см. [`THIRD_PARTY.md`](../THIRD_PARTY.md)).

## 3. Архитектура

### 3.1. `PanelWindow` (`Hyprora.Ui.PanelWindow`)

Наследует `QQuickWindow`, регистрируется в QML как `PanelWindow` (`QML_NAMED_ELEMENT`).

Свойства:

| Свойство | Тип | Поведение |
| --- | --- | --- |
| `screen` | `QScreen*` | Экран, на котором размещена панель. При смене переподключаются сигналы экрана и пересчитывается геометрия. |
| `heightLogical` | `int` | Логическая высота панели в DIP, по умолчанию `40`, ограничена диапазоном `24…128`; выход за диапазон приводит к зажиму и предупреждению в лог. |
| `edge` | `enum { Top = 0 }` | В P1 поддержан только `Top`; попытка задать другое значение игнорируется с предупреждением. |
| `reserveWorkArea` | `bool` | Всегда `false`. Запись `true` отклоняется и пишется в лог через `qCritical`; никакие AppBar/work-area API не вызываются. |

Флаги Qt-окна в конструкторе: `Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint | Qt::WindowDoesNotAcceptFocus`. Заголовок — `Hyprora Panel` (используется только как имя окна, в UI не выводится).

Методы:

- `prepareForShow()` — до первого `show()` применяет геометрию и нативные стили;
- `applyGeometry(reason)` — пересчёт позиции/размера из `QScreen::availableGeometry()`;
- `Q_INVOKABLE requestClose()` — испускает сигнал `closeRequested` (используется кнопкой «×»).

Обработка изменений:

- `QWindow::screenChanged`, `QQuickWindow::devicePixelRatioChanged`, `QEvent::DevicePixelRatioChange`, `QEvent::WinIdChange` (после пересоздания HWND стиль применяется заново);
- сигналы закреплённого `QScreen`: `geometryChanged`, `availableGeometryChanged`, `logicalDotsPerInchChanged`, `physicalDotsPerInchChanged`, `destroyed`;
- `showEvent` повторно применяет геометрию и стиль.

### 3.2. Геометрия и DPI

Правило позиционирования (все величины — device-independent pixels, DIP):

```text
x      = availableGeometry.x()
y      = availableGeometry.y()
width  = availableGeometry.width()
height = heightLogical
```

То есть панель всегда занимает верхнюю кромку **рабочей области** экрана. Если панель задач сверху, `availableGeometry.y()` уже учитывает её, и панель встанет сразу под ней; если панель задач снизу — панель встанет в `y = 0`. Рабочая область не изменяется.

Win32 используется только для проверки/логирования физического прямоугольника; позиционирование и размер задаются через Qt (`setGeometry` в DIP). `SetWindowPos` вызывается только с флагами `SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOOWNERZORDER | SWP_FRAMECHANGED`, то есть не двигает и не меняет размер окна.

Qt 6 по умолчанию использует per-monitor DPI awareness v2; приложение не выставляет `QT_SCALE_FACTOR*` и логирует фактические значения этих переменных окружения при старте (`<unset>` в штатном запуске).

### 3.3. Win32-граница (`WindowStyle`)

`applyPanelWindowStyle(void *hwnd, QString *error)`:

1. `GetWindowLongPtrW(hwnd, GWL_EXSTYLE)`;
2. добавляет `WS_EX_TOOLWINDOW | WS_EX_TOPMOST | WS_EX_NOACTIVATE`, снимает `WS_EX_APPWINDOW`;
3. `SetWindowLongPtrW` только для переданного HWND;
4. `SetWindowPos(hwnd, HWND_TOPMOST, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOOWNERZORDER | SWP_FRAMECHANGED)`.

`queryPanelWindowStyle(hwnd)` возвращает флаги, `GetDpiForWindow`, `GetAwarenessFromDpiAwarenessContext`/`AreDpiAwarenessContextsEqual` (`PerMonitorV2`), `GetWindowRect`, `IsWindowVisible` и булев набор `toolWindow/topmost/noActivate/appWindow/caption/thickFrame`. `describeStyleInfo` формирует строку для лога.

Функции получают только HWND, созданный самим Qt для `PanelWindow`; никакие чужие окна не перечисляются и не изменяются.

### 3.4. `PanelManager` (`Hyprora::App::PanelManager`)

- Загружает `PanelSurface` из модуля `Hyprora.Ui` через `QQmlComponent::loadFromModule`.
- Подписан на `QGuiApplication::screenAdded`, `screenRemoved`, `primaryScreenChanged`.
- Хранит список `Entry { QPointer<PanelWindow> panel; QPointer<QScreen> screen; }`.
- `syncPanels()` идемпотентно приводит набор панелей к желаемому:
  - режим `MonitorMode::All` — все экраны `QGuiApplication::screens()`;
  - режим `MonitorMode::Primary` — только `primaryScreen()`;
  - удаляет панели исчезнувших/невыбранных экранов и осиротевшие объекты;
  - защитно удаляет дубликаты (предупреждение в лог);
  - переиспользует существующие панели, создаёт только недостающие.
- `createPanel()` задаёт `screen` через initial properties, выставляет `CppOwnership`, подключает `closeRequested → quitRequested`, вызывает `prepareForShow()` и `show()`.
- `setMonitorMode()` уже реализует переключение `all`/`primary` без дублей; UI-переключатель и настройки относится к P2 и в P1 не добавлялся.
- `shutdown()` закрывает и удаляет все панели; безопасен при повторном вызове.

Жизненный цикл приложения: `QGuiApplication::setQuitOnLastWindowClosed(false)` — при отключении монитора панель может быть удалена, но приложение продолжает работать.

### 3.5. Штатный выход

```text
клик по кнопке питания (power_settings_new) в QML
  → PanelWindow::requestClose()
  → сигнал closeRequested
  → PanelManager::quitRequested
  → Application: QTimer::singleShot(0, qApp, QCoreApplication::quit)
  → aboutToQuit (DirectConnection) → Application::shutdown()
  → PanelManager::shutdown(): hide + delete всех панелей
  → event loop exited with code 0
  → Application::~Application(): panelManager, QQmlEngine
  → main: лог "Hyprora exited (code=0)", закрытие лога
  → код возврата процесса 0
```

`QTimer::singleShot(0, ...)` нужен, чтобы не разрушать `PanelWindow` внутри обработчика QML-сигнала `onClicked` (иначе Qt завершает приложение фатальной ошибкой «Object destroyed while one of its QML signal handlers is in progress»). Проверено: выход чистый, без `FATAL`/`CRIT`, единственный экземпляр, мьютекс освобождается (повторный запуск работает).

### 3.6. Single-instance

`SingleInstance` создаёт именованный мьютекс `Local\Hyprora.SingleInstance` (сессионный namespace, без повышения прав). Если мьютекс уже существует, второй процесс пишет в лог `another Hyprora instance is already running; exiting with code 0` и завершается с кодом 0, не создавая окон.

### 3.7. Логирование

`Hyprora::Core::Logging` устанавливает `qInstallMessageHandler`: сообщения Qt (включая `QML`-предупреждения) пишутся в `%LOCALAPPDATA%\Hyprora\logs\prototype.log` (append) и в stderr. Лог содержит версию приложения, Qt runtime/build, ОС, состояние переменных `QT_SCALE_FACTOR*`, параметры каждого `QScreen`, события создания/удаления панелей, геометрию в DIP и физических пикселях, параметры стилей, DPI awareness, флаги выхода.

## 4. Манифест и DPI awareness

`resources/windows/app.manifest` включён в источники цели `Hyprora` — Qt/CMake встраивает его как манифест приложения (в `app.rc` только `VS_VERSION_INFO`). Содержимое:

- `<requestedExecutionLevel level="asInvoker" uiAccess="false"/>`;
- `<dpiAware>true/pm</dpiAware>` и `<dpiAwareness>PerMonitorV2</dpiAwareness>`;
- `<longPathAware>true</longPathAware>`;
- `<supportedOS Id="{8e0f7a12-bfb3-4fe8-b9a5-48fd50a15a9a}"/>` (Windows 10/11).

Извлечённый из собранного `Hyprora.exe` манифест сохранён в [`evidence/p1/extracted-manifest.xml`](evidence/p1/extracted-manifest.xml). В рантайме лог подтверждает `awareness=per-monitor-aware-v2 perMonitorV2=true`, внешняя проверка — `GetDpiForWindow=96`, `GetAwarenessFromDpiAwarenessContext=PER_MONITOR_AWARE_V2` (контекст `0x22`).

## 5. Сборка и запуск

Требования: Windows 11 x64, Visual Studio 2022 Build Tools (MSVC v143, CMake, Ninja), Windows SDK 10.0.26100.0, Qt 6.12.1 kit `msvc2022_64` в `C:/Qt/6.12.1/msvc2022_64`. Qt `bin` не обязан быть в системном `PATH`, но нужен для запуска (или используйте `windeployqt` / добавьте в `PATH`). Переменные `QT_SCALE_FACTOR*` выставлять не нужно и запрещено.

Для шрифтов панели сборка читает (только чтение) файлы `shell/assets/google-sans-flex/…ttf` и `shell/assets/material-symbols/MaterialSymbolsRounded.ttf` из этого же репозитория. Если каталог `shell/assets` отсутствует, configure завершается понятной ошибкой `Missing upstream font`. Шрифты встраиваются в ресурсы `Hyprora.exe` и берутся из установленного kit только при запуске DLL Qt.

Из обычного PowerShell (чистая сборка):

```powershell
cmd /c '"C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" && cd /d C:\Users\hlepnik\Documents\hyperstackWIN\hyprora-windows\windows && (if exist build rmdir /s /q build) && cmake --preset windows-x64-release && cmake --build --preset windows-x64-release'
```

Либо из x64 Native Tools Command Prompt for VS 2022 в каталоге `windows\`:

```bat
cmake --preset windows-x64-release
cmake --build --preset windows-x64-release
```

Результаты в `windows\build\bin`:

- `Hyprora.exe` — приложение (Windows subsystem);
- `test_panelwindow.exe` — unit-тест (консольная подсистема).

Запуск приложения:

```powershell
$env:PATH = "C:\Qt\6.12.1\msvc2022_64\bin;$env:PATH"
.\windows\build\bin\Hyprora.exe
```

Выход — круглая кнопка питания в правой части панели (30×30 DIP, центр около `x=1895, y=20`; при 100 % DPR зона нажатия `x 1880…1910, y 5…35`, контрольная точка приёмки `(1898, 20)` входит в неё). При наведении в правой пилюле показывается подсказка «Exit Hyprora». Второй запуск при работающем первом завершается с кодом 0. Аварийное завершение (`taskkill /F /IM Hyprora.exe`) не оставляет изменений в системе: рабочая область, taskbar и Explorer не затрагиваются, повторный запуск создаёт панель заново.

Unit-тест:

```powershell
$env:PATH = "C:\Qt\6.12.1\msvc2022_64\bin;$env:PATH"
.\windows\build\bin\test_panelwindow.exe
# или: ctest --test-dir .\windows\build -C Release --output-on-failure
```

Приёмочный стенд P1 (PowerShell, реальный рабочий стол; выполняет клики, сочетания клавиш, `taskkill`):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\tests\manual\p1_acceptance.ps1
```

Скрипт создаёт вспомогательное окно `fg_window.ps1` (WinForms) для проверки сохранения фокуса, снимает скриншоты в каталог доказательств, пишет протокол в консоль. **Внимание:** скрипт намеренно нажимает `Win`, `Win+D`, `Alt+Tab`, `Ctrl+Shift+Esc`, кликает мышью и завершает `Hyprora.exe` через `taskkill /F`; запускайте его только на тестовом рабочем столе.

## 6. Границы безопасности P1

Реализация сознательно не содержит:

- `SHAppBarMessage`/`ABM_*`, резервирования рабочей области, управления автоскрытием панели задач;
- скрытия/перемещения/перезапуска `explorer.exe`, манипуляций с `Shell_TrayWnd`, `Progman`, `WorkerW`, `Taskmgr.exe`;
- `SetWindowsHookEx`, `RegisterHotKey`, перехвата или блокировки клавиш;
- watchdog, heartbeat, `recovery.json`, автозапуска, служб, заданий планировщика, правки реестра/групповых политик;
- повышения прав (`asInvoker`);
- статической линковки Qt (используются динамические DLL);
- Python/Lua/systemd/Quickshell и Linux/Wayland-исходников в сборке. Из upstream используются только шрифты и path data знака (только чтение, без изменения файлов).

`SetWindowLongPtrW` и `SetWindowPos` используются только в `WindowStyle.cpp` и только для HWND собственной панели; `SetWindowPos` не меняет позицию и размер. Проверка импортов `Hyprora.exe` и поиск по исходникам — в [`P1_TEST_REPORT.md`](P1_TEST_REPORT.md) и `evidence/p1/`.

## 7. Известные ограничения P1

1. **Overlay-режим.** Панель не резервирует рабочую область. Максимизированные окна занимают весь экран до `y = 0`, поэтому панель перекрывает их верхние 40 DIP (например, строку заголовка/вкладок). Это документированное ограничение прототипа до шлюза безопасности P5.
2. **Полноэкранные приложения** (игры, видео) не обнаруживаются и не скрывают панель; topmost-панель может оставаться поверх них.
3. **Только верхний край** (`edge = Top`).
4. **Проверено только на одном дисплее 1920×1080 при 100 % DPI.** Масштабирование 150 %, смешанные DPI, второй монитор, горячее подключение/отключение и смена основного экрана — **BLOCKED** (нет соответствующего оборудования/стенда). Код к этому архитектурно готов (обработка сигналов `QScreen`, `devicePixelRatio`, `screenAdded/Removed/primaryScreenChanged`, режимы `all`/`primary`), но фактическими испытаниями не подтверждён. Виртуальный второй дисплей и `QT_SCALE_FACTOR` как замена не использовались (запрещено условиями P1).
5. **Положение панели задач сверху** не проверено на реальном стенде (панель задач закреплена снизу; менять настройки пользователя ради теста не стали). Формула `availableGeometry()` должна работать и для верхней панели задач, но это не подтверждено прогоном.
6. **Ctrl+Alt+Del и Win+L** не автоматизированы (SAS нельзя синтезировать; блокировка сеанса требует ручной разблокировки). Проверены `Win`, `Win+D`, `Alt+Tab`, `Ctrl+Shift+Esc`.
7. **Упаковка и LGPL-поставка** (копирование DLL Qt, `windeployqt`, письменное предложение исходников) не выполнялись; для запуска Qt берётся из установленного kit. См. `windows/THIRD_PARTY.md`.
8. **Нет настроек и сохранения состояния** — высота 40 DIP и режим `all` зашиты в QML/коде; переключатель `all`/`primary` доступен только через C++ API `PanelManager::setMonitorMode`.
9. **Высота 24…128** и `edge=Top` проверяются unit-тестом; UI-регулировки высоты в P1 нет (P2).
10. **Завершение через `taskkill /F`** не выполняет `aboutToQuit`, но не оставляет мусора в ОС (проверено).
11. **Прозрачное окно визуального слоя.** Окно имеет `color: transparent`, а скруглённая капсула и тень рисуются внутри тех же 40 DIP; это нужно для скруглений и мягкой глубины. Геометрия окна остаётся `(0,0 1920x40)`, второй HWND не создаётся, рабочая область не резервируется. Контраст капсулы зависит от обоев/окна под панелью — это осознанное решение визуального слоя, а не системный blur-background.
12. **Шрифты из upstream-ассетов.** Сборка `windows/` теперь зависит от наличия `shell/assets/google-sans-flex` и `shell/assets/material-symbols` в репозитории; лицензии и границы использования описаны в [`THIRD_PARTY.md`](../THIRD_PARTY.md).

## 8. Что относится к следующим этапам

- **P2:** часы/дата, тестовая система тем, `PrototypeSettings` (`prototype.json`, `.bak`, восстановление), UI высоты 32–64 и переключатель `Все`/`Основной`, кнопка выхода.
- **P3:** `Hyprora.TestApp.exe` (A/B/C) и `ShellLauncher` (`ShellExecuteExW`).
- **P4:** полный прогон `ACCEPTANCE_CRITERIA.md`, включая multi-monitor/150 % на подходящем стенде.
- **P5 (шлюз безопасности):** AppBar/резервирование края, watchdog, восстановление — только после отдельной приёмки.
