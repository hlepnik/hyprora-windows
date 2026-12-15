# Зависимости Qt и инструментов для Windows-порта Hyprora

**Дата:** 15.12.2026  
**Статус:** анализ зависимостей; Qt не устанавливался, сборка не выполнялась, файлы проекта не создавались.  
**База:** upstream v1.6.0 в корне репозитория (коммит `260752a75b12922dd301b03804ac03502ccbdd3e`); архитектура — `windows/ARCHITECTURE.md` (вариант B рабочего анализа); границы прототипа — `PROTOTYPE_PLAN.md`.  
**Обозначения:** Ф — факт, П — предположение/оценка, Р — рекомендация.  
**Связанные документы:** `WINDOWS_ARCHITECTURE.md`, `DEVELOPMENT_ROADMAP.md`, `RISKS_AND_LIMITATIONS.md`, `WINDOWS_COMPATIBILITY.md`, `ANALYSIS_REPORT.md` — рабочие аналитические материалы, не входящие в репозиторий; ссылки на них носят справочный характер. Архитектура, границы и ограничения безопасности порта в репозитории зафиксированы в `windows/ARCHITECTURE.md` и `windows/README.md`.

---

## 1. Краткий вывод

1. **Для минимального прототипа P0–P4 (Р)** для первой проверки рекомендуется Qt 6.12.x с kit `msvc2022_64`, пока Windows 10 остаётся целевой системой и компонентами **Core, Gui, Qml, Quick, Test**. Дополнительные Qt-модули `QuickControls2`, `Network`, `Sql`, `ShaderTools`, `Concurrent`, `Svg`, `ImageFormats` понадобятся на последующих этапах, а не для первого вертикального среза.
2. **Qt в системе не установлен (Ф, 15.12.2026).** `qmake`, `qtpaths`, `windeployqt` отсутствуют; каталоги `C:\Qt`, `C:\Program Files\Qt`, `%USERPROFILE%\Qt` не найдены. Установка на этом этапе запрещена, поэтому все команды сборки и проверки Qt ниже — **целевые, не выполненные**.
3. **Компилятор и Windows SDK уже есть (Ф):** Visual Studio Build Tools 2022 `17.14.45`, MSVC `14.44.35207`, CMake `3.31.6-msvc6`, Ninja `1.12.1`, Windows SDK `10.0.26100.0`. Они не прописаны в `PATH` и доступны через `vcvars64.bat` / Developer Command Prompt.
4. **Зависимости upstream непригодны для Windows без изменений (Ф):** корневая сборка `shell/plugin/CMakeLists.txt` требует `DBus`, `PkgConfig`, `libqalculate`, `Qt6::QuickPrivate`; опционально — PipeWire, Aubio, Cava, `sensorslib`, `LayerShellQt`; шейдеры собираются с `NOHLSL NOMSL`. В прототипе эти зависимости не используются (Р).
5. **Версия Qt:** upstream требует **Qt ≥ 6.9** (Ф: `qt_standard_project_setup(REQUIRES 6.9)` в upstream). Но поскольку Windows 10 остаётся целевой системой, для первого прототипа рекомендуется проверить **Qt 6.12.x**: официальная матрица Qt 6.12 перечисляет Windows 10 (1809+) и Windows 11 с MSVC 2022 и прямо указывает, что Qt 6.12 — последняя версия с поддержкой Windows 10. Конкретный patch-релиз и контрольную сумму/источник зафиксировать в `windows/docs/toolchain.md` и `CMakePresets.json` на P0.

---

## 2. Фактическое состояние среды (15.12.2026)

### 2.1. Операционная система и компилятор

| Компонент | Факт | Пригодность для прототипа |
|---|---|---|
| ОС | Windows 11 Enterprise, версия `10.0.26200`, x64 (Ф) | Основная целевая платформа; Windows 10 22H2 x64 не проверялась |
| Visual Studio Build Tools 2022 | `C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools`, версия `17.14.45` (Ф) | Есть; использовать x64-инструменты через `vcvars64.bat` |
| MSVC | `14.44.35207`, toolset v143 (Ф) | Семейство MSVC 2022 поддерживается Qt 6.12; совместимость точного toolset `14.44.35207` с выбранным Qt kit подтвердить smoke-сборкой P0 |
| CMake | `3.31.6-msvc6` внутри Build Tools (Ф) | Выше предварительного требования проекта 3.24; проверить на configure-этапе P0 |
| Ninja | `1.12.1` внутри Build Tools (Ф) | Пригоден как генератор; альтернатива — Visual Studio-генератор |
| `vcvars64.bat` | Присутствует в Build Tools (Ф) | Точка входа для сборки из обычной консоли |
| Windows SDK | Include `10.0.26100.0` (Ф) | Достаточно для Win32; `um\shellapi.h` и `winrt\Windows.Foundation.h` присутствуют |
| `um\appbar.h` | Отсутствует (Ф) | Отдельный заголовок не нужен: AppBar API (`SHAppBarMessage`, `APPBARDATA`) объявлен в `shellapi.h` |
| `PATH` | Нет `cmake`, `ninja`, `cl`, `msbuild`, `qmake`, `qtpaths`, `windeployqt`, `go` (Ф) | Не является блокером: инструменты вызываются после `vcvars64.bat` или по полному пути |
| Git / Python | Git `C:\Program Files\Git\cmd\git.exe`; Python 3.12 (Ф) | В сборочном процессе и рантайме прототипа не требуются; Python может понадобиться только для альтернативного установщика Qt (`aqtinstall`) и не входит в поставку |

### 2.2. Qt

- **Qt отсутствует (Ф):** нет `C:\Qt`, `C:\Program Files\Qt`, `%USERPROFILE%\Qt`; `qmake`, `qtpaths`, `windeployqt` не найдены в `PATH`.
- **Версия Qt в проекте пока не зафиксирована (Ф).** Для совместной поддержки Windows 10 и 11 первым кандидатом является Qt 6.12.x: [официальная матрица Qt 6.12](https://doc.qt.io/qt-6.12/windows.html) указывает Windows 10 (1809+) и Windows 11 для x86_64/MSVC 2022 и называет Qt 6.12 последней версией с поддержкой Windows 10.
- **Сборка и запуск Qt-приложения не выполнялись (Ф).** Все оценки совместимости с Qt 6.9+/MSVC ниже — предположения (П), основанные на документации и исходниках, а не на результате компиляции.

### 2.3. Официальные страницы Qt, использованные для проверки

Проверены по официальной документации Qt 15.12.2026 (Ф):

| Страница | Что подтверждено |
|---|---|
| [Qt for Windows 6.12](https://doc.qt.io/qt-6.12/windows.html) | Поддерживаются Windows 10 (1809+) и Windows 11 x86_64 с MSVC 2022; Qt 6.12 — последняя версия с поддержкой Windows 10 |
| [Qt Supported Platforms 6.12](https://doc.qt.io/qt-6.12/supported-platforms.html) | Общая матрица поддерживаемых платформ и компиляторов |
| [qt_add_qml_module](https://doc.qt.io/qt-6/qt-add-qml-module.html) | Назначение и базовое использование `qt_add_qml_module`; для CMake-модуля нужен `find_package(Qt6 REQUIRED COMPONENTS Qml)` |
| [qt_add_shaders](https://doc.qt.io/qt-6/qt-add-shaders.html) | Для `qt_add_shaders` требуется компонент `ShaderTools`; назначение — сборка шейдеров в QSB |
| [QSaveFile](https://doc.qt.io/qt-6/qsavefile.html) | `QSaveFile` пишет во временный файл и заменяет целевой при `commit()` |
| [QLockFile](https://doc.qt.io/qt-6/qlockfile.html) | `QLockFile` — блокировка между процессами через файл, входит в Qt Core |
| [QQuickWindow](https://doc.qt.io/qt-6/qquickwindow.html) | `QQuickWindow` — окно для Qt Quick; базовые свойства окна и экрана |
| [High-DPI](https://doc.qt.io/qt-6/highdpi.html) | Поддержка High-DPI в Qt; масштабирование и работа с экранами |
| [Qt Releases](https://doc.qt.io/qt-6/qt-releases.html) | Список выпусков Qt; конкретный patch-релиз нужно сверить при фиксации тулчейна |

**Ограничение:** официальная матрица подтверждает семейство MSVC 2022, но не гарантирует конкретно установленную комбинацию patch-релиза Qt и MSVC `14.44.35207`. Её необходимо подтвердить реальной smoke-сборкой на P0; до этого совместимость точной комбинации считается предположением.

---

## 3. Версия Qt и политика фиксации

| Параметр | Решение (Р) | Обоснование |
|---|---|---|
| Минимальная версия | Qt 6.9 | upstream требует `REQUIRES 6.9`; ранее 6.9 часть QML/C++ API upstream может отсутствовать (Ф по CMake upstream, П по конкретным API) |
| Рекомендуемая версия для первой проверки | Последний доступный стабильный patch-релиз Qt 6.12.x с MSVC 2022 x64 kit | Официальная матрица Qt 6.12 включает Windows 10 (1809+) и Windows 11; Qt 6.12 — последняя версия с поддержкой Windows 10. Конкретный patch и точный MSVC kit зафиксировать после smoke-сборки |
| Kit | `msvc2022_64` (MSVC 2022 x64, release CRT по умолчанию) | Совпадает с установленными Build Tools v143 / MSVC 14.44 (Ф); MinGW и clang-cl в прототипе не используются |
| Язык | C++20 | Кандидат, указанный в `windows/ARCHITECTURE.md`; подтвердить при P0 |
| Способ фиксации | `windows/docs/toolchain.md` + `CMakePresets.json` + вывод версии Qt в лог при старте | Воспроизводимость и диагностика |
| Обновление версии | Только осознанным изменением с повторной сборкой и прогоном AC | Исключить «тихое» обновление Qt, ломающее QML-модули |
| Компилятор | MSVC v143 (14.44 на текущей машине) | ABI Qt DLL и приложения должен совпадать; смешивать kit разных версий MSVC нельзя |

**Проверяемые предпосылки (П):**

- Qt 6.12.x `msvc2022_64` соберётся с установленным MSVC 14.44 и Windows SDK 10.0.26100.0 без дополнительных патчей.
- Qt Quick на Windows по умолчанию использует Direct3D 11 согласно [официальной документации Qt](https://doc.qt.io/qt-6/windows-graphics.html); фактический backend и поведение конкретного GPU/драйвера всё равно проверить на P0.
- CMake 3.31.6 и Ninja 1.12.1 совместимы с `qt_add_qml_module` выбранного Qt; проверяется на P0.

---

## 4. Qt-модули по уровням

### 4.1. Минимальный прототип P0–P4

Состав согласован с `PROTOTYPE_PLAN.md` (раздел 5.1) и `PROJECT_STRUCTURE.md` (раздел 3).

| Qt-компонент | CMake-цель | Зачем в прототипе | Где используется | Обязателен |
|---|---|---|---|---|
| Qt Core | `Qt6::Core` | `QGuiApplication`/`QCoreApplication`, `QObject`, `QTimer`, `QSaveFile`, `QLockFile`, `QStandardPaths`, `QJsonDocument`, `QFile`, `QDir`, лог; single-instance — именованный мьютекс Win32 или эквивалентная Qt-обвязка | Всё приложение | Да |
| Qt Gui | `Qt6::Gui` | `QGuiApplication`, `QScreen`, `QWindow`, шрифты, геометрия в DIP, RHI-окно | `PanelWindow`, `PanelManager`, `Application` | Да |
| Qt Qml | `Qt6::Qml` | QML-движок, `QQmlApplicationEngine`/`QQmlEngine`, регистрация QML-типов, `qt_add_qml_module` | `Hyprora.Ui`, `Hyprora.Prototype` | Да |
| Qt Quick | `Qt6::Quick` | `QQuickWindow`/`QQuickView`, Qt Quick-сцена, `Text`, `Rectangle`, `Timer`, `Item`, `MouseArea`, QML-анимации | `PanelWindow`, `PrototypePanel.qml`, `Clock.qml`, `Theme.qml`, `PanelButton.qml` | Да |
| Qt Test | `Qt6::Test` | Автотесты `test_prototypesettings`, `test_theme_contrast` | `windows/tests/unit/` | Да (для тестов; может не входить в runtime-поставку) |

**Не входят в минимальный прототип (Р):**

- `Qt6::QuickControls2` — не нужен, если панель и кнопки сделаны на базовых Qt Quick-элементах (`Rectangle`, `Text`, `MouseArea`), как запланировано в `PROJECT_STRUCTURE.md` (`PanelButton.qml`). Если при реализации P2 будет решено использовать `QtQuick.Controls`, компонент добавляется осознанно и фиксируется в `toolchain.md`.
- `Qt6::Network` — часы, темы и настройки не требуют сети.
- `Qt6::Sql` / SQLite — база приложений и история запусков не входят в прототип (только в будущем `Hyprstack.Models`).
- `Qt6::ShaderTools`, `qsb`, шейдеры — Goop/Blobs не входят в прототип.
- `Qt6::Concurrent` — в прототипе нет объектов, требующих `QtConcurrent`; запуск приложений делается через Win32 `ShellExecuteExW`, файловые операции короткие.
- `Qt6::Svg`, `Qt6::ImageFormats` — собственные простые формы/текст и системный шрифт; внешние изображения и SVG-иконки не требуются.
- `Qt6::DBus`, `Qt6::QuickPrivate`, `Qt6::WaylandClient`, `Qt6::WaylandCompositor`, `LayerShellQt` — запрещены/неприменимы (см. раздел 4.3).

**Ожидаемая привязка целей (Р; проверить при реализации P0):**

| Цель | Qt-зависимости | Win32-зависимости |
|---|---|---|
| `Hyprora` (исполняемый файл) | `Qt6::Core`, `Qt6::Gui`, `Qt6::Qml`, `Qt6::Quick`; QML-модули `Hyprora.Ui` и `Hyprora.Prototype` | `shell32.lib`, `user32.lib` (через `windows/platform/windows`); манифест/ресурс `.rc` |
| QML-модуль `Hyprora.Ui` | `Qt6::Core`, `Qt6::Gui`, `Qt6::Qml`, `Qt6::Quick` | `user32.lib` при необходимости стилей окна; `shell32.lib` не требуется для overlay |
| QML-модуль `Hyprora.Prototype` | `Qt6::Core`, `Qt6::Qml`, `Qt6::Quick` (через `Hyprora.Ui` или QML-зависимость) | `shell32.lib` — через `windows/platform/windows/ShellLauncher` |
| `Hyprora.TestApp` | нет | `user32.lib`, `gdi32.lib` |
| Unit-тесты | `Qt6::Core`, `Qt6::Test`, `Qt6::Qml`, `Qt6::Quick` (для теста `Theme.qml`) | по необходимости |

> Точные имена целей QML-модулей и способ линковки (`qt_add_qml_module` как статическая библиотека + `Q_IMPORT_QML_PLUGIN` либо отдельные плагины) определяются на P0; на архитектуру и критерии приёмки это не влияет. Приложение не должно использовать приватные заголовки Qt.

### 4.2. Модули последующих фаз (после P0–P4)

| Qt-компонент | Для чего понадобится | Ориентировочная фаза / задача | Когда подключать |
|---|---|---|---|
| `Qt6::QuickControls2` | Готовые элементы управления для страниц настроек, меню, полей ввода; стилизация под тему; upstream-модуль `hyprstack-config` также линкуется с `Qt::QuickControls2` | Фаза 1–2 (`DEVELOPMENT_ROADMAP.md`), порт `Hyprstack.Config` (шаг S1 в `QML_PORTING_ANALYSIS.md`) | После прототипа, до порта `Hyprstack.Config` или при появлении полноценных настроек/меню |
| `Qt6::Network` | Погода, обновления, сетевые сервисы | Фаза 3+ | При реализации соответствующего сервиса |
| `Qt6::Sql` + драйвер QSQLITE | `hyprstack-models` / `AppDb` (частота запусков приложений), возможные локальные БД | После прототипа, при порте лаунчера | Вместе с `Hyprstack.Models` |
| `Qt6::ShaderTools` (`qsb`) | Сборка/трансляция шейдеров Goop/Blob под Windows RHI (D3D11) | После спайка шейдеров, фаза 3+ | Только после проверки, что шейдеры вообще нужны и работают на D3D11 |
| `Qt6::Concurrent` | `ImageAnalyser`, `FileSystemModel`, фоновый анализ изображений/файлов | Порт `Hyprstack.Images`/`Hyprstack.Models` | После прототипа |
| `Qt6::Svg` | SVG-иконки интерфейса | Порт `Hyprstack.Components` / иконок | После прототипа |
| `Qt6::ImageFormats` | Дополнительные форматы изображений (обои, аватары, превью) | Обои/изображения | После прототипа |
| `Qt6::LinguistTools` (`lrelease`) | Сборка `.qm` из `.ts` или альтернатива `msgfmt` для `Hyprstack.I18n` | Порт `Hyprstack.I18n`, фаза 1 | До первого переноса upstream I18n; в прототипе не нужен |

**Не являются Qt-модулями, но понадобятся позже:**

- Win32: `SHAppBarMessage` (`shellapi.h`, `shell32.lib`) — только в шлюзе P5 после watchdog/журнала восстановления.
- WinRT: уведомления, экраны/питание, возможно `Windows.Foundation.h`, `windowsapp.lib` — только после отдельного спайка.
- COM: инициализация апартаментов при использовании COM-интерфейсов оболочки Windows — только при реальной необходимости; в минимальном прототипе не требуется.

### 4.3. Зависимости upstream: что исключается и почему

Факты из `shell/plugin/CMakeLists.txt` и подпроектов (Ф):

| Зависимость upstream | Где фигурирует (Ф) | Проблема на Windows | Решение для порта (Р) |
|---|---|---|---|
| `Qt6::DBus` | `find_package(Qt6 ... DBus)`; `hyprstack-services` зависит от `Qt::DBus` | D-Bus не является шиной ОС Windows; Linux-сервисы (UPower, MPRIS, NetworkManager, уведомления через D-Bus) не имеют прямого аналога | Исключить; сервисы Windows реализовывать через Win32/WinRT/COM или собственные адаптеры (фазы 4+) |
| `PkgConfig` (`REQUIRED`) | `find_package(PkgConfig REQUIRED)` | На Windows обычно отсутствует; тянет Linux-пакеты | Исключить; зависимости искать через CMake `find_package`/vcpkg только при реальной необходимости |
| `libqalculate` (`REQUIRED`) | `pkg_check_modules(Qalculate ... REQUIRED)`; `hyprstack-core` зависит от `Qalculate` | Внешняя библиотека, подключаемая через pkg-config; не входит в прототип | Исключить из прототипа; позже — либо собственный минимальный парсер, либо отдельная Windows-сборка с проверкой лицензии |
| PipeWire / Aubio / Cava | Опциональные `pkg_check_modules(...)`; аудио-визуализация/аудио | Linux-специфичные звуковые API | Исключить; аудио-визуализация на Windows — отдельная задача (WASAPI) или отказ от функции |
| `sensorslib` (`Sensors::Sensors`) | `hyprstack-services` | Linux hwmon/sensors | Исключить; датчики Windows — WMI/PDH/SetupAPI, только после спайка (фаза 4+) |
| `LayerShellQt` | `hyprstack-components` опционально | Wayland layer-shell | Исключить; панель — собственный `Hyprora.Ui.PanelWindow` на Win32/Qt Quick |
| `Qt6::QuickPrivate` | `hyprstack-core`, `animationclock.cpp` | Приватный API Qt не гарантирует стабильность между патчами; на Windows не нужен | Не использовать; анимации — публичные Qt Quick/QPropertyAnimation/таймеры (см. `QML_PORTING_ANALYSIS.md`) |
| `qt_add_shaders(... BATCHABLE OPTIMIZED NOHLSL NOMSL GLSL "300es,330")` | `hyprstack-blobs`, 7 шейдеров | `NOHLSL`/`NOMSL` исключает генерацию HLSL/MSL; для D3D11 на Windows это риск несовместимости (П; требует проверки) | Не использовать в прототипе; отдельный спайк QSB/D3D11 после P5; запасной вариант — упрощённые эффекты без шейдеров |
| `MSGFMT_EXECUTABLE` (`msgfmt REQUIRED`), `scripts/trs.fish` | `Hyprstack.I18n` | `msgfmt` и fish не входят в стандартный тулчейн Windows | Заменить на `lrelease`/Qt LinguistTools или предварительно собранные `.qm`; fish-скрипты не портировать |
| Python-помощники (`theme_manager.py`, `theme_sync.py`, `settings_store.py`), `Quickshell.*`, `HyprlandFocusGrab`, `WlrLayershell` | QML/C++ сервисы и утилиты upstream | Python/Lua/systemd/Quickshell не должны присутствовать в Windows-рантайме; Wayland-протоколы неприменимы | Переписать логику на C++/Qt; Python-код использовать только как спецификацию (см. `QML_PORTING_ANALYSIS.md`) |

---

## 5. Win32, WinRT и COM: заголовки и библиотеки

### 5.1. Минимальный прототип (P0–P4)

| Заголовок / библиотека | Назначение | Этап | Примечание |
|---|---|---|---|
| `windows.h` (включает `windef.h`, `winbase.h` и др.) | Базовые типы Win32, `HWND`, `DWORD`, `HANDLE`, `GetLastError` | P0–P4 | Подключать аккуратно, с `NOMINMAX`/`WIN32_LEAN_AND_MEAN` при необходимости (Р) |
| `shellapi.h` | `ShellExecuteExW`, `SHELLEXECUTEINFOW`, `SEE_MASK_*`; в будущем (P5) — `SHAppBarMessage`, `APPBARDATA` | P3 | В SDK `10.0.26100.0` присутствует (Ф); отдельного `appbar.h` нет |
| `winuser.h` | Стили окон (`GWL_EXSTYLE`, `WS_EX_TOOLWINDOW`, `WS_EX_TOPMOST`, `WS_EX_NOACTIVATE`), `SetWindowLongPtrW`, `SetWindowPos`, `ShowWindow` только для собственного окна | P1 | Не вызывать для окон других процессов, `Shell_TrayWnd`, `Progman`, `WorkerW` |
| `processthreadsapi.h` / `synchapi.h` / `handleapi.h` | `CreateMutexW`/`OpenMutexW` (single-instance), `CloseHandle`; при необходимости — `GetCurrentProcess` | P0 | Альтернатива — Qt-обвязка; выбор фиксируется в коде и логе |
| `shell32.lib` | `ShellExecuteExW`; (P5) `SHAppBarMessage` | P3 / P5 | Линкуется к `Hyprora` (через `windows/platform/windows`); для overlay-прототипа AppBar-вызовы отсутствуют |
| `user32.lib` | Функции окон/стилей; (P5) AppBar-уведомления | P1 | Для `TestApp` — создание окна и цикл сообщений |
| `gdi32.lib` | Отрисовка текста/фона в `Hyprora.TestApp` (без Qt) | P3 | Только тестовое приложение |
| `kernel32.lib` / UCRT | Базовые функции, файловые операции, CRT | P0–P4 | Линкуется по умолчанию MSVC |
| Манифест приложения (ресурс `.rc`) | `requestedExecutionLevel=asInvoker`, `dpiAwareness=PerMonitorV2`, `supportedOS` Windows 10/11, `longPathAware` | P0 | Подключается к `Hyprora.exe`; содержимое проверить при реализации |

**Важно:** координаты и размеры панели в прототипе задаются через Qt (`QScreen::availableGeometry()`, `QWindow::setGeometry()` в DIP) (Р). Win32 используется для стилей окна, single-instance, запуска процессов и логов; смешивать физические пиксели Win32 и логические пиксели Qt в одном расчёте нельзя.

### 5.2. WinRT и COM (не для прототипа)

- В Windows SDK `10.0.26100.0` присутствует `winrt\Windows.Foundation.h` (Ф), что подтверждает наличие WinRT-заголовков, но **не проверялось**, какие именно WinRT-пространства имён и библиотеки доступны для C++/WinRT и как они компонуются с Qt 6/MSVC 14.44 (П).
- Планируемые области WinRT: уведомления, сведения о дисплеях/питании, возможно POST/Toast и активация. Для каждой — отдельный спайк с проверкой:
  - доступности нужного заголовка в установленном SDK;
  - необходимости `windowsapp.lib` и/или C++/WinRT-проекции;
  - поведения в упакованном (MSIX) и неупакованном (portable) режиме;
  - влияния на лицензии и минимальную версию Windows.
- **COM:** в минимальном прототипе не используется. Если позже понадобятся COM-интерфейсы оболочки, инициализация апартаментов (`CoInitializeEx` с `COINIT_APARTMENTTHREADED` или `COINIT_MULTITHREADED`) должна быть осознанно выбрана с учётом Qt GUI-потока; это предмет отдельного ADR (Р).

---

## 6. CMake и сборочные инструменты

### 6.1. Минимальные требования

| Инструмент | Минимум | Фактически доступно (Ф) | Комментарий |
|---|---|---|---|
| CMake | 3.24 (предварительное требование проекта; подтвердить на P0) | 3.31.6-msvc6 внутри Build Tools | Выше минимума; в `PATH` нет |
| Генератор | Ninja или Visual Studio 17 2022 | Ninja 1.12.1; MSBuild/VS Build Tools | Предпочтение — Ninja + `vcvars64.bat` (Р) |
| Компилятор | MSVC v143 x64 | MSVC 14.44.35207 | Только x64 |
| Windows SDK | 10.0.19041+ (П) | 10.0.26100.0 | Для `ShellExecuteExW`/`SHAppBarMessage` достаточно; WinRT-минимум уточнить позже |
| Qt | 6.12.x `msvc2022_64` (первый кандидат при цели Windows 10/11) | отсутствует | Установить после разрешения |
| Дополнительно | нет | Git, Python 3.12 | Не требуются в сборке/рантайме прототипа |

### 6.2. Функции CMake, которые будут использоваться

| Функция/модуль | Когда | Назначение |
|---|---|---|
| `find_package(Qt6 6.9 REQUIRED COMPONENTS Core Gui Qml Quick Test)` | P0 | Поиск Qt и обязательных компонентов |
| `qt_standard_project_setup(REQUIRES 6.9)` | P0 | Стандартная настройка Qt-проекта (AUTOMOC/AUTORCC/AUTOUIC и др.); аналог есть в upstream (Ф) |
| `qt_add_executable` | P0 | Цели `Hyprora`, `Hyprora.TestApp` (для TestApp — без Qt, обычный `add_executable`; решение реализации), unit-тесты |
| `qt_add_qml_module` | P0 | Модули `Hyprora.Ui` и `Hyprora.Prototype`; регистрация C++-типов через `QML_ELEMENT`/`QML_SINGLETON` |
| `qt_add_resources` / `qt_add_qml_module` ресурсы | P0 | Встраивание QML и манифеста/иконки в исполняемый файл |
| `qt_add_shaders` (компонент `ShaderTools`) | Только после прототипа, при необходимости | Сборка шейдеров Goop/Blob; флаги `NOHLSL NOMSL` upstream не копировать без проверки |
| `qt_add_translations` / `lrelease` (LinguistTools) | После прототипа | Альтернатива `msgfmt` для `.qm` |
| `windeployqt` | P4/упаковка (желательно) | Копирование Qt DLL и QML-плагинов рядом с `Hyprora.exe`; в прототипе запуск из build-каталога с корректным `PATH`/deploy-каталогом допустим |

### 6.3. Целевые команды (не выполнялись)

После установки Qt и запуска **x64 Native Tools Command Prompt for VS 2022** (или после вызова `vcvars64.bat`):

```bat
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
cmake --version
ninja --version
cl
```

Ожидаемая конфигурация (пример; точные пресеты появятся в `windows/CMakePresets.json` на P0):

```bat
cmake -S windows -B windows\build -G Ninja ^
  -DCMAKE_BUILD_TYPE=Debug ^
  -DCMAKE_PREFIX_PATH=C:\Qt\6.x.y\msvc2022_64
cmake --build windows\build
```

- `C:\Qt\6.x.y\msvc2022_64` — **условный путь**; фактический путь и версия будут записаны в `windows/docs/toolchain.md` (Р).
- Запуск из build-каталога допустим для P0–P4; для проверки развёртывания позже:
  `windeployqt --qmldir windows\qml windows\build\bin\Hyprora.exe` (целевая команда, не выполнялась).
- Сборка не должна обращаться к `reference/` и к сети (Р).

### 6.4. Проверка после установки Qt (чек-лист P0)

1. `qmake -query QT_VERSION` (или `qtpaths --qt-version` / `qtpaths6 --qt-version`, если доступно) возвращает версию ≥ 6.9; версия записана в `docs/toolchain.md`.
2. `qmake -query QT_INSTALL_PREFIX` указывает на выбранный kit `msvc2022_64`; `cl` в том же окне — MSVC 14.44 x64.
3. `cmake -S windows -B build ...` завершается без ошибок поиска Qt и QML-модулей.
4. `cmake --build build` создаёт `Hyprora.exe` и `Hyprora.TestApp.exe`.
5. `Hyprora.exe` запускается без прав администратора, в логе есть версии приложения, Qt, ОС и список `QScreen` (достаточно для P0).
6. `dumpbin /dependents Hyprora.exe` (из Developer Command Prompt) показывает динамическую зависимость от Qt DLL, а не статическую линковку (проверка подхода LGPL, Р).
7. `windeployqt --dry-run` (или фактический запуск в отдельном каталоге) не сообщает об отсутствующих QML-импортах для `Hyprora.Ui`/`Hyprora.Prototype` (желательно на P4).

---

## 7. Что и как установить на следующем этапе (после разрешения)

**Сейчас ничего не устанавливается (ограничение этапа).** Рекомендуемый порядок (Р):

1. **Qt 6.12.x для MSVC 2022 x64**, пока Windows 10 остаётся целевой системой, — через официальный Qt Online Installer или `aqtinstall`. Не переходить на Qt выше 6.12, не пересмотрев отдельно поддержку Windows 10:
   - kit: `msvc2022_64` (не MinGW, не clang-cl, не x86);
   - обязательные компоненты: Qt Core, Qt Gui, Qt Qml, Qt Quick, Qt Test;
   - на перспективу (можно сразу, но не обязательно для P0): Qt Quick Controls 2, Qt Shader Tools, Qt Sql (с драйвером QSQLITE), Qt Concurrent, Qt Svg, Qt Image Formats, Qt Linguist Tools;
   - исходники Qt — по желанию (удобно для выполнения LGPL-обязательств и отладки, но не обязательны для сборки).
2. **Ничего из upstream-зависимостей** (`libqalculate`, PipeWire, Aubio, Cava, sensors, LayerShellQt, DBus, pkg-config) для прототипа не устанавливать (Р).
3. **CMake, Ninja, MSVC, Windows SDK** уже установлены (Ф); обновлять их на этом этапе не требуется. Если CMake/Ninja в Build Tools окажутся неудобны, допускается отдельная установка CMake/Ninja, но это не обязательно (П).
4. **Python** нужен только для `aqtinstall` (если выбран этот способ) и не входит в сборочный процесс или рантайм прототипа (Ф: Python 3.12 уже есть; использование — вне поставки).
5. **Qt Creator** не обязателен; сборка из Developer Command Prompt достаточна (Р).

**Критерий готовности тулчейна (P0):** чистая конфигурация и сборка одной командой из Developer Command Prompt, зафиксированные версии, отсутствие прав администратора и сетевых обращений при сборке.

---

## 8. Лицензии и уведомления

Раздел — технический обзор, **не юридическая консультация**; подробности и оговорки — в `RISKS_AND_LIMITATIONS.md` (раздел 2).

| Компонент | Лицензия (Ф/П) | Что требуется при распространении (Р) | Артефакты в порте |
|---|---|---|---|
| Код порта Hyprora | GPL-3.0 (Р; как производное от Hyprstack GPL-3.0) | Исходники всего произведения под GPL-3.0, текст лицензии, уведомления, отметки изменений GPLv3 §5a для изменённых upstream-файлов | `windows/LICENSE`, SPDX-заголовки в новых файлах, `windows/THIRD_PARTY.md`, `windows/docs/upstream-map.md` |
| Qt 6 (Core, Gui, Qml, Quick, Test и др.) | LGPL-3.0 (или коммерческая) (Ф по лицензированию Qt; конкретная комплектация проверяется при установке) | Динамическая линковка (DLL), поставка текста LGPL-3.0 и уведомления о Qt, возможность замены Qt DLL, доступ к исходникам Qt/предложение; не статически линковать без выполнения требований LGPLv3 §4 | `windows/LICENSES/GPL-3.0.txt`, `windows/LICENSES/LGPL-3.0.txt`, раздел Qt в `THIRD_PARTY.md`; динамические Qt DLL в поставке |
| Upstream Hyprstack | GPL-3.0 (Ф: `LICENSE`, `shell/LICENSE`) | При копировании файлов — сохранять копирайты/лицензию, добавлять отметку об изменении, указывать происхождение | Запись в `upstream-map.md`; в минимальном прототипе upstream-файлы не копируются |
| Сторонние ассеты/шрифты/библиотеки | Разные (OFL-1.1, Apache-2.0, MIT, BSD-3-Clause и т. д.) (Ф по `RISKS_AND_LIMITATIONS.md`) | Только при фактическом включении; полные тексты в `LICENSES/` и уведомления | В прототипе не используются (системный шрифт Windows, собственные формы); появятся при порте `assets/` |

**Практические правила (Р):**

- Не компоновать Qt статически; стандартный путь — динамические DLL Qt (в прототипе — из установки Qt, позже — через `windeployqt`).
- В `windows/THIRD_PARTY.md` уже на P0 зафиксировать: Hyprstack upstream (GPL-3.0, коммит `260752a…`), Qt 6 (LGPL-3.0, перечень использованных модулей), отсутствие иных сторонних компонентов в прототипе.
- При первом переносе любого upstream-файла обновить `upstream-map.md`, `THIRD_PARTY.md` и при необходимости `LICENSES/`.
- Тексты лицензий брать из официальных источников (GNU, Qt, upstream `LICENSE`), не сочинять; перед публичным распространением — юридическая проверка.

---

## 9. Риски, связанные с зависимостями

| ID | Риск | В | И | Меры (Р) |
|---|---|---|---|---|
| **QD-1** | Qt не установлен; версия/патч не зафиксированы, сборка не проверена | В | В | Установить Qt 6.12.x `msvc2022_64` после отдельного решения; зафиксировать версию в `toolchain.md` и пресетах; smoke-сборка P0 |
| **QD-2** | Несовместимость ABI/тулчейна: Qt собрана другим MSVC или MinGW | С | В | Использовать только kit `msvc2022_64`; проверять `cl` 14.44 и Qt в одном окне Developer Command Prompt |
| **QD-3** | Неполное развёртывание Qt: отсутствуют `platforms/qwindows.dll` или QML-плагины | С | В | Для P0–P4 допустим запуск с настроенным окружением; перед приёмкой — `windeployqt`/проверка в чистом каталоге; не считать «работает у разработчика» доказательством переносимости |
| **QD-4** | Нарушение LGPL-3.0 (статическая линковка, нет текста/уведомлений, нет возможности замены DLL) | С | В | Только динамическая линковка; `LICENSES/`, `THIRD_PARTY.md`, проверка `dumpbin /dependents`; юридическая проверка перед публикацией |
| **QD-5** | Попытка переиспользовать upstream-модули без адаптации: `QuickPrivate`, `DBus`, `PkgConfig`, `libqalculate` | В | В | В прототипе upstream не импортируется; порт модулей — отдельные задачи по `QML_PORTING_ANALYSIS.md` |
| **QD-6** | Шейдеры upstream (`NOHLSL NOMSL`) не подходят для D3D11 | С | С | Не входят в прототип; отдельный спайк QSB/D3D11; запасной вариант — без шейдеров |
| **QD-7** | `Qt6::QuickPrivate`/приватные API ломаются при обновлении патча Qt | С | С | Не использовать; публичные Qt Quick-анимации/таймеры; зафиксировать версию Qt |
| **QD-8** | CMake/Ninja/MSVC не в `PATH`, сборка «не воспроизводится» у другого разработчика | С | С | Документировать вызов `vcvars64.bat`; `CMakePresets.json`; проверка в чистом окне Developer Command Prompt |
| **QD-9** | Qt 6.9/6.12 требует более новый MSVC или иной SDK, чем установлен | Н | С | Проверить на P0; при необходимости установить совместимый патч Qt/обновить Build Tools после отдельного решения; стек не менять |
| **QD-10** | WinRT-заголовки есть, но C++/WinRT-проекция/линковка не проверены | С | С | Не использовать WinRT в прототипе; отдельный спайк перед внедрением уведомлений/экранов |

---

## 10. Что не проверено и ограничения анализа

- **Не выполнялись:** установка Qt, CMake-конфигурация, компиляция, линковка, запуск `Hyprora.exe`/`Hyprora.TestApp.exe`, `windeployqt`, `qsb`, `dumpbin`, unit-тесты.
- **Не проверялись:** фактическая совместимость выбранного patch-релиза Qt 6.12 с MSVC 14.44 и SDK 10.0.26100.0; поведение Qt Quick/RHI/D3D11 на целевой машине; наличие всех WinRT-заголовков и библиотек, кроме `winrt\Windows.Foundation.h`; Windows 10 22H2; два монитора с разным DPI; права без администратора на практике.
- **Не проверялись построчно:** все QML/C++-файлы upstream (см. `QML_PORTING_ANALYSIS.md`); выводы по модулям основаны на `CMakeLists.txt`, ключевых файлах и импортах.
- **Версия Qt и точные CMake-цели** — предмет P0; до этого они остаются рекомендациями (Р/П).

---

## 11. Связь с документами

- `WINDOWS_ARCHITECTURE.md` — выбор варианта B, стек, структура, сборка, безопасность, AppBar/watchdog.
- `DEVELOPMENT_ROADMAP.md` — фазы 0–7, включая тулчейн и G0; прототип P0–P4 — часть фазы 0/1.
- `PROTOTYPE_PLAN.md` — что именно проверяет минимальный прототип и почему AppBar/watchdog вынесены в P5.
- `PROJECT_STRUCTURE.md` — где размещаются CMake-цели, QML-модули, тесты и лицензионные файлы.
- `QML_PORTING_ANALYSIS.md` — зависимость upstream-модулей от исключённых компонентов и порядок порта.
- `ACCEPTANCE_CRITERIA.md` — критерии сборки, запуска, DPI, настроек, безопасности и условия провала.
- `RISKS_AND_LIMITATIONS.md` — общий реестр рисков и лицензионные оговорки.
