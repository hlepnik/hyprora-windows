# Hyprora Windows — отчёт о фактических проверках P1

> **Исторический отчёт.** Относится к старой панели `windows/qml/bar/`.
> Текущий статус и проверки полосы бара Hyprstack:
> [`P1_BAR_PORT_REPORT.md`](P1_BAR_PORT_REPORT.md).

**Дата прогона:** 15.12.2026, 18:41:45–18:42:08 (финальная сборка после добавления SPDX-заголовков и правки манифеста).  
**Ветка:** `windows-port`.  
**Статус:** P1 принят на одном дисплее 1920×1080 @ 100 %: **22 PASS, 0 FAIL, 0 BLOCKED в автоматизированном прогоне, 1 NOT RUN** (Ctrl+Alt+Del/Win+L — ручная проверка), плюс **6 BLOCKED**-проверок, требующих 150 % или второго монитора. Полная приёмка multi-monitor/DPI не выполнена.

Все доказательства лежат в [`evidence/p1/`](evidence/p1/). Ниже — сводка и выдержки; полные логи приложены.

> **Историческая справка.** Этот отчёт описывает прогон до визуального редизайна панели (старая полоса `#111417` с «×»). После редизайна панель проверена повторно на том же стенде: **22 PASS, 0 FAIL, 8/8 unit-тестов**, скриншоты «после» и полный лог лежат в [`evidence/p1-redesign/`](evidence/p1-redesign/), сводка — в [`P1_VISUAL_REDESIGN.md`](P1_VISUAL_REDESIGN.md). Архитектурные проверки (геометрия, стили, DPI, фокус, безопасность) не менялись.

---

## 1. Стенд

| Параметр | Значение |
| --- | --- |
| ОС | Windows 11 Enterprise 10.0.26200 x64 (Windows 10 не проверялась) |
| Процесс | обычный пользователь, `IsAdmin=False`, без UAC-повышения |
| Дисплей | один `Generic PnP Monitor` / `VG259QMR5A`, 1920×1080, 100 % (DPI 96), рабочая область `(0,0 1920x1032)` |
| Видеоконтроллер | NVIDIA GeForce GTX 1070, 1920×1080 |
| Панель задач | Explorer PID 4076 (запущен 12:35:03.393), `Shell_TrayWnd` hwnd 65808, видима, rect `(0,1032 1920x48)` — снизу |
| Компилятор | MSVC 2022 Build Tools (v143, `cl` 19.44), Windows SDK 10.0.26100.0 |
| CMake / Ninja | CMake 3.31.6-msvc6, Ninja 1.12.1 (из Build Tools, через `vcvars64.bat`) |
| Qt | 6.12.1, kit `C:\Qt\6.12.1\msvc2022_64`, динамические DLL |
| Окружение | `QT_SCALE_FACTOR`, `QT_SCREEN_SCALE_FACTORS`, `QT_ENABLE_HIGHDPI_SCALING`, `QT_SCALE_FACTOR_ROUNDING_POLICY` — не заданы (лог: `<unset>`) |
| Сборка | `windows/build/bin/Hyprora.exe` (189 440 байт), `test_panelwindow.exe` (65 024 байт) |
| Лог приложения | `%LOCALAPPDATA%\Hyprora\logs\prototype.log`, новый участок сохранён как `evidence/p1/p1-run-log.txt` (123 строки, 4 чистых выхода) |

## 2. Чистая сборка

Команда: `vcvars64.bat` → удаление `windows/build` → `cmake --preset windows-x64-release` → `cmake --build --preset windows-x64-release` (bat-обёртка, лог `hyprora-build-final.log`).

Результат: **PASS** — код возврата 0, 39 шагов Ninja, `Hyprora.exe` и `test_panelwindow.exe` собраны и слинкованы; предупреждений компилятора/линкера (`warning C*`, `error C*`, `LNK*`) — 0. В configure присутствуют только штатные диагностические сообщения CMake (`Could NOT find WrapVulkanHeaders`, `CMAKE_HAVE_LIBC_PTHREAD - Failed` в проверке pthread), не влияющие на сборку.

## 3. Unit-тесты (`test_panelwindow`, Qt Test)

Команда: `windows\build\bin\test_panelwindow.exe` (с `PATH` на Qt `bin`).  
Результат: **PASS** — код возврата 0, **8 passed, 0 failed, 0 skipped** (включая `initTestCase`/`cleanupTestCase`; 6 тестовых методов). Полный вывод: [`evidence/p1/test_panelwindow-output.txt`](evidence/p1/test_panelwindow-output.txt).

| Тест | Что проверяет | Результат |
| --- | --- | --- |
| `defaults` | `heightLogical == 40`, `edge == Top`, `reserveWorkArea == false`, флаги `FramelessWindowHint`, `WindowStaysOnTopHint`, `WindowDoesNotAcceptFocus` | PASS |
| `heightIsClamped` | `heightLogical` зажимается в `24…128` (10 → 24, 500 → 128, 40 → 40) с предупреждением в лог | PASS |
| `rejectsNonTopEdge` | попытка задать не-`Top` край игнорируется, остаётся `Top` | PASS |
| `requestCloseEmitsSignal` | `requestClose()` испускает `closeRequested` ровно один раз | PASS |
| `reserveWorkAreaTrueIsRejectedAndLogged` | `setReserveWorkArea(true)` оставляет `false`, не испускает `reserveWorkAreaChanged`, пишет `QtCriticalMsg` с текстом `reserveWorkArea=true is forbidden in P1` | PASS |
| `geometryAndStyleFollowAvailableGeometry` | после `prepareForShow()` геометрия равна `(available.x, available.y, available.width, 40)`; внешний `queryPanelWindowStyle` подтверждает tool/topmost/noactivate, отсутствие appWindow/caption/thickFrame, `physicalRect` соответствует DIP при DPR 1.0 | PASS |

Выдержка:

```text
PASS   : TestPanelWindow::defaults()
PASS   : TestPanelWindow::heightIsClamped()
PASS   : TestPanelWindow::rejectsNonTopEdge()
PASS   : TestPanelWindow::requestCloseEmitsSignal()
PASS   : TestPanelWindow::reserveWorkAreaTrueIsRejectedAndLogged()
PASS   : TestPanelWindow::geometryAndStyleFollowAvailableGeometry()
Totals: 8 passed, 0 failed, 0 skipped, 0 blacklisted, 9ms
```

## 4. Приёмочный прогон на рабочем столе

Команда: `powershell -NoProfile -ExecutionPolicy Bypass -File windows\tests\manual\p1_acceptance.ps1`.  
Скрипт использует P/Invoke (`GetWindowRect`, `GetWindowLongPtrW`, `GetDpiForWindow`, `GetAwarenessFromDpiAwarenessContext`, `MonitorFromWindow`/`GetMonitorInfoW`, `FindWindow("Shell_TrayWnd")`, `SendInput`/`mouse_event`, `keybd_event`) и WinForms-окно `fg_window.ps1` для контроля фокуса.  
Протокол: [`evidence/p1/p1-acceptance-console.txt`](evidence/p1/p1-acceptance-console.txt) (**22 PASS, 0 FAIL, 1 NOT RUN**), лог приложения: [`evidence/p1/p1-run-log.txt`](evidence/p1/p1-run-log.txt).

| ID | Проверка | Статус | Фактический результат / доказательство |
| --- | --- | --- | --- |
| `P1-GEO-COUNT` | Один видимый panel-HWND на процесс | **PASS** | Run A, PID 17888: ровно 1 видимое top-level окно `Qt6121QWindowIcon` «Hyprora Panel» |
| `P1-GEO-RECT` | Геометрия = `availableGeometry` по x/y/width + `heightLogical` 40 DIP | **PASS** | `GetWindowRect=(0,0 1920x40)`, `availableGeometry=(0,0 1920x1032)`, DPR 1.0 |
| `P1-STYLES` | Внешние Win32-стили | **PASS** | `ExStyle=0x8000088` (`WS_EX_TOOLWINDOW 0x80`, `WS_EX_TOPMOST 0x8`, `WS_EX_NOACTIVATE 0x08000000`); `Style=0x96000000`; tool/topmost/noactivate=true; appWindow/caption/thickFrame=false; popup=true |
| `P1-DPI-100` | DPI/awareness при 100 % | **PASS** | `GetDpiForWindow=96`, awareness `PER_MONITOR_AWARE(2)`, context `0x22` (PerMonitorV2), DPR 1.0; манифест — см. §5 |
| `P1-WORKAREA-RUN` | Рабочая область, taskbar и Explorer во время работы | **PASS** | WorkArea `(0,0 1920x1032)`, tray hwnd 65808 видим, rect `(0,1032 1920x48)`, Explorer PID 4076/start 12:35:03.393 — без изменений |
| `P1-FG-SETUP` | Контролируемое активное окно | **PASS** | WinForms-окно `Hyprora Foreground Test Window` (PID 17000, hwnd 1117232) стало foreground |
| `P1-FOCUS-BG-CLICK` | Клик по фону панели не забирает фокус | **PASS** | Клик (600,20) по панели: foreground остался тот же hwnd 1117232/PID 17000; панель жива, геометрия `(0,0 1920x40)` не изменилась |
| `P1-EXIT-BUTTON` | Кнопка «×»: штатный выход и сохранение фокуса | **PASS** | Клик по «×»: Hyprora завершилась с кодом 0, процессов Hyprora нет, foreground по-прежнему hwnd 1117232, тестовое приложение живо |
| `P1-WORKAREA-AFTER-EXIT` | Состояние ОС после выхода | **PASS** | WorkArea/tray/Explorer идентичны исходным |
| `P1-SINGLE-INSTANCE` | Второй экземпляр | **PASS** | Второй запуск PID 16712 завершился с кодом 0; первый PID 24172 жив, 1 панель, лишних процессов 0; в логе `another Hyprora instance is already running; exiting with code 0` |
| Run B cleanup | Выход первого экземпляра кнопкой | **PASS** | `exited=True code=0` |
| `P1-SHORTCUT-FG-SETUP` | Контролируемое активное окно перед тестом сочетаний | **PASS** | Run C: Hyprora PID 2408, foreground hwnd 1445264 (PID 17380) |
| `P1-SHORTCUT-WIN` | Клавиша Win | **PASS** | Win открыла меню «Пуск» (foreground `SearchHost` PID 5228, «Поиск»); Esc вернул фокус на тестовое окно hwnd 1445264 |
| `P1-SHORTCUT-WIND` | Win+D | **PASS** | Win+D показала рабочий стол (foreground `explorer` «Program Manager»), панель осталась видима/topmost в `(0,0 1920x40)`; второй Win+D восстановил окна, панель не пострадала |
| `P1-SHORTCUT-ALTTAB` | Alt+Tab | **PASS** | Alt+Tab переключил foreground на OpenCode hwnd 263454; панель не затронута. Скриншот переключателя `p1-alt-tab-switcher.png` визуально проверен: в списке 9 окон (тестовое окно, OpenCode, браузер, Проводник, Happ, VS Code, Яндекс Музыка, KeyRay, Steam), **окна Hyprora среди них нет** |
| `P1-SHORTCUT-TASKMGR` | Ctrl+Shift+Esc | **PASS** | Запущен «Диспетчер задач» PID 18928 (hwnd 3279724, responding=True); закрыт после теста через UI Automation `WindowPattern.Close()` (синтетический ввод не достигает elevated-окна); панель Hyprora не затронута |
| `P1-SHORTCUT-SAS-LOCK` | Ctrl+Alt+Del, Win+L | **NOT RUN** | Ctrl+Alt+Del — Secure Attention Sequence, не синтезируется `SendInput`; Win+L блокирует интерактивный сеанс и требует ручной разблокировки. Требуется ручная проверка |
| `P1-EXIT-AFTER-SHORTCUTS` | Выход после сочетаний клавиш | **PASS** | Кнопка «×» → код 0, foreground сохранён |
| `P1-TASKKILL-OS-STATE` | `taskkill /F` и состояние ОС | **PASS** | `taskkill /F /PID 26096` → процесс и панель исчезли; WorkArea `(0,0 1920x1032)`, tray `(0,1032 1920x48)` видим, Explorer PID 4076 не изменился |
| `P1-RELAUNCH-AFTER-KILL` | Повторный запуск после аварийного завершения | **PASS** | Новый PID 19052, 1 панель `(0,0 1920x40)` |
| `P1-EXIT-AFTER-RELAUNCH` | Штатный выход после повторного запуска | **PASS** | Кнопка «×» → код 0 |
| `P1-LOG-CLEAN` | Чистота лога | **PASS** | В новом участке лога нет строк `FATAL`/`CRIT` |
| `P1-LOG-PMV2` | Лог подтверждает PerMonitorV2 и overlay-режим | **PASS** | Строки `native style`: `awareness=per-monitor-aware-v2 perMonitorV2=true ... reserveWorkArea=false` |
| `P1-LOG-EXIT0` | Логирование чистого выхода | **PASS** | `=== Hyprora exited (code=0) ===` зафиксировано 4 раза (все штатные выхода) |

### 4.1. Выдержки из лога приложения (Run A, `p1-run-log.txt`)

```text
2026-12-15 18:41:46.594 INFO [default] [App] Hyprora 0.1.0 startup
2026-12-15 18:41:46.594 INFO [default] [App] Qt runtime=6.12.1 builtWith=6.12.1
2026-12-15 18:41:46.594 INFO [default] [App] OS=Windows 11 Version 25H2 kernel=10.0.26200 arch=x86_64
2026-12-15 18:41:46.594 INFO [default] [App] env QT_SCALE_FACTOR=<unset>
...
2026-12-15 18:41:46.606 INFO [default] [PanelManager] screen name="VG259QMR5A" geometry=(0,0 1920x1080) availableGeometry=(0,0 1920x1032) dpr=1.00 logicalDpi=96.00 physicalDpi=90.09 primary=true
2026-12-15 18:41:46.830 INFO [default] [PanelWindow] geometry reason="prepare" screen=VG259QMR5A avail=(0,0 1920x1032) requested=(0,0 1920x40) actualLogical=(0,0 1920x40) physical=(0,0 1920x40) dpr=1.00 heightLogical=40 dpi=96
2026-12-15 18:41:46.830 INFO [default] [PanelWindow] native style reason="prepare" hwndStyles ex=0x8000088 style=0x86000000 tool=true topmost=true noactivate=true appWindow=false caption=false thickFrame=false dpi=96 dpiScale=1.00 awareness=per-monitor-aware-v2 perMonitorV2=true physicalRect=(0,0 1920x40) reserveWorkArea=false
2026-12-15 18:41:46.832 INFO [default] [App] panel check hwndStyles ex=0x8000088 style=0x96000000 tool=true topmost=true noactivate=true appWindow=false caption=false thickFrame=false dpi=96 dpiScale=1.00 awareness=per-monitor-aware-v2 perMonitorV2=true physicalRect=(0,0 1920x40)
...
2026-12-15 18:41:51.209 INFO [default] [App] quit requested from panel
2026-12-15 18:41:51.212 INFO [default] [App] shutdown: closing panels
2026-12-15 18:41:51.212 INFO [default] [PanelManager] shutdown, closing 1 panel(s)
2026-12-15 18:41:51.212 INFO [default] [PanelManager] destroying panel for screen VG259QMR5A (remaining=0)
2026-12-15 18:41:51.229 INFO [default] [App] shutdown complete
2026-12-15 18:41:51.229 INFO [default] [main] event loop exited with code 0
2026-12-15 18:41:51.230 INFO [default] === Hyprora exited (code=0) ===
```

### 4.2. Визуальные доказательства

| Файл | Что видно |
| --- | --- |
| [`p1-panel-100.png`](evidence/p1/p1-panel-100.png) | Тёмная панель высотой 40 px во всю ширину 1920 px вверху экрана; слева синяя полоса-акцент и надпись «Hyprora», справа кнопка «×»; панель задач Windows видна внизу и не перекрыта |
| [`p1-panel-with-foreground-window.png`](evidence/p1/p1-panel-with-foreground-window.png) | Панель поверх рабочего стола при активном тестовом окне; тестовое окно показывает «Clicks received: 0» — клик по фону панели не активировал панель и не ушёл в чужое окно |
| [`p1-alt-tab-switcher.png`](evidence/p1/p1-alt-tab-switcher.png) | Открытый переключатель Alt+Tab: панель Hyprora отсутствует в списке окон; сама панель остаётся видимой сверху |

Скриншоты снимались через `Graphics.CopyFromScreen` (весь экран 1920×1080) во время выполнения сценариев.

### 4.3. Проверка `reserveWorkArea = true`

- Unit-тест `reserveWorkAreaTrueIsRejectedAndLogged`: после `setReserveWorkArea(true)` значение остаётся `false`, сигнал изменения не испускается, в лог через `qCritical` пишется `[PanelWindow] reserveWorkArea=true is forbidden in P1; overlay only, request ignored`. **PASS**.
- В UI/настройках P1 свойство не выведено; в QML `reserveWorkArea` не задаётся; в логе каждого запуска `reserveWorkArea=false`. Импортов `SHAppBarMessage`/`ABM_*` нет (§5).

## 5. Манифест, импорты и запрещённые API

### 5.1. Извлечённый манифест

`mt.exe -inputresource:Hyprora.exe;#1 -out:extracted-manifest.xml` (Windows SDK 10.0.26100.0 x64), файл — [`evidence/p1/extracted-manifest.xml`](evidence/p1/extracted-manifest.xml):

- `<requestedExecutionLevel level="asInvoker" uiAccess="false">` — **PASS**;
- `<dpiAware>true/pm</dpiAware>`, `<dpiAwareness>PerMonitorV2</dpiAwareness>`, `<longPathAware>true</longPathAware>` — **PASS**;
- `<supportedOS Id="{8e0f7a12-bfb3-4fe8-b9a5-48fd50a15a9a}">` (Windows 10/11) — **PASS**.

### 5.2. Импорты `Hyprora.exe` (`dumpbin /imports`)

Файл: [`evidence/p1/dumpbin-imports.txt`](evidence/p1/dumpbin-imports.txt). Зависимости: `Qt6Quick.dll`, `Qt6Qml.dll`, `Qt6Gui.dll`, `Qt6Core.dll`, `USER32.dll`, `SHELL32.dll`, `ole32.dll`, `KERNEL32.dll`, CRT/MSVC runtime. Нет `dbus`, `LayerShellQt`, `QuickPrivate`, `qalculate`, `sensors`, Python/Lua/Quickshell.

Поиск по таблице импортов (`SHAppBarMessage`, `ABM_`, `SetWindowsHookEx`, `RegisterHotKey`, `ShellExecute`, `Shell_TrayWnd`, `explorer`, `ShowWindow`, `SetForegroundWindow`): **совпадений нет**. Найдены только `SetWindowLongPtrW` и `SetWindowPos` — они используются в `platform/windows/WindowStyle.cpp` для собственного HWND панели (см. §5.3).

### 5.3. Поиск запрещённых идентификаторов по исходникам

Скан `app/`, `core/`, `platform/`, `qml/`, `resources/` (файл [`evidence/p1/forbidden-api-scan.txt`](evidence/p1/forbidden-api-scan.txt)) по шаблону `SHAppBarMessage|ABM_|SetWindowsHookEx|RegisterHotKey|Shell_TrayWnd|Progman|WorkerW|explorer|AutoHide|Watchdog|watchdog|SetWindowLongPtr|SetWindowPos|ShowWindow|SetForegroundWindow|ShellExecute|CreateProcess|WinExec|recovery.json|reg add|HKEY_`:

```text
platform\windows\WindowStyle.cpp:50: const LONG_PTR previous = SetWindowLongPtrW(hwnd, GWL_EXSTYLE, newStyle);
platform\windows\WindowStyle.cpp:52: return fail(QStringLiteral("SetWindowLongPtrW(GWL_EXSTYLE) failed with error %1")
platform\windows\WindowStyle.cpp:59: if (!SetWindowPos(hwnd, HWND_TOPMOST, 0, 0, 0, 0,
platform\windows\WindowStyle.cpp:62: return fail(QStringLiteral("SetWindowPos failed with error %1").arg(GetLastError()));
```

Других совпадений нет: нет `explorer`, `Shell_TrayWnd`, `Progman`, `WorkerW`, `SHAppBarMessage`/`ABM_*`, хуков, глобальных горячих клавиш, watchdog, `recovery.json`, правок реестра. `SetWindowLongPtrW`/`SetWindowPos` вызываются только для HWND, созданного `PanelWindow` (собственное окно), причём `SetWindowPos` имеет `SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOOWNERZORDER | SWP_FRAMECHANGED`.

`QT_SCALE_FACTOR*` в коде только читаются/логируются (`Application::logEnvironment`), не выставляются.

## 6. BLOCKED и NOT RUN

| Проверка | Статус | Причина / что осталось непроверенным |
| --- | --- | --- |
| Масштаб 150 % (и 125/200 %) на одном мониторе, AC-G-02 | **BLOCKED** | Единственный дисплей настроен на 100 % (`AppliedDPI=96`). Смена системного масштаба требует смены параметров дисплея/перезагрузки и затрагивает пользовательскую сессию; `QT_SCALE_FACTOR` как подмена запрещён. Пересчёт DIP→physical в коде основан на `QScreen::devicePixelRatio()` и `availableGeometry()`, но на 150 % фактически не проверялся |
| Второй монитор: панель на каждом экране (`all`), AC-G-04 | **BLOCKED** | В системе один дисплей (`Win32_VideoController` — один выход 1920×1080, `Screen.AllScreens` — один экран). Нет второго физического/виртуального дисплея |
| Два монитора с разным DPI, AC-G-05 | **BLOCKED** | То же |
| Горячее подключение/отключение монитора, смена основного экрана, AC-G-06 | **BLOCKED** | То же; обработчики `screenAdded/screenRemoved/primaryScreenChanged` в `PanelManager` и `QScreen::destroyed` в `PanelWindow` реализованы, но не испытаны на реальном событии |
| Смена масштаба на лету, AC-G-07 | **BLOCKED** | То же |
| Режим `primary` и переключение `all ↔ primary` на реальном окне, AC-G-03 | **BLOCKED (частично)** | На одном мониторе визуально режимы неотличимы; C++ API `PanelManager::setMonitorMode` и `syncPanels` реализованы и покрыты обзором кода, но отдельного рантайм-прогона переключения режима и UI-переключателя (P2) не было |
| Панель задач сверху (позиция панели относительно верхнего taskbar) | **NOT RUN** | На стенде панель задач закреплена снизу; менять настройки панели задач пользователя не стали. Проверка формулы `availableGeometry.y()` для верхнего taskbar не выполнялась |
| Windows 10 22H2 | **NOT RUN** | Стенд только с Windows 11 10.0.26200 |
| `Ctrl+Alt+Del`, `Win+L` (AC-I-03 частично) | **NOT RUN** | SAS невозможно синтезировать; блокировка сеанса требует ручной разблокировки. Нужна ручная проверка; отсутствие хуков/горячих клавиш подтверждено сканом |
| Полный снимок реестра/автозапуска/служб/заданий планировщика до/после (AC-I-06) | **NOT RUN** | Снимок ОС до/после не снимался; косвенно: в коде и импортах нет обращений к реестру, службам, планировщику, автозапуску; приложение запускается с `asInvoker` и не пишет ничего кроме `%LOCALAPPDATA%\Hyprora\logs\prototype.log` |
| Высота панели 32/64 и кнопки `−`/`+`, смена тем, часы (AC-C-04, AC-D, AC-E, AC-F) | **NOT RUN (вне P1)** | Реализация UI-переключателей, тем, часов и настроек относится к P2 |
| P3/P4-сценарии (`Hyprora.TestApp.exe`, `prototype.json`, восстановление) | **NOT RUN (вне P1)** | P2/P3 не реализовывались |

## 7. Сопоставление с критериями приёмки (`ACCEPTANCE_CRITERIA.md`)

| AC | Статус в рамках P1 | Комментарий |
| --- | --- | --- |
| AC-A-01…03 | PASS (для P1-сборки) | Тулчейн зафиксирован в `docs/TOOLCHAIN.md`; чистая сборка без предупреждений; `dumpbin` показывает только Qt/системные DLL; сеть при сборке не используется |
| AC-A-04 | PASS (P1-часть) | `test_panelwindow`: 8 passed, 0 failed. Тесты `test_prototypesettings`, `test_theme_contrast` относятся к P2 |
| AC-B-01…05 | PASS (P1-часть) | `asInvoker`, запуск без UAC, панель появляется, single-instance, штатный выход с кодом 0, повторный запуск. Сохранение/восстановление настроек — P2 |
| AC-C-01 | PASS | См. `P1-GEO-*`, `P1-WORKAREA-*`; taskbar снизу не перекрыт. Случай taskbar сверху — NOT RUN |
| AC-C-02 | PASS | `P1-STYLES`, `P1-FOCUS-BG-CLICK`, `P1-EXIT-BUTTON`, `P1-SHORTCUT-ALTTAB`, скриншот Alt+Tab; панель не в taskbar (WS_EX_TOOLWINDOW, без кнопки на панели задач — визуально на скриншотах) |
| AC-C-03 | PASS | QML-поверхность `Hyprora.Ui.PanelSurface` встроена в ресурсы (`qmlcachegen`/rcc в сборке), отрисовка Qt Quick, GDI-отрисовки контента нет; ошибок QML в логе нет |
| AC-C-04 | NOT RUN (P2) | Высота 40 читаема (скриншоты); шаги 32/64 и кнопки `−`/`+`, часы/дата — P2 |
| AC-C-05 | PASS (частично) | Клик по фону панели не активирует панель и не меняет фокус; хук не ставится. Клик по рабочему столу рядом и «проваливание» в чужие окна отдельным сценарием не проверялись |
| AC-G-01 | PASS | 100 %, один монитор, без `QT_SCALE_FACTOR*`: геометрия `(0,0 1920x40)`, высота по скриншоту 40 px |
| AC-G-02 | **BLOCKED** | См. §6 |
| AC-G-03 | BLOCKED/частично | См. §6 |
| AC-G-04…07 | **BLOCKED** | См. §6 |
| AC-G-08 | PASS (частично) | Рабочая область/taskbar/Explorer неизменны до, во время, после выхода и `taskkill /F`; Win, Win+D, Alt+Tab, Ctrl+Shift+Esc работают; Ctrl+Alt+Del/Win+L — NOT RUN |
| AC-I-01 | PASS | `asInvoker` в манифесте, `IsAdmin=False`, UAC-запроса нет |
| AC-I-02 | PASS | Explorer PID/время старта и `Shell_TrayWnd` rect не изменились; в коде нет манипуляций чужими окнами |
| AC-I-03 | PASS (частично) / NOT RUN | См. выше |
| AC-I-04 | PASS (частично) | `taskkill /F` → ОС не затронута, повторный запуск работает; восстановление настроек — P2 |
| AC-I-05 | PASS | Скан исходников и импортов: AppBar/watchdog/хуки/глобальные клавиши отсутствуют |
| AC-I-06 | NOT RUN | Снимок реестра/автозапуска не снимался; по коду и импортам таких обращений нет |
| AC-I-07 | PASS | Ограничения overlay-режима описаны в [`P1_PANEL.md`](P1_PANEL.md) (раздел 7) и `windows/README.md` |

## 8. Вывод

- P1-функциональность (панель, геометрия от `availableGeometry()` в DIP, Win32-стили собственного HWND, PerMonitorV2-манифест, `PanelManager` с режимами `all`/`primary`, штатный выход, single-instance, отсутствие резервирования рабочей области и запрещённых API) **реализована и подтверждена** на одном дисплее 1920×1080 @ 100 %: 22 PASS в приёмочном прогоне, 0 FAIL, 8/8 unit-тестов.
- **Полная приёмка P1 не достигнута**: проверки 150 % DPI, второго монитора, mixed-DPI, горячего подключения и смены основного экрана — **BLOCKED** из-за одно-мониторного стенда 100 %; `Ctrl+Alt+Del`/`Win+L`, верхнее расположение taskbar и Windows 10 — **NOT RUN**. Эти пункты нельзя считать PASS; для их закрытия нужен стенд с двумя дисплеями и разным масштабом (или ручная проверка на нём).
- P2/P3 (часы, темы, настройки, A/B/C, `prototype.json`) сознательно не входили в объём и остаются следующими этапами.
