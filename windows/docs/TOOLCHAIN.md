# Тулчейн Windows-порта Hyprora — результат проверки P0

**Дата проверки:** 15.12.2026 (повторная проверка после установки Qt)  
**Ветка:** `windows-port`  
**Статус:** **P0 не завершён успешно; P1 не готов.** Qt 6.12.1 установлен в `C:\Qt`, но только с kit **`mingw_64`**. Комплект **`msvc2022_64` отсутствует**, поэтому сборка временного Qt Quick/QML-проекта через CMake + Ninja + MSVC завершилась ошибкой. Приложение не собрано и не запускалось. Дополнительные компоненты не устанавливались.

**Обозначения:** FOUND — найдено и проверено; MISSING — отсутствует; UNKNOWN — проверить невозможно (нет компонента или стенда); FAIL — проверка выполнена с отрицательным результатом.

---

## 1. Краткий итог проверки Qt

| Проверка | Статус | Фактический результат |
|---|---|---|
| Установленная версия Qt | FOUND | `6.12.1` (`qmake -query QT_VERSION`, `qtpaths --qt-version`) |
| Фактический путь установки | FOUND | `C:\Qt\6.12.1\mingw_64` (`QT_INSTALL_PREFIX:C:/Qt/6.12.1/mingw_64`), `QMAKE_XSPEC:win32-g++` |
| Комплект `msvc2022_64` | **MISSING** | В `C:\Qt\6.12.1` присутствует только каталог `mingw_64`; каталога `msvc2022_64` и других MSVC-kit нет. В `InstallationLog.txt` установлен компонент `qt.qt6.6121.win64_mingw` (Qt для MinGW 15.1.0 64-bit), MSVC-компонент Qt не устанавливался |
| Модули Core, Gui, Qml, Quick, Test | FOUND (только в `mingw_64`) | Все пять модулей присутствуют в `mingw_64`: есть CMake-конфиги, DLL (`Qt6Core.dll`, `Qt6Gui.dll`, `Qt6Qml.dll`, `Qt6Quick.dll`, `Qt6Test.dll`) и библиотеки `libQt6*.a`; для MSVC-сборки непригодны |
| `Qt6Config.cmake` | FOUND (только в `mingw_64`) | `C:\Qt\6.12.1\mingw_64\lib\cmake\Qt6\Qt6Config.cmake`; второго файла в `C:\Qt` нет |
| `qmake` | FOUND (только в `mingw_64`) | `C:\Qt\6.12.1\mingw_64\bin\qmake.exe`, версия Qt `6.12.1`; в `PATH` не входит |
| `qtpaths` | FOUND (только в `mingw_64`) | `C:\Qt\6.12.1\mingw_64\bin\qtpaths.exe`, версия `6.12.1`; в `PATH` не входит |
| `windeployqt` | FOUND (только в `mingw_64`) | `C:\Qt\6.12.1\mingw_64\bin\windeployqt.exe`, версия `6.12.1`; в `PATH` не входит |
| `qmllint` | FOUND (только в `mingw_64`) | `C:\Qt\6.12.1\mingw_64\bin\qmllint.exe`, `qmllint 6.12.1`; в `PATH` не входит |
| `qmlformat` | FOUND (только в `mingw_64`) | `C:\Qt\6.12.1\mingw_64\bin\qmlformat.exe`, `qmlformat 6.12.1`; в `PATH` не входит |
| `qmlcachegen` | FOUND (только в `mingw_64`) | `C:\Qt\6.12.1\mingw_64\bin\qmlcachegen.exe`, `qmlcachegen 6.12.1`; в `PATH` не входит |
| CMake `find_package(Qt6 REQUIRED COMPONENTS Core Gui Qml Quick Test)` с MSVC | FAIL для целевой конфигурации | Без указания пути CMake Qt не находит (код 1). С `CMAKE_PREFIX_PATH=C:/Qt/6.12.1/mingw_64` находит `Qt6 6.12.1`, но это **MinGW-kit**, а не `msvc2022_64` |
| Сборка временного Qt Quick/QML-проекта через CMake + Ninja + MSVC | **FAIL** | Configure прошёл (код 0), но компиляция `cl.exe` завершилась ошибкой C1189; сборка остановлена с кодом 1. Причина: используются заголовки и mkspecs MinGW-kit (`mkspecs/win32-g++`) вместо MSVC-kit |
| Запуск приложения и открытие QML-окна | UNKNOWN / не выполнялось | Исполняемый файл не создан из-за ошибки сборки; фактическое открытие QML-окна не подтверждено |
| Совместимость Qt `msvc2022_64` с MSVC 14.44 и Windows SDK 10.0.26100.0 | UNKNOWN | Проверить невозможно: комплект `msvc2022_64` не установлен |

---

## 2. Проверенная нативная конфигурация (без Qt)

Эти компоненты проверены ранее и остаются доступными:

| Компонент | Статус | Значение |
|---|---|---|
| ОС | FOUND | Windows 11 Enterprise `10.0.26200`, x64 (Windows 10 22H2 не проверялась) |
| Visual Studio Build Tools 2022 | FOUND | `17.14.45`, `C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools` |
| MSVC x64 | FOUND | Toolset `14.44.35207`, `cl.exe` `19.44.35230` для x64; после `vcvars64.bat` |
| Windows SDK | FOUND | `10.0.26100.0`; проверены `windows.h`, `shellapi.h`, `winuser.h`, `winrt\Windows.Foundation.h`, `shell32.lib`, `user32.lib`, `gdi32.lib`, `ucrt.lib`, `rc.exe`, `mt.exe` |
| CMake (Build Tools) | FOUND | `3.31.6-msvc6`; после `vcvars64.bat` |
| Ninja (Build Tools) | FOUND | `1.12.1`; после `vcvars64.bat` |
| MSBuild / `link` / `dumpbin` | FOUND | MSBuild `17.14.60.43110`; `link` `14.44.35230.0`; `dumpbin.exe` в каталоге MSVC |
| Smoke-сборка C++20 без Qt | FOUND (ранее проверено) | Временный проект с `windows.h`/`shellapi.h` и линковкой `shell32`/`user32` собран и запущен с кодом 0 |
| Права процесса | FOUND | `IsAdmin=False` |
| Дисплей | FOUND | 1 дисплей `1920x1080`, рабочая область `1920x1032`; второй дисплей с другим DPI не подтверждён |

Дополнительно в `C:\Qt\Tools` установлены собственные CMake `3.30.5`, Ninja `1.12.1`, MinGW `15.1.0 64-bit` и Qt Creator `21.0.0`. В проверке использовались CMake и Ninja из Build Tools; MinGW-компилятор для целевой сборки не применялся.

---

## 3. Детали проверки Qt

### 3.1. Версия и путь

```text
qmake -query QT_VERSION        -> 6.12.1
qmake -query QT_INSTALL_PREFIX -> C:/Qt/6.12.1/mingw_64
qmake -query QMAKE_XSPEC       -> win32-g++
qtpaths --qt-version           -> 6.12.1
qtpaths --query QT_INSTALL_PREFIX -> C:/Qt/6.12.1/mingw_64
```

Содержимое `C:\Qt\6.12.1`: только каталог `mingw_64` и файл `sha1s.txt`. Каталог `msvc2022_64` отсутствует. Поиск по `C:\Qt` находит единственный `Qt6Config.cmake` — внутри `mingw_64`.

### 3.2. Модули в `mingw_64`

| Модуль | CMake-конфиг | DLL | Библиотека MinGW | Пригодность для MSVC |
|---|---|---|---|---|
| Core | `Qt6CoreConfig.cmake` — есть | `Qt6Core.dll` — есть | `libQt6Core.a` — есть | Нет (MinGW ABI) |
| Gui | `Qt6GuiConfig.cmake` — есть | `Qt6Gui.dll` — есть | `libQt6Gui.a` — есть | Нет (MinGW ABI) |
| Qml | `Qt6QmlConfig.cmake` — есть | `Qt6Qml.dll` — есть | `libQt6Qml.a` — есть | Нет (MinGW ABI) |
| Quick | `Qt6QuickConfig.cmake` — есть | `Qt6Quick.dll` — есть | `libQt6Quick.a` — есть | Нет (MinGW ABI) |
| Test | `Qt6TestConfig.cmake` — есть | `Qt6Test.dll` — есть | `libQt6Test.a` — есть | Нет (MinGW ABI) |

В `mingw_64` также установлены дополнительные компоненты (Qt Quick Controls 2, Network, Sql, Svg, ShaderTools, Charts, Multimedia, Quick3D и др.), но они относятся к MinGW-kit и для целевой конфигурации `msvc2022_64` не считаются доступными.

### 3.3. Проверка CMake `find_package`

Временный `CMakeLists.txt`:

```cmake
cmake_minimum_required(VERSION 3.24)
project(HyproraP0FindQt LANGUAGES CXX)
find_package(Qt6 REQUIRED COMPONENTS Core Gui Qml Quick Test)
message(STATUS "Qt6_FOUND=${Qt6_FOUND} Qt6_VERSION=${Qt6_VERSION} Qt6_DIR=${Qt6_DIR}")
```

Результаты после `vcvars64.bat` (компилятор MSVC 19.44.35230.0, генератор Ninja):

- **Без `CMAKE_PREFIX_PATH`**: configure завершился с кодом 1 — `Qt6` не найден (Qt не прописан в `PATH` и переменных окружения `QT*`/`QML*` нет).
- **С `-DCMAKE_PREFIX_PATH=C:/Qt/6.12.1/mingw_64`**: configure завершился с кодом 0 и вывел:

```text
Qt6_FOUND=1 Qt6_VERSION=6.12.1 Qt6_DIR=C:/Qt/6.12.1/mingw_64/lib/cmake/Qt6
```

  Это означает лишь то, что CMake обнаружил **MinGW-kit** Qt 6.12.1. Для целевой конфигурации `msvc2022_64` результат не является успешным: `Qt6_FOUND=1` не гарантирует совместимость ABI и kit.

### 3.4. Попытка сборки временного Qt Quick/QML-проекта

Проект создан **вне репозитория**: `C:\Users\hlepnik\AppData\Local\Temp\opencode\hyprora-p0-qtsmoke`.  
Состав: `CMakeLists.txt`, `main.cpp`, `Main.qml` (минимальное `Window` с `Rectangle` и `Text`), используется `qt_add_executable`, `qt_add_qml_module(URI Hyprora.P0Smoke VERSION 1.0 QML_FILES Main.qml)`, линковка с `Qt6::Core`, `Qt6::Gui`, `Qt6::Qml`, `Qt6::Quick`; `Qt6::Test` проверяется через `find_package`.

Команды (в `cmd` после `vcvars64.bat`):

```bat
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH=C:/Qt/6.12.1/mingw_64
cmake --build build
```

Фактический результат:

- Configure: **код 0**; CMake определил `MSVC 19.44.35230.0`, сгенерировал Ninja-проект. Шаги `qmlimportscanner`, `moc`, `rcc`, `qmlcachegen`, `qmltyperegistrar` выполнились бинарниками из `C:\Qt\6.12.1\mingw_64\bin`.
- Build: **код 1**. Компиляция `main.cpp` и сгенерированных QML-файлов через `cl.exe` упала с ошибкой:

```text
C:\Qt\6.12.1\mingw_64\include\QtCore/qcompilerdetection.h(1369):
fatal error C1189: #error:  "Qt requires a C++17 compiler, and a suitable value for __cplusplus.
On MSVC, you must pass the /Zc:__cplusplus option to the compiler."
```

Причина: для сборки MSVC был указан MinGW-kit Qt. Его `mkspecs/win32-g++` не передаёт MSVC-опцию `/Zc:__cplusplus`, а импортируемые библиотеки `libQt6*.a` собраны для MinGW и несовместимы с компоновщиком MSVC. Исправлять это обходными флагами или смешивать MinGW и MSVC нельзя — требуется установка отдельного комплекта `msvc2022_64`.

- Запуск приложения: **не выполнялся**, так как `HyproraP0QtSmoke.exe` не создан. Открытие QML-окна не подтверждено (UNKNOWN).

---

## 4. Команды проверки (воспроизводимо)

### 4.1. Версии Qt и инструментов (cmd/PowerShell)

```powershell
$qt = 'C:\Qt\6.12.1\mingw_64\bin'
& "$qt\qmake.exe" -query QT_VERSION
& "$qt\qmake.exe" -query QT_INSTALL_PREFIX
& "$qt\qmake.exe" -query QMAKE_XSPEC
& "$qt\qtpaths.exe" --qt-version
& "$qt\qmllint.exe" --version
& "$qt\qmlformat.exe" --version
& "$qt\qmlcachegen.exe" --version
& "$qt\windeployqt.exe" --version
Get-ChildItem 'C:\Qt\6.12.1' -Directory | Select-Object -ExpandProperty FullName
Test-Path 'C:\Qt\6.12.1\msvc2022_64\lib\cmake\Qt6\Qt6Config.cmake'
```

### 4.2. Нативное окружение (cmd)

```bat
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
cl
cmake --version
ninja --version
```

### 4.3. Проверка CMake для целевого kit (после установки `msvc2022_64`)

```bat
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug ^
  -DCMAKE_PREFIX_PATH=C:/Qt/6.12.1/msvc2022_64
cmake --build build
```

Ожидаемый путь kit после установки: `C:\Qt\6.12.1\msvc2022_64` (фактический путь проверить и зафиксировать).

---

## 5. Что необходимо установить (после отдельного согласования)

1. **Qt 6.12.1 → компонент «MSVC 2022 64-bit»** (пакет установщика `qt.qt6.6121.win64_msvc2022_64`) через уже установленный `C:\Qt\MaintenanceTool.exe`. Это добавит kit `C:\Qt\6.12.1\msvc2022_64` с модулями Core, Gui, Qml, Quick, Test и инструментами (`qmake`, `qtpaths`, `windeployqt`, `qmllint`, `qmlformat`, `qmlcachegen` и др.) для MSVC-сборки.
2. **Ничего не менять в существующем MinGW-kit и не переходить на MinGW** в качестве целевой конфигурации: архитектура и `windows/QT_DEPENDENCIES.md` фиксируют `msvc2022_64` + MSVC v143 x64.
3. Дополнительные Qt-модули и Linux-зависимости upstream (`DBus`, `PkgConfig`, `libqalculate`, PipeWire, Aubio, Cava, `sensorslib`, `LayerShellQt`) на этапе P0/P1 не устанавливать.
4. После установки MSVC-kit повторить проверки из раздела 4 с путём `C:/Qt/6.12.1/msvc2022_64`: `find_package`, сборку временного Qt Quick/QML-проекта, запуск и подтверждение открытия QML-окна.

---

## 6. Выявленные ограничения и проблемы

1. **Блокер P0/P1:** установлен только MinGW-kit Qt `6.12.1` (`mingw_64`); требуемый kit `msvc2022_64` отсутствует.
2. **Сборка CMake + Ninja + MSVC не проходит** с MinGW-kit (ошибка C1189); смешивать kit нельзя.
3. **Запуск приложения не проверялся** — исполняемый файл не создан; QML-окно не подтверждено.
4. **Qt и его `bin` не прописаны в `PATH`**; CMake без `CMAKE_PREFIX_PATH` Qt не видит. После установки корректного kit путь нужно передавать явно или через `CMakePresets.json`.
5. **Проверка выполнена на Windows 11**, не на Windows 10 22H2; второй дисплей с другим DPI не подтверждён; процесс без прав администратора.
6. Ранее найденный `PySide6 6.9.3` в постороннем venv и запись реестра `HKCU\SOFTWARE\QtProject` (`qtVersion=5.15.16`) по-прежнему не являются тулчейном проекта.
7. Файл назван `TOOLCHAIN.md`; в существующих документах встречается `windows/docs/toolchain.md` (на Windows это один путь, на регистрозависимых системах — разные).

---

## 7. Готовность к P1

**P1 НЕ ГОТОВ (BLOCKED).**

Нативный тулчейн MSVC 2022 x64 + Windows SDK `10.0.26100.0` + CMake 3.31.6 + Ninja 1.12.1 исправен (подтверждено smoke-сборкой без Qt), но минимальный Qt Quick/QML-проект с ним **не собирается и не запускается**, потому что отсутствует Qt kit `msvc2022_64`.

Условия перехода к P1 после согласования установки:

- [ ] Установлен компонент Qt 6.12.1 **MSVC 2022 64-bit**, каталог `C:\Qt\6.12.1\msvc2022_64` существует;
- [ ] `qmake -query QMAKE_XSPEC` для этого kit соответствует MSVC (`win32-msvc`), путь указывает на `msvc2022_64`;
- [ ] `find_package(Qt6 REQUIRED COMPONENTS Core Gui Qml Quick Test)` с `CMAKE_PREFIX_PATH=C:/Qt/6.12.1/msvc2022_64` и компилятором MSVC проходит успешно;
- [ ] временный Qt Quick/QML-проект собирается через CMake + Ninja + MSVC с кодом 0;
- [ ] приложение запускается и фактически открывает QML-окно;
- [ ] реальные версия/путь kit и результаты проверок зафиксированы в этом документе;
- [ ] только после этого создаются `windows/CMakeLists.txt`, `windows/CMakePresets.json` и исходники P1.

---

## 8. Связанные документы

- `windows/QT_DEPENDENCIES.md` — требования к Qt, модулям и тулчейну.
- `windows/PROTOTYPE_PLAN.md` — этапы P0–P4 и шлюз P5.
- `windows/PROJECT_STRUCTURE.md` — будущая структура `windows/`, включая `windows/docs/`.
- `windows/ACCEPTANCE_CRITERIA.md` — критерии AC-A (сборка и тулчейн) и остальные группы приёмки.
