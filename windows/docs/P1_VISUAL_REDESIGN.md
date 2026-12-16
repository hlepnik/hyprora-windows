# Hyprora Windows — визуальный редизайн P1

> **Исторический документ.** Собственный дизайн панели заменён оригинальным
> QML Hyprstack. Актуально: [`P1_BAR_PORT_REPORT.md`](P1_BAR_PORT_REPORT.md).

**Дата:** 15.12.2026  
**Ветка:** `windows-port`  
**Область:** визуальный слой P1-панели (`windows/qml/`, встраивание шрифтов, подключение шрифтов в `Application`). Геометрия `PanelWindow` / `PanelManager`, Win32-стили и границы безопасности P1 не менялись.  
**Аудит и план:** [`P1_VISUAL_AUDIT.md`](P1_VISUAL_AUDIT.md).

---

## 1. Цель и результат

Нужно было убрать ощущение «обычной тёмной полосы Qt» и сделать панель визуальным продолжением Hyprstack Shell, не добавляя неработающих элементов.

Результат: окно остаётся ровно `1920×40` при 100 % DPI и прозрачно; внутри него плавает скруглённая капсула Hyprstack с мягкой тенью, палитрой Kanagawa Wave, фирменным знаком, Google Sans Flex и Material Symbols Rounded. Панель собрана из трёх «островов»:

- **слева** — знак Hyprstack, слово «Hyprora» и чип «Windows»;
- **в центре** — чип `desktop_windows` + «Desktop» в `primary` (визуальный аналог fallback-состояния `ActiveWindow.qml`; это не кнопка и не имитация трекинга окна);
- **справа** — реальный режим P1 «Overlay» в `secondary` и единственная интерактивная кнопка — питание/выход в `error`.

При наведении на кнопку выхода правая пилюля плавно показывает подсказку «Exit Hyprora» и мягко подсвечивает рамку; клик по фону панели ничего не делает и не меняет foreground.

### «До» и «после»

| До | После |
| --- | --- |
| <img src="evidence/p1/p1-panel-100.png" width="720" alt="До редизайна"> | <img src="evidence/p1-redesign/p1-panel-100.png" width="720" alt="После редизайна"> |

Сравнение полос «до/после» и увеличенный фрагмент после редизайна:

- [`evidence/p1-redesign/before-after-panel.png`](evidence/p1-redesign/before-after-panel.png)
- [`evidence/p1-redesign/p1-panel-detail-2x.png`](evidence/p1-redesign/p1-panel-detail-2x.png)
- [`evidence/p1-redesign/p1-panel-with-foreground-window.png`](evidence/p1-redesign/p1-panel-with-foreground-window.png) — панель поверх рабочего стола и тестового foreground-окна.

---

## 2. Использованные материалы Hyprstack

| Материал | Что взято |
| --- | --- |
| `docs/media/showcase.gif`, `panel-tools.gif`, `dashboard.gif`, `customization.gif`, `overview.gif`, `app-colours.gif` | Композиция «знак — центр — статус/питание», тёмная нейтральная капсула, пилюли групп, цветовые роли, характер скруглений и отступов; кадры и увеличенные фрагменты панели разбирались локально |
| `shell/modules/bar/Bar.qml`, `BarWrapper.qml`, `components/GroupBackground.qml`, `OsIcon.qml`, `Clock.qml`, `Tasks.qml`, `ActiveWindow.qml`, `StatusIcons.qml`, `Power.qml` | Архитектура панели, размеры 40 DIP, пилюли `surfaceContainer`, активный элемент `primary`, иконка питания `power_settings_new` в `error`, fallback `desktop_windows` + «Desktop» |
| `shell/components/Logo.qml` | Точные path data знака Hyprstack (три `PathSvg`), перенесены без изменений в `HyprLogo.qml` |
| `shell/components/StateLayer.qml`, `MaterialIcon.qml`, `StyledText.qml`, `StyledRect.qml`, `Anim.qml`, `CAnim.qml` | State layer 0.08 + ripple, `NativeRendering` для иконочного шрифта, `QtRendering` для текста, длительности и кривые M3 Expressive |
| `shell/assets/schemes/kanagawa/wave/dark.txt` | Палитра Kanagawa Wave (M3-роли `surface*`, `primary`, `secondary`, `tertiary`, `error`, `outlineVariant`) |
| `shell/plugin/src/Hyprstack/Config/tokens.hpp`, `appearanceconfig.hpp` | Радиусы, отступы, размеры шрифтов/иконок, motion-токены |
| `shell/assets/google-sans-flex/…ttf` (+ `LICENSE`), `shell/assets/material-symbols/MaterialSymbolsRounded.ttf` (+ `LICENSE`) | UI-шрифт и иконочный шрифт; встроены в ресурсы `Hyprora.exe` |

Подробный разбор и таблица соответствия токенов — в [`P1_VISUAL_AUDIT.md`](P1_VISUAL_AUDIT.md).

---

## 3. Созданные QML-компоненты

| Файл | Назначение |
| --- | --- |
| `qml/theme/Theme.qml` (singleton) | Палитра Kanagawa Wave, радиусы 4/8/12/16, отступы 4/8/12/16, метрики панели (40/32/26/30), длительности и `BezierSpline`-кривые M3 Expressive, имена шрифтов, helpers `alpha()` |
| `qml/components/HyprSurface.qml` | Скруглённая M3-поверхность с 1 px рамкой `outlineVariant` и тонким верхним бликом; используется для внешней капсулы и пилюль групп |
| `qml/components/HyprText.qml` | Google Sans Flex с вариативными осями `opsz`/`wght`/`ROND`, `Text.QtRendering`, PlainText |
| `qml/components/HyprIcon.qml` | Material Symbols Rounded с `FILL`/`GRAD`/`opsz`/`wght`, `Text.NativeRendering` |
| `qml/components/HyprLogo.qml` | Порт `shell/components/Logo.qml` на `QtQuick.Shapes` с параметрами размера и цветов |
| `qml/components/HyprStateLayer.qml` | Hover 0.08 / press 0.12, плавные переходы, радиальный ripple с гарантированным затуханием (даже при раннем отпускании) |
| `qml/components/HyprIconButton.qml` | Круглая иконочная кнопка: state layer, иконка, hover-цвет, press-масштаб 0.9, `Accessible.role/name` |
| `qml/components/HyprChip.qml` | Компактный чип «иконка + текст» на тональной подложке (Windows / Desktop) |
| `qml/panels/PanelSurface.qml` | Композиция панели: прозрачный `PanelWindow`, тень `MultiEffect`, внешняя капсула, три группы, кнопка выхода; сохранены `heightLogical: 40` и `root.requestClose()` |

Дополнительно изменены:

- `windows/CMakeLists.txt` — регистрация QML-файлов, `QT_QML_SINGLETON_TYPE` для `Theme.qml`, встраивание двух upstream-шрифтов в ресурсы `:/fonts/` (только чтение исходных файлов);
- `windows/app/Application.cpp` — `QFontDatabase::addApplicationFont` для `:/fonts/GoogleSansFlex.ttf` и `:/fonts/MaterialSymbolsRounded.ttf` с информативным логом о загруженных семействах;
- `windows/THIRD_PARTY.md` — лицензии Google Sans Flex (OFL-1.1), Material Symbols Rounded (Apache-2.0) и path data знака (GPL-3.0-or-later).

---

## 4. Визуальные решения

### 4.1. Композиция и глубина

- Внешняя капсула: `x=8`, `y=4`, ширина `width−16`, высота 32, радиус 16, `surfaceContainerLow` с alpha 0.97, рамка `outlineVariant` alpha 0.42, верхний блик `onSurface` alpha 0.07.
- Мягкая тень: тёмная капсула, размытая `MultiEffect` (`blur=true`, `blur=0.55`, `blurMax=8`) в пределах тех же 40 DIP; второго окна нет.
- Группы: три отдельных пилюли высотой 26 с радиусом full на `surfaceContainer`, с тонкой рамкой `onSurface` alpha 0.05. Это повторяет `GroupBackground.qml` и не превращает панель в сплошной прямоугольник.
- Скруглённые края и прозрачность проверены на реальном рабочем столе: за панелью видны обои/окна, окно остаётся `(0,0 1920x40)`.

### 4.2. Палитра

Роли Kanagawa Wave: `surfaceLow #1a1a22`, `surfaceContainer #2a2a37`, `outlineVariant #54546d`, `primary #7e9cd8`, `secondary #957fb8`, `tertiary #68ad99`, `error #e46876`, текст `#dcd7ba`. Градиентов, свечения и декоративных полос нет.

### 4.3. Типографика и иконки

- Google Sans Flex: «Hyprora» 14 px / 600, «Desktop» 13 px / 500 с letterSpacing 1.3, «Overlay» 11 px / 600, чип «Windows» 11 px / 600.
- Material Symbols Rounded: логотип-плитки, `desktop_windows` 15 px, `layers` 14 px, `power_settings_new` 18 px.
- Текст — `QtRendering` (distance field), иконки — `NativeRendering`; на снимках 2× и 6× глифы и буквы остаются чёткими, без обрезания и «мыла».
- Шрифты загружаются один раз до создания `QQmlEngine`; в логе: `font loaded resource=:/fonts/GoogleSansFlex.ttf expected=Google Sans Flex match=true` и аналогичная строка для Material Symbols Rounded.

### 4.4. Состояния и анимации

| Событие | Реализация |
| --- | --- |
| Hover кнопки выхода | state layer 0→0.08 за 200 ms, `expressiveDefaultEffects`; иконка светлеет |
| Press | state layer 0.12, иконка сжимается до 0.9 (`expressiveFastSpatial`), ripple |
| Ripple | расширение 600 ms (`standard`) + затухание 300 ms (`expressiveSlowEffects`); анимация всегда доигрывается и не застревает |
| Подсказка выхода | crossfade «Overlay» → «Exit Hyprora» и подсветка пилюли за 150–200 ms |
| Hover фона | отсутствует (фон не интерактивен) |

---

## 5. Честность интерфейса

Реально работает:

- запуск/остановка панели, single-instance, overlay без резервирования рабочей области;
- корректная геометрия 1920×40 и DPI awareness;
- наведение и нажатие на кнопку выхода, штатный выход с кодом 0;
- клик по фону панели не меняет foreground и не завершает приложение;
- загрузка и отрисовка встроенных шрифтов.

Не реализовано и **не показано как работающее**:

- часы/дата, рабочие столы, задачи/активное окно, трей, батарея/Wi-Fi/звук, уведомления;
- лаунчер, настройки, темы, дашборд, попут-окна;
- AppBar, резервирование рабочей области, системный blur/acrylic, скрытие панели задач или управление Explorer;
- глобальные хуки/горячие клавиши, watchdog, права администратора.

«Desktop» в центре — статическая неинтерактивная подпись, визуальный fallback в духе `ActiveWindow.qml`; она не выдаёт себя за отслеживание активного окна. «Overlay» справа — честное описание режима P1.

---

## 6. Сборка и проверки

Стенд тот же, что в P1: Windows 11 Enterprise 10.0.26200 x64, один дисплей 1920×1080 @ 100 % (DPI 96), MSVC 2022 v143, Qt 6.12.1 `msvc2022_64`, обычный пользователь (не администратор), `QT_SCALE_FACTOR*` не заданы.

### 6.1. Сборка

`vcvars64.bat` → `cmake --preset windows-x64-release` → `cmake --build --preset windows-x64-release`: **успешно**, `Hyprora.exe` собран (19 166 720 байт, шрифты внутри ресурсов), `test_panelwindow.exe` — 65 024 байта.

### 6.2. Unit-тесты

`test_panelwindow` (Qt Test, 6 тестовых методов, включая `initTestCase`/`cleanupTestCase`):

```text
Totals: 8 passed, 0 failed, 0 skipped, 0 blacklisted, 9ms
```

Полный вывод: [`evidence/p1-redesign/test_panelwindow-output.txt`](evidence/p1-redesign/test_panelwindow-output.txt). Поведение `PanelWindow` не менялось.

### 6.3. Приёмочный прогон на рабочем столе

`tests/manual/p1_acceptance.ps1` на финальной сборке: **22 PASS, 0 FAIL**, 1 NOT RUN (Ctrl+Alt+Del/Win+L — ручная проверка); сценарии 150 % DPI, второго монитора, mixed-DPI и hot-plug на стенде с одним дисплеем не автоматизированы и остаются непроверенными.

Ключевые результаты:

- ровно одно видимое окно панели, `GetWindowRect=(0,0 1920x40)`;
- стили `tool=True topmost=True noactivate=True appWindow=False caption=False thickFrame=False popup=True`;
- `GetDpiForWindow=96`, `PER_MONITOR_AWARE_V2`, `perMonitorV2=true`, `reserveWorkArea=false`;
- клик по фону `(600,20)` не меняет foreground, панель жива, геометрия не изменилась;
- клик по кнопке выхода `(1898,20)` завершает Hyprora с кодом 0, foreground сохраняется;
- второй запуск завершается с кодом 0, первый продолжает работать;
- `Win`, `Win+D`, `Alt+Tab`, `Ctrl+Shift+Esc` работают, панель остаётся topmost; `taskkill /F` не оставляет мусора, повторный запуск успешен;
- в новом участке лога нет `FATAL`/`CRIT`; 4 чистых выхода с кодом 0; шрифты загружены.

Доказательства: [`evidence/p1-redesign/p1-acceptance-output.txt`](evidence/p1-redesign/p1-acceptance-output.txt), [`p1-run-log.txt`](evidence/p1-redesign/p1-run-log.txt), скриншоты [`p1-panel-100.png`](evidence/p1-redesign/p1-panel-100.png), [`p1-panel-with-foreground-window.png`](evidence/p1-redesign/p1-panel-with-foreground-window.png), [`p1-alt-tab-switcher.png`](evidence/p1-redesign/p1-alt-tab-switcher.png).

### 6.4. Проверка исходников

- `qmllint -M -I build Hyprora.Ui` завершается с кодом 0; единственное предупреждение — известное ограничение tooling для корневого QML-типа `PanelSurface`, наследующего C++ `PanelWindow`/`QQuickWindow` (`unresolved-type`). Ошибок синтаксиса нет; вывод: [`evidence/p1-redesign/qmllint-output.txt`](evidence/p1-redesign/qmllint-output.txt).
- Повторный скан `app/`, `core/`, `platform/`, `qml/`, `resources/` по шаблону P1 находит только ожидаемые `SetWindowLongPtrW`/`SetWindowPos` в `platform/windows/WindowStyle.cpp` (стили собственного HWND); запрещённых API не добавлено: [`evidence/p1-redesign/forbidden-api-scan.txt`](evidence/p1-redesign/forbidden-api-scan.txt).

---

## 7. Известные ограничения

1. Прозрачность нужна только для скруглений/тени; контраст капсулы зависит от обоев или окна под панелью. Это не системный blur/acrylic.
2. Сборка `windows/` теперь требует наличия `shell/assets/google-sans-flex` и `shell/assets/material-symbols`; файлы только читаются и не изменяются.
3. Панель остаётся overlay-режимом: рабочая область не резервируется, maximized-окна по-прежнему уходят под верхние 40 DIP.
4. 150 % DPI, второй монитор, mixed-DPI и hot-plug не проверены: на стенде один дисплей 1920×1080 @ 100 %; Ctrl+Alt+Del/Win+L — **NOT RUN** (ручная проверка); панель задач сверху не проверялась.
5. Часы, задачи, трей, статусы, лаунчер, настройки и темы остаются задачами P2/P3+ и в интерфейсе не имитируются.

---

## 8. Изменённые файлы

Новые:

- `windows/docs/P1_VISUAL_AUDIT.md`, `windows/docs/P1_VISUAL_REDESIGN.md`;
- `windows/qml/theme/Theme.qml`;
- `windows/qml/components/HyprSurface.qml`, `HyprText.qml`, `HyprIcon.qml`, `HyprLogo.qml`, `HyprStateLayer.qml`, `HyprIconButton.qml`, `HyprChip.qml`;
- `windows/docs/evidence/p1-redesign/*` (скриншоты, «до/после», acceptance-лог, unit-тест, qmllint, скан API).

Изменены:

- `windows/qml/panels/PanelSurface.qml` — полностью переработан визуальный слой;
- `windows/CMakeLists.txt` — QML-файлы, singleton, встраивание шрифтов;
- `windows/app/Application.cpp` — регистрация встроенных шрифтов;
- `windows/THIRD_PARTY.md`, `windows/README.md`, `windows/docs/P1_PANEL.md`, `windows/docs/P1_TEST_REPORT.md` — документация и лицензии.
