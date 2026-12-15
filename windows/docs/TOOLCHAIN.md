# Тулчейн Windows-порта Hyprora — результат проверки P0

**Дата проверки:** 15.12.2026 (повторная проверка после переустановки Qt с комплектом MSVC 2022 64-bit)  
**Ветка:** `windows-port`  
**Статус:** **P0 по тулчейну завершён успешно; P1 разблокирован.** Qt `6.12.1` установлен в `C:\Qt\6.12.1\msvc2022_64`; временный минимальный проект на C++20 / Qt Quick / QML (`qt_add_qml_module`) сконфигурирован, собран и запущен через CMake + Ninja + MSVC 2022 x64. Настоящее QML-окно открылось и отрисовалось. Комплект `mingw_64` в `C:\Qt\6.12.1` отсутствует и нигде не использовался.

**Обозначения:** FOUND — найдено и проверено; MISSING — отсутствует; FAIL — проверка выполнена с отрицательным результатом.

---

## 1. Краткий итог проверки

| Проверка | Статус | Фактический результат |
|---|---|---|
| Каталог `C:\Qt\6.12.1\msvc2022_64` | FOUND | Существует; в `C:\Qt\6.12.1` находятся только `msvc2022_64` и `sha1s.txt`, каталога `mingw_64` нет |
| Версия Qt | FOUND | `6.12.1` (`qmake -query QT_VERSION`, `qtpaths --qt-version`, `qmllint 6.12.1`, `qmlformat 6.12.1`, `qmlcachegen 6.12.1`, `windeployqt 6.12.1`, версия DLL `6.12.1.0`) |
| Путь установки kit | FOUND | `QT_INSTALL_PREFIX = C:/Qt/6.12.1/msvc2022_64`, `QMAKE_XSPEC = win32-msvc` |
| `Qt6Config.cmake` | FOUND | `C:\Qt\6.12.1\msvc2022_64\lib\cmake\Qt6\Qt6Config.cmake` |
| Модуль Core | FOUND | `lib/cmake/Qt6Core/Qt6CoreConfig.cmake`, `bin/Qt6Core.dll`, `lib/Qt6Core.lib` |
| Модуль Gui | FOUND | `lib/cmake/Qt6Gui/Qt6GuiConfig.cmake`, `bin/Qt6Gui.dll`, `lib/Qt6Gui.lib` |
| Модуль Qml | FOUND | `lib/cmake/Qt6Qml/Qt6QmlConfig.cmake`, `bin/Qt6Qml.dll`, `lib/Qt6Qml.lib` |
| Модуль Quick | FOUND | `lib/cmake/Qt6Quick/Qt6QuickConfig.cmake`, `bin/Qt6Quick.dll`, `lib/Qt6Quick.lib` |
| Модуль Test | FOUND | `lib/cmake/Qt6Test/Qt6TestConfig.cmake`, `bin/Qt6Test.dll`, `lib/Qt6Test.lib` |
| `qmllint` | FOUND | `C:\Qt\6.12.1\msvc2022_64\bin\qmllint.exe`, вывод `qmllint 6.12.1` |
| `qmlformat` | FOUND | `C:\Qt\6.12.1\msvc2022_64\bin\qmlformat.exe`, вывод `qmlformat 6.12.1` |
| `qmlcachegen` | FOUND | `C:\Qt\6.12.1\msvc2022_64\bin\qmlcachegen.exe`, вывод `qmlcachegen 6.12.1` |
| `windeployqt` | FOUND | `C:\Qt\6.12.1\msvc2022_64\bin\windeployqt.exe`, вывод `6.12.1` |
| CMake configure (`find_package(Qt6 6.12.1 REQUIRED COMPONENTS Core Gui Qml Quick Test)`) | PASS | Код 0; CMake 3.31.6-msvc6, генератор Ninja 1.12.1, компилятор MSVC 19.44.35230.0 (toolset 14.44.35207), `Qt6_FOUND=1`, `Qt6_VERSION=6.12.1` |
| Компиляция и линковка smoke-проекта | PASS | Код 0; 19 шагов Ninja; все исходники, `qmlcachegen`, `moc`, `rcc`, `qmltyperegistrar` отработали бинарниками из `msvc2022_64`; создан `HyproraP0QtSmoke.exe` |
| Запуск и открытие настоящего QML-окна | PASS | Код 0; корневой объект `Main_QMLTYPE_0` загружен; `visible=1 exposed=1`, окно `640x400`, заголовок `Hyprora P0 Qt 6.12.1 MSVC Smoke`; снимок окна `640x400` сохранён и визуально подтверждён |
| Отсутствие зависимостей от `mingw_64` | PASS | В `build.ninja` 0 упоминаний `mingw` и 44 упоминания `msvc2022_64`; все импорты exe и инструменты Qt — из `C:\Qt\6.12.1\msvc2022_64` |
| Совместимость `msvc2022_64` с MSVC 14.44 и Windows SDK 10.0.26100.0 | PASS | Сборка и запуск подтверждены |

---

## 2. Нативная конфигурация (без изменений)

| Компонент | Статус | Значение |
|---|---|---|
| ОС | FOUND | Windows 11 Enterprise `10.0.26200`, x64 (Windows 10 22H2 не проверялась) |
| Visual Studio Build Tools 2022 | FOUND | `17.14.45`, `C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools` |
| MSVC x64 | FOUND | Toolset `14.44.35207`, `cl.exe` `19.44.35230` для x64; после `vcvars64.bat` |
| Windows SDK | FOUND | `10.0.26100.0`; `rc.exe`, `mt.exe`, libs задействованы при линковке smoke-проекта |
| CMake (Build Tools) | FOUND | `3.31.6-msvc6`; после `vcvars64.bat` |
| Ninja (Build Tools) | FOUND | `1.12.1`; после `vcvars64.bat` |
| Права процесса | FOUND | `IsAdmin=False` |
| Дисплей | FOUND | 1 дисплей `1920x1080`, рабочая область `1920x1032`; второй дисплей с другим DPI не подтверждён |

В `C:\Qt\Tools` установлены `CMake_64`, `Ninja`, `QtCreator`, `sdktool`. MinGW-компилятор в проверке не применялся; `C:\Qt\6.12.1\mingw_64` отсутствует.

---

## 3. Детали проверки Qt `msvc2022_64`

### 3.1. Версия, путь и инструменты

```text
qmake -query QT_VERSION            -> 6.12.1
qmake -query QT_INSTALL_PREFIX     -> C:/Qt/6.12.1/msvc2022_64
qmake -query QMAKE_XSPEC           -> win32-msvc
qtpaths --qt-version               -> 6.12.1
qmllint --version                  -> qmllint 6.12.1
qmlformat --version                -> qmlformat 6.12.1
qmlcachegen --version              -> qmlcachegen 6.12.1
windeployqt --version              -> 6.12.1
(Get-Item Qt6Core.dll).VersionInfo -> FileVersion 6.12.1.0, ProductVersion 6.12.1.0
```

Содержимое `C:\Qt\6.12.1`: только `msvc2022_64` и `sha1s.txt`.

### 3.2. Модули и CMake-конфиги

| Модуль | CMake-конфиг в `lib/cmake` | DLL в `bin` | Импорт-библиотека в `lib` |
|---|---|---|---|
| Core | `Qt6Core/Qt6CoreConfig.cmake` | `Qt6Core.dll` | `Qt6Core.lib` |
| Gui | `Qt6Gui/Qt6GuiConfig.cmake` | `Qt6Gui.dll` | `Qt6Gui.lib` |
| Qml | `Qt6Qml/Qt6QmlConfig.cmake` | `Qt6Qml.dll` | `Qt6Qml.lib` |
| Quick | `Qt6Quick/Qt6QuickConfig.cmake` | `Qt6Quick.dll` | `Qt6Quick.lib` |
| Test | `Qt6Test/Qt6TestConfig.cmake` | `Qt6Test.dll` | `Qt6Test.lib` |

Дополнительно в kit присутствуют `Qt6`, `Qt6QuickControls2`, `Qt6Widgets` и другие модули, а также QML-импорты в `qml/` (включая `QtQuick`, `QtQuick/Controls`, `QtQuick/Window`). Для P0 использованы только Core, Gui, Qml, Quick и Test.

### 3.3. Временный smoke-проект (вне репозитория)

Расположение: `C:\Users\hlepnik\AppData\Local\Temp\opencode\hyprora-p0-qtsmoke-msvc`.

Состав:
- `CMakeLists.txt` — `cmake_minimum_required(VERSION 3.24)`, `project(HyproraP0QtSmoke LANGUAGES CXX)`, `CMAKE_CXX_STANDARD 20`, `find_package(Qt6 6.12.1 REQUIRED COMPONENTS Core Gui Qml Quick Test)`, `qt_standard_project_setup(REQUIRES 6.12)`, `qt_add_executable`, `qt_add_qml_module(URI Hyprora.P0Smoke VERSION 1.0 QML_FILES Main.qml)`, линковка с `Qt6::Core`, `Qt6::Gui`, `Qt6::Qml`, `Qt6::Quick`, `Qt6::Test`;
- `main.cpp` — `QGuiApplication`, `QQmlApplicationEngine::loadFromModule("Hyprora.P0Smoke", "Main")`, проверка корневого `QQuickWindow`, захват окна через `QQuickWindow::grabWindow()` и вывод состояния окна;
- `Main.qml` — `Window` `640x400` с `Rectangle` и `Text`.

Configure (после `vcvars64.bat`, MSVC 19.44.35230.0, Ninja):

```bat
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release ^
  -DCMAKE_PREFIX_PATH=C:/Qt/6.12.1/msvc2022_64
```

Ключевые строки вывода (код 0):

```text
-- The CXX compiler identification is MSVC 19.44.35230.0
-- Qt6_FOUND=1 Qt6_VERSION=6.12.1 Qt6_DIR=C:/Qt/6.12.1/msvc2022_64/lib/cmake/Qt6
-- Qt6Core_DIR=C:/Qt/6.12.1/msvc2022_64/lib/cmake/Qt6Core
-- Qt6Gui_DIR=C:/Qt/6.12.1/msvc2022_64/lib/cmake/Qt6Gui
-- Qt6Qml_DIR=C:/Qt/6.12.1/msvc2022_64/lib/cmake/Qt6Qml
-- Qt6Quick_DIR=C:/Qt/6.12.1/msvc2022_64/lib/cmake/Qt6Quick
-- Qt6Test_DIR=C:/Qt/6.12.1/msvc2022_64/lib/cmake/Qt6Test
-- Configuring done (4.6s)
-- Generating done (0.2s)
```

Предупреждение `Could NOT find WrapVulkanHeaders (missing: Vulkan_INCLUDE_DIR)` не является блокирующим: Qt Quick собрался и работает через доступный RHI-бэкенд.

Сборка (`cmake --build build --verbose`), код 0:
- `cl.exe` из `VC/Tools/MSVC/14.44.35207/bin/Hostx64/x64` с `/std:c++20`, `/Zc:__cplusplus`, `/permissive-`, `/utf-8`;
- include-пути только из `C:\Qt\6.12.1\msvc2022_64\include` и `mkspecs\win32-msvc`;
- `qmlcachegen.exe`, `moc.exe`, `rcc.exe`, `qmltyperegistrar.exe`, `cmake_automoc_parser.exe` — из `C:\Qt\6.12.1\msvc2022_64\bin`;
- линковка с `C:\Qt\6.12.1\msvc2022_64\lib\Qt6Quick.lib`, `Qt6Test.lib`, `Qt6Gui.lib`, `Qt6Qml.lib`, `Qt6Core.lib` и системными `d3d11.lib`, `dxgi.lib`, `shell32.lib` и др.;
- результат: `build\HyproraP0QtSmoke.exe` (48 128 байт).

Проверка отсутствия MinGW: в `build\build.ninja` — 0 вхождений `mingw` и 44 вхождения `msvc2022_64`.

### 3.4. Запуск и подтверждение QML-окна

Запуск из `build` с добавлением `C:\Qt\6.12.1\msvc2022_64\bin` в `PATH` (Qt в системный `PATH` не прописан). Код возврата **0**, вывод:

```text
QML root object loaded: Main_QMLTYPE_0
visible=1 exposed=1 size=640x400 title="Hyprora P0 Qt 6.12.1 MSVC Smoke" grab=640x400 saved=1 path=p0_qml_window.png
```

Сохранённый снимок `build\p0_qml_window.png` (12 422 байта, `640x400`) открыт и визуально проверен: отрисовано окно с тёмным фоном и текстом «Hyprora P0 — Qt Quick / QML 6.12.1 msvc2022_64». Это подтверждает, что настоящее QML-окно не только создано, но и отрисовано GPU/RHI-бэкендом.

---

## 4. Команды проверки (воспроизводимо)

### 4.1. Версии Qt и инструментов (PowerShell)

```powershell
$bin = 'C:\Qt\6.12.1\msvc2022_64\bin'
& "$bin\qmake.exe" -query QT_VERSION
& "$bin\qmake.exe" -query QT_INSTALL_PREFIX
& "$bin\qmake.exe" -query QMAKE_XSPEC
& "$bin\qtpaths.exe" --qt-version
& "$bin\qmllint.exe" --version
& "$bin\qmlformat.exe" --version
& "$bin\qmlcachegen.exe" --version
& "$bin\windeployqt.exe" --version
Test-Path 'C:\Qt\6.12.1\msvc2022_64\lib\cmake\Qt6\Qt6Config.cmake'
Get-ChildItem 'C:\Qt\6.12.1' -Directory | Select-Object -ExpandProperty Name
```

### 4.2. Нативное окружение (cmd)

```bat
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
cmake --version
ninja --version
```

### 4.3. Сборка и запуск smoke-проекта (cmd после `vcvars64.bat`)

```bat
cd /d C:\Users\hlepnik\AppData\Local\Temp\opencode\hyprora-p0-qtsmoke-msvc
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release ^
  -DCMAKE_PREFIX_PATH=C:/Qt/6.12.1/msvc2022_64
cmake --build build
set "PATH=C:\Qt\6.12.1\msvc2022_64\bin;%PATH%"
build\HyproraP0QtSmoke.exe
```

---

## 5. Ограничения и замечания

1. Qt `bin` не входит в системный `PATH`; путь `C:\Qt\6.12.1\msvc2022_64` нужно передавать через `CMAKE_PREFIX_PATH` (в будущем — `windows/CMakePresets.json`), а для запуска добавлять `C:\Qt\6.12.1\msvc2022_64\bin` в `PATH` или разворачивать DLL через `windeployqt`.
2. Проверка выполнена на Windows 11 без прав администратора; Windows 10 22H2 и второй дисплей с другим DPI не проверялись (остаётся ограничением приёмки P1/P4).
3. `windeployqt` проверен только на наличие и версию; упаковка/деплой в P0 не требовались.
4. Ранее найденный `PySide6 6.9.3` в постороннем venv и запись реестра `HKCU\SOFTWARE\QtProject` (`qtVersion=5.15.16`) не являются тулчейном проекта.
5. Файл назван `TOOLCHAIN.md`; в существующих документах встречается `windows/docs/toolchain.md` (на Windows это один путь, на регистрозависимых системах — разные).

---

## 6. Готовность к P1

**P0 (проверка тулчейна и smoke-сборка) ЗАВЕРШЁН. P1 РАЗБЛОКИРОВАН.**

Выполнены все условия перехода:

- [x] Установлен компонент Qt 6.12.1 **MSVC 2022 64-bit**, каталог `C:\Qt\6.12.1\msvc2022_64` существует, `mingw_64` отсутствует;
- [x] `qmake -query QMAKE_XSPEC` = `win32-msvc`, `QT_INSTALL_PREFIX` = `C:/Qt/6.12.1/msvc2022_64`;
- [x] `find_package(Qt6 6.12.1 REQUIRED COMPONENTS Core Gui Qml Quick Test)` с `CMAKE_PREFIX_PATH=C:/Qt/6.12.1/msvc2022_64` и MSVC проходит;
- [x] временный Qt Quick/QML-проект с `qt_add_qml_module` собирается через CMake + Ninja + MSVC с кодом 0;
- [x] приложение запускается и фактически открывает и отрисовывает QML-окно;
- [x] реальные версия/путь kit и результаты проверок зафиксированы в этом документе.

Следующий шаг — реализация P1 (`windows/CMakeLists.txt`, `windows/CMakePresets.json`, исходники каркаса и панели) по `windows/PROTOTYPE_PLAN.md`. Ограничения по мультимониторному DPI (нужен второй дисплей) остаются в силе и должны быть учтены в приёмке P1.

---

## 7. Связанные документы

- `windows/QT_DEPENDENCIES.md` — требования к Qt, модулям и тулчейну.
- `windows/PROTOTYPE_PLAN.md` — этапы P0–P4 и шлюз P5.
- `windows/PROJECT_STRUCTURE.md` — будущая структура `windows/`, включая `windows/docs/`.
- `windows/ACCEPTANCE_CRITERIA.md` — критерии AC-A (сборка и тулчейн) и остальные группы приёмки.
