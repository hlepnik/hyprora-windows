# P1: порт полосы бара Hyprstack на Windows

Ветка: `windows-port`
Дата: 2026-12-16
Среда: Windows 11 25H2, Qt 6.12.1 MSVC 2022 x64, C++20, QML, CMake + Ninja

## Статус и границы

Полоса бара портирована из оригинала (`reference/github-hyprstack-shell/shell`,
идентичная копия — `hyprora-windows/shell`) по принципу Source-First: оригинальный
QML лежит в `windows/qml-imports/` с минимальными патчами, C++-совместимость — в
`windows/platform/hyprstack/`, сторонний рендерер фигур — в
`windows/third_party/m3shapes`.

**P1 закрыт только в объёме полосы бара и не объявляется завершённым целиком.**
Попауты и drawers (logo → launcher, clock → dashboard, bell → sidebar,
power → session, activeWindow → workspacewindows, статусы → network/bluetooth/
battery/audio/vpn/tray) в P1 не реализованы: им нужна полноэкранная
click-through layer-поверхность и input region, а окно панели в P1 — полоса
высотой 60 DIP. Это архитектура P2; в P1 они не имитируются заглушками.

---

## A. Аудит

### A.1 Что сравнивалось

| | путь |
|---|---|
| Оригинал | `reference/github-hyprstack-shell/shell` |
| Копия оригинала в репозитории | `hyprora-windows/shell` |
| Порт (runtime-импорт) | `hyprora-windows/windows/qml-imports` — 96 файлов, 77 QML |
| Хост-панель | `hyprora-windows/windows/qml/panels/PanelSurface.qml` |
| Windows-совместимость | `hyprora-windows/windows/platform/hyprstack` (QmlCompat, LazyListView, AnimatedRepeater) |
| M3-фигуры | `hyprora-windows/windows/third_party/m3shapes` (30 файлов) |
| Окно панели | `hyprora-windows/windows/platform/windows/qml/PanelWindow.{h,cpp}` |

Каждый файл `qml-imports/qs/**` сопоставлен с оригиналом побайтово
(`git diff --no-index`), результат классифицирован ниже.

### A.2 Классификация QML бара

**Verbatim (19 файлов, побайтово равны оригиналу):**
`components/{Anim,CAnim,Logo,MaterialIcon,ScreenState,StateLayer,StyledClippingRect,StyledRect,StyledText}.qml`,
`components/misc/Ref.qml`, `modules/bar/BarWrapper.qml`,
`modules/bar/components/{GroupBackground,NotificationCenterButton,OsIcon}.qml`,
`modules/bar/components/status/{BatteryStatus,LockStatus}.qml`,
`modules/bar/components/workspaces/{GapMarkers,OccupiedBg}.qml`,
`utils/Strings.qml`.

**Механические патчи (1–8 строк, без изменения визуала):**
`Bar.qml`, `ActiveWindow.qml`, `Clock.qml`, `StatusIcons.qml`, `Tray.qml`,
`TrayItem.qml`, `Power.qml`, `status/BluetoothStatus.qml`,
`workspaces/{Workspace,Workspaces,ActiveIndicator,SpecialWorkspaces}.qml`,
`components/StyledAnim.qml`, `components/effects/Mask.qml`,
`services/{Screens,Time}.qml`.
Причины: `root.Config` / `root.Tokens` → контекстные синглтоны; типы
`HyprlandMonitor`/`HyprlandToplevel`/`SystemTrayItem` → `var`
(в Windows-адаптере нет Hyprland-типов); `Tokens.anim.durations.suppressed`
(настройка «меньше движения») не портирована — условие убрано; `travelArea`
заменён на `stableField` для не-жидкого индикатора.

**Адаптеры (переписаны под Windows, API сохранён):**
`services/{Audio,Colours,Hypr,Nmcli,Notifs,ShellState,Tiling,WorkspaceIcons}.qml`,
`utils/{Icons,SysInfo}.qml`, `components/{GoopSurface}.qml`,
`components/effects/ColouredIcon.qml`.

**Заглушки (честно пустые, скрытые):**
`modules/bar/components/Tasks.qml` (0 групп, `visible: false`),
`modules/bar/components/VpnToggle.qml` (нулевой размер),
`modules/bar/popouts/Wrapper.qml` (bookkeeping без визуала).

**Не портировано (P2):** `modules/bar/popouts/*` — `Content.qml`,
`AudioPopout`, `Battery`, `Bluetooth`, `Network`, `NotificationQuickActions`,
`VpnQuickActions`, `LockStatus`, `KbLayout`, `TrayMenu`, `TaskPreview`,
`WorkspaceWindows`, `WirelessPassword`, `ClipWrapper`, `PopoutState`.

### A.3 Дефекты, найденные аудитом

1. **У панели не было фона.** `PanelWindow` создавался с `color: "transparent"`,
   а оригинал рисует полосу бара как верхнюю часть desktop-рамки цветом
   `Colours.tPalette.m3surface`. В результате полоса «висела» на рабочем столе:
   просвечивали обои и чужие окна, hover-эффекты читались плохо.
2. **Отсутствовала обвязка указателя из `Interactions.qml`.** Не было
   `WheelHandler` (прокрутка воркспейсов), `HoverHandler` и таймера ухода
   курсора; `host.hovered` был жёстко `false`.
3. **Кнопка power была мёртвой.** Оригинал переключает
   `screenState.session`, а drawer сессии в P1 отсутствует; выйти из прототипа
   было невозможно.
4. **Отладочный лог в `Tasks.qml`** — `console.log("[Tasks stub] loaded")`.
5. **`Config.bar.border` не имел `rounding` и `smoothing`**, хотя upstream QML
   их читает (`borderconfig.hpp`: 25 и 20).
6. **qmllint: затенение id.** `id: popouts` перекрывал property `popouts`
   у `BarWrapper` — переименовано в `popoutsHost`.
7. **`PanelSurface.qml` после правок получил BOM и смешанные переводы строк** —
   нормализовано (UTF-8 без BOM, LF), как в остальных QML порта.

Отдельно проверялась и **не подтвердилась** ранняя жалоба на «чужие
taskbar-кнопки» после клика по воркспейсу: три независимых прогона (клик по
воркспейсу, колесо, hover) дают корректную полосу; артефакт не воспроизведён.

### A.4 Ограничения, зафиксированные как ограничения (не дефекты)

- **Попауты/drawers** — P2 (см. «Статус и границы»).
- **`GoopSurface`** заменён на no-op адаптер с `goopy: false`: жидкий
  «goop»-рендерер — опциональный пресет upstream, по умолчанию выключен;
  оригинальный `ActiveIndicator` в этом режиме рисует обычную капсулу.
- **Audio** — статичные audible/unmuted (WASAPI не подключён);
  **Nmcli** — только факт наличия сети (WinINet), SSID фиктивный;
  **Notifs** — пустой список; **Bluetooth/tray** — пустые адаптеры;
  **Battery/LockStatus** — реальные Win32-данные.
- **Воркспейсы** — локальное UI-состояние (`focusWorkspace`/`stepWorkspace`),
  реальные окна Windows не перемещаются; `ActiveWindow` показывает
  foreground-окно только на воркспейсе 1, на остальных — «Рабочий стол».
- **Иконки приложений** — `Icons.qml` отдаёт Material Symbols, а не иконки
  из desktop-файлов; в воркспейсах это общий fallback.
- **10 воркспейсов** (`Hypr.workspaceCount = 10`, совпадает с
  `Config.bar.workspaces.shown`) — upstream в showcase использует 5 из
  своего Hyprland-конфига.
- **Логотип/часы/колокол/ActiveWindow** кликабельны, но обработчики ведут в
  отсутствующие drawers, поэтому визуально это no-op (проверено, см. C.4).

---

## B. Исправления

| Файл | Изменение | Зачем |
|---|---|---|
| `windows/qml/panels/PanelSurface.qml` | Полоса фона `Rectangle { color: Colours.tPalette.m3surface }` | Восстановить поверхность бара upstream (A.3.1) |
| `windows/qml/panels/PanelSurface.qml` | `HoverHandler` (`host.hovered`, `barWrapper.isHovered`), `WheelHandler` → `barWrapper.handleWheel(event.x, event.angleDelta)`, `Timer` 160 мс на уход курсора → `barWrapper.isHovered=false; popoutsHost.close()` | Перенести bar-часть `Interactions.qml` без popout-зависимостей |
| `windows/qml/panels/PanelSurface.qml` | `Connections { target: ShellState; onExitRequested: root.requestClose() }` | Штатный выход из приложения по power |
| `windows/qml/panels/PanelSurface.qml` | `id: popouts` → `popoutsHost` | Убрать затенение property (A.3.6) |
| `windows/qml-imports/qs/services/ShellState.qml` | `signal exitRequested()` + `requestExit()` | Мост power → выход, без drawer сессии |
| `windows/qml-imports/qs/modules/bar/components/Power.qml` | `onClicked: ShellState.requestExit()` вместо `screenState.session = !…` | Убрать мёртвую кнопку (A.3.3) |
| `windows/qml-imports/qs/modules/bar/components/Tasks.qml` | Удалён `console.log("[Tasks stub] loaded")` | Чистота runtime-лога (A.3.4) |
| `windows/qml-imports/Hyprstack/Config/Config.qml` | `border.rounding: 25`, `border.smoothing: 20` | Соответствие `borderconfig.hpp` (A.3.5) |

`PanelSurface.qml` остаётся только хостом: ни одного собственного цвета,
размера, анимации или текста; вся полоса — оригинальные `BarWrapper`/`Bar` и
их компоненты. Обвязка указателя повторяет bar-ветку `Interactions.qml`
(включая 160 мс grace-таймер) и не вмешивается в дочерние `MouseArea`/
`StateLayer` — обработчики пассивные.

`windows/CMakeLists.txt` и `windows/app/Application.cpp` (уже были в рабочем
дереве) подключают QML-модули `Quickshell`, `Hyprstack.Components`, `M3Shapes`
и пути импорта `qml-imports` + `build/qml`.

Собственная панель P1.2 (`windows/qml/bar/`, `windows/qml/theme/`) больше не
подключается: `PanelSurface.qml` собирает оригинальный `BarWrapper`/`Bar`.
Файлы оставлены в дереве как история P1.2 и помечены в документации
(`P1_PANEL.md`, `P1_TEST_REPORT.md`, `P1_VISUAL_*.md`, `P1.2_*.md`) как
устаревшие для полосы бара.

---

## C. Проверка

### C.1 Сборка

```
cmd /c windows\build\build.cmd
ninja: no work to do
```

Предыдущий полный проход — `[1/9] … [9/9] Linking CXX executable bin\Hyprora.exe`
без ошибок и предупреждений. Runtime-импорты (`qml-imports`) читаются из
исходного дерева, поэтому правки QML не требуют пересборки; C++/CMake
пересобираются.

### C.2 Запуск

`C:\Qt\6.12.1\msvc2022_64\bin\Hyprora.exe`; полный лог — `run-log.txt`
(30 строк): пути импорта, `PanelManager screens=1 panels=1`,
`PanelWindow requested=(0,0 1920x60) actual=(0,0 1920x60)`, `ready`,
**ни одного WARN/CRIT/FATAL**, корректный shutdown по power.

### C.3 Геометрия

Экран 1920x1080, `availableGeometry (0,0 1920x1032)`, dpr 1.00.
Панель: `(0,0 1920x60)`, `topmost=true tool=true noactivate=true
reserveWorkArea=false`. В stacking-режиме: `(0,992 1920x40)`.

### C.4 Поведение (доказательства в `windows/docs/evidence/p1-bar/`)

| Проверка | Результат |
|---|---|
| `bar-default-1920x60.png` | Базовая полоса: логотип, капсула воркспейсов, ActiveWindow по центру, часы, статус (RU/звук/микрофон/сеть/BT/батарея), колокол, power |
| `bar-hover-power-1920x60.png` | Hover power: diff 827 px строго в x=1872..1903 (StateLayer 32×32) |
| `bar-workspace-5-1920x60.png` | Клик по воркспейсу 5: diff 7989 px, индикатор переехал; ActiveWindow → «Рабочий стол» (реальные окна только на ws1) |
| `bar-wheel-next-1920x60.png` | Колесо: diff 1712 px строго в x=217..284, воркспейс 5 → 6; колесо назад 6 → 5 |
| `bar-stacking-bottom-1920x40.png` | Временный override `Hypr.stacking` → панель `(0,992 1920x40)`, воркспейсы и ActiveWindow скрыты, как в upstream `Bar.qml` |
| logo/clock/bell/ActiveWindow клики | diff = 0 пикселей, приложение живо, WARN/CRIT нет — обработчики ведут в отсутствующие drawers (зафиксировано, не имитируется) |
| Power клик | `PanelManager shutdown → destroying panel`, процесс завершился < 1.5 c, `HasExited=True` |
| Hover часов | diff = 0 — у upstream `Clock.qml` нет hover-эффекта; поведение сохранено, а не выдумано |

Сверка с `upstream-showcase-bar-1920x84.png` (кадр 60 из
`reference/github-hyprstack-shell/docs/media/showcase.gif`): порядок и
пропорции элементов совпадают; отличия — число воркспейсов (10 против 5 в
демо-конфиге) и иконки окон (fallback вместо desktop-иконок).

Полноэкранные снимки рабочего стола в доказательства не добавлялись:
только кропы полосы. Старые `bar-desktop.png` и `bar-1920x60.png` удалены как
устаревшие/не соответствующие политике кропа.

### C.5 Воспроизведение

```
cmd /c C:\...\hyprora-windows\windows\build\build.cmd
$env:PATH="C:\Qt\6.12.1\msvc2022_64\bin;$env:PATH"
C:\...\hyprora-windows\windows\build\bin\Hyprora.exe
```

Лог: `%LOCALAPPDATA%\Hyprora\logs\prototype.log`.
Кроп доказательств: `CopyFromScreen(0,0, 1920x60)` (stacking —
`CopyFromScreen(0,992, 1920x40)`).

---

## D. Git

Ветка `windows-port`, `main` не изменялся.

Состав коммита:
- QML-порт: `windows/qml-imports/` (96 файлов), хост `PanelSurface.qml`;
- Windows-совместимость: `windows/platform/hyprstack/`, `windows/third_party/m3shapes/`;
- сборка/рантайм: `windows/CMakeLists.txt`, `windows/app/Application.cpp`;
- доказательства: `windows/docs/evidence/p1-bar/` (`*.png`, `run-log.txt`,
  `verification.txt`);
- этот отчёт.

В коммит **не входят** временные `windows/build/build.cmd`,
`windows/build/capture.ps1` и скрипты прогонов из `%TEMP%`;
`windows/build/` целиком остаётся вне git.

Коммит с кодом, доказательствами и отчётом:

```
0040eb39e8ef1cd59ee094dc312294331b560ab5  feat(windows): wire the original
                                          Hyprstack bar strip on Windows
```

`main` не изменялся; ветка `windows-port` — `main` + P1-коммиты.
Этот абзац с SHA добавлен отдельным docs-коммитом поверх `0040eb3`.
