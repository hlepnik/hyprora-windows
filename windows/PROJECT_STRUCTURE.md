# Hyprora for Windows — Project Structure / Структура проекта

**Дата:** 15.12.2026  
**Статус:** проект решения; каталоги `app/`, `core/`, `platform/windows/`, `qml/`, `resources/windows/`, `tests/` ещё не созданы, код не писался. В коммите с этим документом добавлены только планы.  
**Основа:** существующий `windows/PROJECT_STRUCTURE.md` (целевая структура, границы, соглашения об именах — сохранён в приложении), `windows/ARCHITECTURE.md`, `windows/README.md`, `PROTOTYPE_PLAN.md` (этапы P0–P4).  
**Обозначения:** Ф — факт, П — предположение, Р — рекомендация.

> Документ объединяет исходный английский `windows/PROJECT_STRUCTURE.md` и детальную структуру прототипа. Исходный текст сохранён без потерь в разделе 8; каталоги и правила из него расширены, а не заменены. Прежние имена `src/app`, `src/platform/win`, `src/qml`, `assets/`, `third_party/` из рабочего черновика приведены к существующей структуре ветки: `app/`, `core/`, `platform/windows/`, `qml/`, `resources/`.

---

## 1. Принципы размещения

1. **Исходный Linux-код не смешивается с портом.** В корне репозитория остаются `shell/`, `native/`, `distribution/`, `third_party/`, `nix/`, корневой `CMakeLists.txt` (сборка upstream Hyprstack 1.6.0), `LICENSE`, `THIRD_PARTY.md` и документация репозитория. Они не переименовываются и не переписываются в рамках Windows-порта (Ф по `windows/README.md` и `windows/ARCHITECTURE.md`).
2. **Весь Windows-порт размещается в `windows/`.** Это соответствует `windows/README.md` («Keep Windows-specific source code under `windows/`») и `windows/ARCHITECTURE.md`: `app/` — точка входа и жизненный цикл, `core/` — конфигурация, логирование, общие модели, `platform/windows/` — Win32/WinRT/COM-адаптеры, `qml/` — Qt Quick-интерфейс, `resources/` — ресурсы, `tests/` — тесты.
3. **Создаётся только необходимое.** В коммите с планами существуют только Markdown-документы в `windows/`: `README.md`, `ARCHITECTURE.md`, `PROJECT_STRUCTURE.md`, `PROTOTYPE_PLAN.md`, `QT_DEPENDENCIES.md`, `QML_PORTING_ANALYSIS.md`, `ACCEPTANCE_CRITERIA.md`. Каталоги и файлы из раздела 3 появятся на этапах P0–P4; каталоги будущих фаз не создаются «на вырост».
4. **Upstream — только для чтения.** Сборка `windows/CMakeLists.txt` не использует корневой `CMakeLists.txt`, `shell/` или `third_party/` через `add_subdirectory`, относительные include или пути времени выполнения. Перенесённый из upstream файл становится отдельной копией с записью в `windows/docs/upstream-map.md` и уведомлением об изменении.
5. **Никаких Python/Lua/systemd/Quickshell в рантайме и сборочном процессе прототипа.** CMake, MSVC, Qt и Windows SDK — достаточный минимум. Это сознательное отличие от upstream, где `shell/plugin/CMakeLists.txt` требует `PkgConfig`, `libqalculate`, sensors и т. п.
6. **Исходники upstream в этом репозитории:** `shell/` (QML, C++-плагин, сервисы), `native/`, `distribution/`, `third_party/`. Версия upstream в корневом `CMakeLists.txt` — `1.6.0` (Ф). Все ссылки на upstream в документах порта даны относительно корня репозитория, например `shell/plugin/src/Hyprstack/Settings/settingsfile.cpp`.

---

## 2. Целевая структура (после прототипа)

Ниже — полная целевая структура порта, расширяющая исходный каркас `windows/`. Пункты, помеченные **«позже»**, не входят в минимальный прототип и создаются по мере реализации соответствующих возможностей.

```text
repository-root/
├── windows/
│   ├── README.md                       # существующий: статус, принципы, ссылки на документы
│   ├── ARCHITECTURE.md                 # существующий: цели, слои, ограничения безопасности
│   ├── PROJECT_STRUCTURE.md            # этот документ
│   ├── PROTOTYPE_PLAN.md               # план P0–P4 и шлюз P5
│   ├── QT_DEPENDENCIES.md              # Qt/CMake/Win32-зависимости и лицензии
│   ├── QML_PORTING_ANALYSIS.md         # анализ переноса upstream QML/C++
│   ├── ACCEPTANCE_CRITERIA.md          # критерии приёмки прототипа
│   ├── CMakeLists.txt                  # будущее: Windows-specific build entry
│   ├── CMakePresets.json               # будущее: windows-x64-debug/release, toolchain
│   ├── THIRD_PARTY.md                  # будущее: Windows-специфичные уведомления (Qt LGPL-3.0 и др.)
│   ├── LICENSES/                       # будущее: полные тексты LGPL-3.0 и др. (GPL-3.0 — корневой LICENSE)
│   │
│   ├── cmake/                          # (позже) windeployqt, install/package-правила, общие функции
│   │
│   ├── app/                            # точка входа и жизненный цикл
│   │   ├── main.cpp
│   │   ├── Application.h/.cpp          # запуск, компоновка объектов, aboutToQuit
│   │   ├── PanelManager.h/.cpp         # одна PanelWindow на выбранный QScreen
│   │   ├── SingleInstance.h/.cpp       # именованный мьютекс Local\Hyprora.SingleInstance
│   │   └── AppLaunchBridge.h/.cpp      # Q_INVOKABLE-обёртка над ShellLauncher (регистрируется в Hyprora.Prototype)
│   │
│   ├── core/                           # конфигурация, логирование, общие модели
│   │   ├── Logging.h/.cpp              # лог в %LOCALAPPDATA%\Hyprora\logs\prototype.log
│   │   └── PrototypeSettings.h/.cpp    # QML-singleton настроек (регистрируется в Hyprora.Prototype)
│   │
│   ├── platform/
│   │   └── windows/                    # Win32 / WinRT / COM адаптеры
│   │       ├── UserPaths.h/.cpp        # %APPDATA%\Hyprora, %LOCALAPPDATA%\Hyprora
│   │       ├── WindowStyle.h/.cpp      # tool-window/topmost/no-activate для собственного HWND
│   │       ├── ShellLauncher.h/.cpp    # ShellExecuteExW, без cmd.exe/PowerShell
│   │       ├── qml/
│   │       │   └── PanelWindow.h/.cpp  # QML-тип Hyprora.Ui.PanelWindow (безрамочное окно панели)
│   │       ├── services/               # (позже) аудио, сеть, питание, уведомления, трей и т. д.
│   │       └── watchdog/               # (только P5) Hyprora.Watchdog.exe, Win32, без Qt
│   │
│   ├── qml/                            # Qt Quick interface (модуль Hyprora.Prototype для прототипа)
│   │   ├── components/                 # переиспользуемые элементы
│   │   │   ├── Theme.qml               # QML-singleton: три тестовые палитры
│   │   │   ├── Clock.qml               # дата/время, без upstream Time/SystemClock
│   │   │   └── PanelButton.qml         # минимальная кнопка панели
│   │   ├── panels/
│   │   │   └── PrototypePanel.qml      # корневой элемент панели прототипа
│   │   ├── launcher/                   # (позже) интерфейс лаунчера
│   │   └── settings/                   # (позже) интерфейс настроек
│   │
│   ├── resources/                      # значоки, шрифты, встроенные ассеты
│   │   └── windows/
│   │       ├── app.manifest            # asInvoker, PerMonitorV2, supportedOS Win10/11
│   │       └── app.rc                  # версия/имя/иконка и подключение манифеста
│   │
│   ├── tests/
│   │   ├── unit/
│   │   │   ├── test_prototypesettings.cpp  # QtTest: загрузка/валидация/повреждение/атомарность
│   │   │   └── test_theme_contrast.cpp     # QtTest: контраст ролей Theme.qml
│   │   ├── qml/                        # (позже) qmltestrunner-тесты компонентов
│   │   ├── integration/                # (позже) smoke/аварийные сценарии
│   │   └── fixtures/
│   │       └── TestApp/
│   │           └── main.cpp            # Win32-приложение A/B/C без Qt
│   │
│   ├── docs/
│   │   ├── toolchain.md                # (после установки Qt) версии, путь kit, команды сборки
│   │   ├── qml-api.md                  # контракт QML-модулей Hyprora.Ui / Prototype
│   │   ├── upstream-map.md             # upstream-файл → файл порта, лицензия, изменения
│   │   ├── prototype-report.md         # (после P4) результаты AC и замеры
│   │   └── adr/                        # (позже) решения: AppBar, шорткаты, уведомления
│   │
│   ├── packaging/                      # (позже) установщик/MSIX, подпись, VC Runtime
│   └── translations/                   # (позже) .po/.pot/.qm для Hyprstack.I18n
│
├── shell/                              # upstream Linux/Hyprland source; preserve
├── native/                             # upstream native Linux plugins; preserve
├── distribution/                       # upstream Linux packaging; preserve
├── third_party/                        # upstream dependencies; audit before reuse
├── docs/                               # repository-level documentation and media
├── CMakeLists.txt                      # existing upstream Linux build; do not repurpose
└── ...
```

**Соответствие исходной структуре (Ф/Р):** сохранены все каталоги и файлы исходного каркаса `windows/`: `README.md`, `ARCHITECTURE.md`, `PROJECT_STRUCTURE.md`, `CMakeLists.txt`, `app/`, `core/`, `platform/windows/`, `qml/{components,panels,launcher,settings}/`, `resources/`, `tests/`. Дополнительно введены `CMakePresets.json`, `THIRD_PARTY.md`, `LICENSES/`, `docs/`, `cmake/`, `packaging/`, `translations/`, `platform/windows/qml/`, `platform/windows/services/`, `platform/windows/watchdog/`, `resources/windows/`, `tests/unit/`, `tests/fixtures/`. Детализация `app/`, `core/`, `platform/windows/`, `qml/` не противоречит исходным описаниям слоёв в `windows/ARCHITECTURE.md`.

**Почему `platform/windows/qml/PanelWindow`:** адаптеры `UserPaths`, `WindowStyle`, `ShellLauncher` не зависят от Qt Quick/QML; QML-окно панели — отдельный платформенный QML-тип, который зависит от `WindowStyle` и Qt Quick/Qml. Это сохраняет чистоту слоёв и правило «Windows-specific implementation details under `platform/windows/`».

**Лицензии:** корневой `LICENSE` (GPL-3.0) и корневой `THIRD_PARTY.md` уже существуют в репозитории и не дублируются в `windows/`. Для Windows-специфичных уведомлений и полных текстов создаются `windows/THIRD_PARTY.md` и `windows/LICENSES/` (минимум LGPL-3.0 для Qt; GPL-3.0 доступен в корневом `LICENSE`). Тексты лицензий берутся из официальных источников, не сочиняются.

---

## 3. Минимальный набор файлов прототипа (P0–P4)

Для первого прототипа достаточно следующего набора. Он не включает каталоги и файлы, помеченные в разделе 2 как «позже».

| Путь | Назначение | Обязателен для P0–P4 |
|---|---|---|
| `windows/CMakeLists.txt` | Корневая сборка Windows-порта: `Hyprora`, `Hyprora.TestApp`, QML-модули, unit-тесты; общий runtime-каталог `${CMAKE_BINARY_DIR}/bin` | Да |
| `windows/CMakePresets.json` | Пресеты x64 Debug/Release (Ninja или VS-генератор), единая точка входа для сборки | Да |
| `windows/THIRD_PARTY.md` | Windows-специфичные уведомления: Qt LGPL-3.0, использованные ресурсы; для прототипа — без upstream-файлов | Да (создать на P0) |
| `windows/LICENSES/LGPL-3.0.txt` | Полный текст LGPL-3.0 для Qt; пополняется при переносе upstream-компонентов (GPL-3.0 — корневой `LICENSE`) | Да (минимум LGPL-3.0; создать на P0) |
| `windows/resources/windows/app.manifest` | `requestedExecutionLevel=asInvoker`, `PerMonitorV2`, `supportedOS` Windows 10/11, `longPathAware` | Да |
| `windows/resources/windows/app.rc` | Версия/имя/иконка (иконка может быть простой собственной) и подключение манифеста | Да (иконка — по желанию) |
| `windows/app/main.cpp`, `Application.h/.cpp` | `QGuiApplication`, метаданные, загрузка QML, компоновка `PanelManager`, `PrototypeSettings`, `AppLaunchBridge`; корректный `aboutToQuit` | Да |
| `windows/app/PanelManager.h/.cpp` | Создание/удаление/переиспользование `PanelWindow` для выбранных `QScreen`; реакция на изменения экранов/DPI; применение `monitorMode` | Да |
| `windows/app/SingleInstance.h/.cpp` | Именованный мьютекс; второй экземпляр завершается, не создавая окон | Да |
| `windows/app/AppLaunchBridge.h/.cpp` | QML-интерфейс запуска A/B/C поверх `ShellLauncher`; не блокирует GUI-поток | Да |
| `windows/core/Logging.h/.cpp` | Файловый лог с временными метками; путь из `UserPaths`; без записи лишних персональных данных | Да |
| `windows/core/PrototypeSettings.h/.cpp` | QML-singleton настроек: загрузка, валидация, debounce, `QSaveFile`, блокировка, `.bak`, карантин повреждённого файла | Да |
| `windows/platform/windows/UserPaths.h/.cpp` | `%APPDATA%\Hyprora` и `%LOCALAPPDATA%\Hyprora` через Qt/известные папки Windows | Да |
| `windows/platform/windows/WindowStyle.h/.cpp` | Применение к собственному HWND стилей tool-window/topmost/no-activate; без операций над чужими окнами и taskbar | Да |
| `windows/platform/windows/ShellLauncher.h/.cpp` | Запуск `Hyprora.TestApp.exe` через `ShellExecuteExW`; возврат результата/ошибки | Да |
| `windows/platform/windows/qml/PanelWindow.h/.cpp` | QML-тип `Hyprora.Ui.PanelWindow`: безрамочное topmost-окно панели, свойства `screen`, `heightLogical`, `reserveWorkArea` (только `false`) | Да |
| `windows/qml/components/Theme.qml` | QML-singleton с тремя палитрами и семантическими ролями | Да |
| `windows/qml/components/Clock.qml` | Дата/время на системных часах и локали; обновление по границе секунды/минуты | Да |
| `windows/qml/components/PanelButton.qml` | Минимальная кнопка с состояниями наведения/нажатия; цвета только из `Theme` | Да |
| `windows/qml/panels/PrototypePanel.qml` | Корневой QML панели: часы, дата, кнопки темы/высоты/режима мониторов/A/B/C/Выход | Да |
| `windows/tests/fixtures/TestApp/main.cpp` | Win32-приложение без Qt: окно A/B/C по `--profile=`, несколько экземпляров, свой PID | Да |
| `windows/tests/unit/test_prototypesettings.cpp` | QtTest: значения по умолчанию, валидация, сохранение/загрузка, повреждённый JSON, неизвестная тема | Да |
| `windows/tests/unit/test_theme_contrast.cpp` | QtTest: загрузка `Theme.qml` и проверка контраста ролей (4.5:1 / 3:1) | Да |
| `windows/docs/toolchain.md`, `qml-api.md`, `upstream-map.md`, `prototype-report.md` | Фиксация версий, QML-контракта, происхождения файлов и результатов приёмки | Да (заполняются по мере выполнения) |

### 3.1. Что НЕ создаётся в прототипе

- `windows/platform/windows/watchdog/`, `Hyprora.Watchdog.exe`, `recovery.json` — только P5.
- `windows/platform/windows/services/`, `windows/qml/launcher/`, `windows/qml/settings/` — только после прототипа и по мере реальной реализации.
- `windows/resources/` с upstream-шрифтами/схемами/иконками, `windows/translations/`, `windows/packaging/` — не нужны для P0–P4; системный шрифт Windows используется по умолчанию.
- `windows/tests/integration/`, `windows/tests/qml/` — до появления автоматизируемых сценариев; ручные сценарии прототипа описаны в `ACCEPTANCE_CRITERIA.md`.
- Любые копии upstream QML/C++/Python в `windows/` — до отдельного спайка портирования.

---

## 4. Правила зависимостей и границ

### 4.1. Разрешённые направления зависимостей

```text
QML (windows/qml/components, windows/qml/panels; модуль Hyprora.Prototype)
        │ импортирует только публичные QML-типы
        ▼
Hyprora.Prototype (C++ QML-модуль: core/PrototypeSettings, app/AppLaunchBridge, QML-файлы)
        │ использует
        ├──────────────► Hyprora.Ui (C++ QML-модуль: platform/windows/qml/PanelWindow)
        │                        │ использует
        │                        ▼
        │                platform/windows (WindowStyle и др. Win32-адаптеры)
        ▼
platform/windows + core + Qt Core/Qml

app (Application, PanelManager, SingleInstance) ──► QML-модули, core, platform/windows, Qt Core/Gui/Quick/Qml
tests ──► публичные API целей; TestApp не зависит от Qt
```

| Компонент | Может зависеть от | Не должен зависеть от |
|---|---|---|
| `core/` (`Logging`, `PrototypeSettings`) | Qt Core/Qml, Win32 SDK (только для путей/мьютекса при необходимости) | Qt Quick/Qml-визуальных элементов, `platform/windows/ShellLauncher`, `app/`, QML-модулей, upstream |
| `platform/windows/` (кроме `qml/`) | Qt Core/Gui (если нужен `QScreen`/пути), Win32 SDK, `shell32.lib`, `user32.lib` | Qt Quick/Qml, QML-модулей, `Prototype`, UI-тем, `app/`, upstream |
| `platform/windows/qml/PanelWindow` | Qt Core/Gui/Qml/Quick, `platform/windows/WindowStyle` | `Hyprora.Prototype`, тем, настроек, сервисов, upstream-модулей |
| `Hyprora.Ui` | Qt Core/Gui/Qml/Quick, `platform/windows/qml/PanelWindow` | `Hyprora.Prototype`, настроек, upstream-модулей |
| `Hyprora.Prototype` | Qt Core/Qml/Quick, `Hyprora.Ui`, `core/PrototypeSettings`, `app/AppLaunchBridge`, `platform/windows/ShellLauncher` | upstream `Hyprstack.*`, корневые `shell/`, `native/`, `third_party/` |
| `app/` | QML-модули, `core/`, `platform/windows/`, Qt Core/Gui/Quick/Qml | внутренних заголовков `platform/windows/` сверх публичных, upstream |
| `Hyprora.TestApp` | Win32 SDK (`user32.lib`, `gdi32.lib`), C++ runtime | Qt, QML, `Hyprora.exe` |
| `tests/` | публичные API целей и QML-модулей | обход API через `#define private public` и т. п. |

> На этапе P0 способ сборки QML-модулей (`qt_add_qml_module` как статическая библиотека + `Q_IMPORT_QML_PLUGIN` либо отдельные плагины) и точное распределение C++-файлов по целям фиксируются в `CMakeLists.txt` и `docs/qml-api.md`. Границы зависимостей из таблицы при этом не меняются.

### 4.2. Правила QML и C++

1. **QML-типы регистрируются штатно** через `qt_add_qml_module`, `QML_ELEMENT`/`QML_SINGLETON`/`QML_NAMED_ELEMENT`. Не использовать `setContextProperty` для скрытой передачи сервисов: зависимости QML-компонентов должны быть видны в импортах (исключения допустимы только для отладочных данных и фиксируются в `docs/qml-api.md`).
2. **QML импортирует модули по URI**, а не файлы соседних модулей относительными путями (`import ".."`), кроме компонентов внутри одного каталога. Прототип импортирует `QtQuick`, `Hyprora.Ui`, `Hyprora.Prototype`.
3. **`Hyprora.Prototype` — временный.** Его нельзя импортировать из `Hyprora.Ui` или будущих постоянных модулей. После появления `Hyprstack.Settings`/`Hyprstack.Config`/`Hyprora.Services` прототипный модуль либо удаляется, либо остаётся только в тестовой цели; критерий удаления фиксируется в `docs/adr/`.
4. **Никакой зависимости от upstream на этапе прототипа.** `windows/CMakeLists.txt` не читает корневой `shell/`, `native/`, `third_party/` при сборке и запуске. Копирование файла upstream допускается только после появления записи в `docs/upstream-map.md` (путь-источник, версия upstream 1.6.0, лицензия, что изменено).
5. **Один процесс — один UI-поток.** Запуск приложений и файловые операции, которые могут блокировать, не выполняются синхронно в GUI-потоке настолько, чтобы замораживать панель; для прототипа достаточно `ShellExecuteExW` и быстрых атомарных операций, но их длительность измеряется.
6. **Настройки и темы не смешиваются.** `PrototypeSettings` не импортирует QML и не знает о цветах; `Theme.qml` не пишет файл. Связывает их QML/контроллер прототипа. Это упростит замену на `Config`/`ThemeService`.
7. **Пути и данные — только Windows.** `%APPDATA%\Hyprora`, `%LOCALAPPDATA%\Hyprora`; XDG-переменные, `HOME`, `/usr`, `/proc`, `$XDG_*` в коде порта не используются.
8. **Никаких опасных API.** В прототипе запрещены `SetWindowsHookEx`, операции над `Shell_TrayWnd`/`Progman`/`WorkerW`/`explorer.exe`/`Taskmgr.exe`, запись в `HKCU\...\Run` и политики, `requireAdministrator`. `reserveWorkArea=true` не должно приводить к вызову `SHAppBarMessage` в прототипе.
9. **Ресурсы компилируются в приложение** (QML-модули, QRC), чтобы запуск не зависел от текущего рабочего каталога. Внешними остаются только настройки/логи в пользовательских каталогах и `Hyprora.TestApp.exe` рядом с `Hyprora.exe`.
10. **Сборка без сети.** После установки Qt и инструментов configure/build не скачивают зависимости из интернета; `FetchContent`/vcpkg в прототипе не используются.

### 4.3. Соглашения об именах и данных

- Цели CMake: `Hyprora` (исполняемый файл `Hyprora.exe`), `Hyprora.TestApp` (`Hyprora.TestApp.exe`); QML-модули `Hyprora.Ui` и `Hyprora.Prototype` (имена CMake-целей могут иметь префикс, URI фиксированы).
- Версия прототипа: `0.1.0-prototype` (отображается в логе и «О программе» позже); не совпадает с версией upstream `1.6.0`.
- Идентификаторы настроек и тем — латиницей, как в `PROTOTYPE_PLAN.md`; отображаемые названия тем могут быть локализованы позже.
- Файлы upstream при переносе сохраняют имена и, где применимо, структуру каталогов, чтобы облегчать сравнение diff; новые файлы порта — по правилам Qt/C++ (PascalCase для классов, camelCase для методов/свойств).
- Имена файлов в `windows/` — на английском (как в существующей структуре); документация может быть на русском и английском.

---

## 5. Правила лицензионной трассировки

- Корневой `LICENSE` — полный текст GPL-3.0 репозитория; новые файлы порта получают SPDX-идентификатор и короткий заголовок об авторских правах. Корневой `LICENSE` не дублируется в `windows/`.
- Корневой `THIRD_PARTY.md` относится к upstream-компонентам; Windows-специфичные уведомления ведутся в `windows/THIRD_PARTY.md` (создаётся на P0), чтобы не менять существующий корневой документ без отдельного сравнения.
- При копировании любого файла upstream:
  - сохранить исходный копирайт/лицензионный заголовок;
  - добавить заметное уведомление об изменении (GPLv3 §5a): дата, суть изменения;
  - внести запись в `windows/docs/upstream-map.md` и `windows/THIRD_PARTY.md`;
  - проверить необходимость текста лицензии в `windows/LICENSES/` (GPL-3.0, LGPL-3.0, BSD-3-Clause, Apache-2.0, MIT, OFL-1.1 — по фактически включённым компонентам).
- В прототипе сторонние шрифты, схемы и иконки upstream не используются; используются системный шрифт Windows и собственные простые формы/иконки, поэтому новых лицензий на ассеты не возникает (кроме Qt).
- Qt поставляется/линкуется динамически (LGPL-3.0); текст LGPL-3.0 и уведомление о Qt включаются в `windows/LICENSES/` и `windows/THIRD_PARTY.md`. Это техническая рекомендация, не юридическая консультация; перед публичным распространением — проверка специалистом (см. раздел 8 `QT_DEPENDENCIES.md`).

---

## 6. Соответствие существующим документам репозитория

| Документ | Что оттуда взято/уточнено |
|---|---|
| `windows/README.md` (существующий) | Изолированная разработка в `windows/`, сохранение Linux-дерева, принципы, статус «планирование и проверка архитектуры» |
| `windows/ARCHITECTURE.md` (существующий) | Слои (application core, UI, Windows platform layer, configuration/resources, tests), ограничения безопасности, связь с upstream, validation gates |
| `windows/PROJECT_STRUCTURE.md` (исходная версия) | Каркас каталогов, границы, соглашения об именах — сохранены в приложении и расширены в разделах 1–4 |
| `PROTOTYPE_PLAN.md` | Состав P0–P4, решение об overlay-режиме, P5 отдельно, имена и пути прототипа |
| `QT_DEPENDENCIES.md` | Состав Qt-компонентов, CMake-цели, Windows SDK, лицензии |
| `QML_PORTING_ANALYSIS.md` | Куда и в каком порядке попадают будущие модули `Hyprstack.*` |
| `ACCEPTANCE_CRITERIA.md` | Критерии, для которых нужны описанные здесь цели, пути, файлы и логи |

---

## 7. Замечания по слиянию с исходным `windows/PROJECT_STRUCTURE.md`

- **Сохранено без потерь:** исходный английский текст (раздел 8) — целевая структура, границы и соглашения об именах. Все исходные каталоги (`app/`, `core/`, `platform/windows/`, `qml/components`, `qml/panels`, `qml/launcher`, `qml/settings`, `resources/`, `tests/`) присутствуют в объединённой структуре.
- **Адаптировано:** черновые пути `src/app`, `src/core`, `src/platform/win`, `src/qml`, `src/services/win`, `src/watchdog`, `assets/`, `third_party/` не используются; они заменены существующими каталогами ветки. `LICENSE` берётся из корня репозитория, а не дублируется в `windows/`.
- **Добавлено:** `CMakePresets.json`, `THIRD_PARTY.md`, `LICENSES/`, `docs/`, `cmake/`, `packaging/`, `translations/`, уточнения внутри `app/`, `core/`, `platform/windows/`, `qml/`, `resources/windows/`, `tests/unit/`, `tests/fixtures/`.
- **`.gitignore`:** каталог `windows/` явно включён в отслеживаемые файлы; общие правила для build-каталогов, CMake-артефактов и временных файлов остаются активными. Новым файлам Windows-порта больше не требуется `git add -f`.
- **Не изменялось:** Linux-код (`shell/`, `native/`, `distribution/`, `third_party/`, `nix/`, корневой `CMakeLists.txt`), корневые `LICENSE`/`THIRD_PARTY.md`/README, ветка `main`.

---

## 8. Приложение: исходный текст `windows/PROJECT_STRUCTURE.md` (сохранён без изменений)

> Ниже дословно сохранён английский документ, существовавший в ветке `windows-port` до объединения. Его структура расширена в разделе 2, а правила учтены в разделах 1–6.

````markdown
# Planned Windows Project Structure

This is a target layout, not a list of files that already exist. Directories will be created as implementation begins.

```text
repository-root/
├── windows/
│   ├── README.md
│   ├── ARCHITECTURE.md
│   ├── PROJECT_STRUCTURE.md
│   ├── CMakeLists.txt              # future: Windows-specific build entry
│   ├── app/                        # future: application entry point and lifecycle
│   ├── core/                       # future: configuration, logging, shared models
│   ├── platform/
│   │   └── windows/                # future: Win32 / WinRT / COM adapters
│   ├── qml/                        # future: Qt Quick interface
│   │   ├── components/             # future: reusable controls
│   │   ├── panels/                 # future: panel surfaces
│   │   ├── launcher/               # future: application launcher
│   │   └── settings/               # future: settings UI
│   ├── resources/                  # future: icons, fonts and bundled assets
│   └── tests/                      # future: unit and Windows integration tests
│
├── shell/                          # upstream Linux/Hyprland source; preserve
├── native/                         # upstream native Linux plugins; preserve
├── distribution/                   # upstream Linux packaging; preserve
├── third_party/                    # upstream dependencies; audit before reuse
├── docs/                           # repository-level documentation and media
├── CMakeLists.txt                  # existing upstream Linux build; do not repurpose
└── ...
```

## Boundaries

- The repository-root `CMakeLists.txt` currently belongs to the upstream Linux build.
- The future Windows build should have its own entry point at `windows/CMakeLists.txt`.
- Windows-specific source files should remain under `windows/`.
- Shared assets or code may move to a common location only after reuse, licensing and cross-platform behavior have been verified.
- Do not copy entire Linux modules into the Windows tree merely because their names appear relevant.

## Naming conventions

Use clear, platform-neutral names for portable core concepts and put Windows-specific implementation details under `platform/windows/`.

Prefer small modules with one responsibility. Keep QML presentation separate from system integration and application lifecycle code.
````
