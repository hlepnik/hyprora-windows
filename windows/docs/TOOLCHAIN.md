# Тулчейн Windows-порта Hyprora — результат проверки P0

**Дата проверки:** 15.12.2026  
**Ветка:** `windows-port` (HEAD на момент проверки: `009d27fbd3af5cbdc1a011dbe02cdf1b63be3e15`)  
**Статус:** проверка среды выполнения P0 завершена; **Qt SDK не установлен**, поэтому P1 (минимальный CMake-проект с Qt Quick/QML) пока **не готов к выполнению**. Установка компонентов не выполнялась.

**Обозначения:** FOUND — найдено и проверено; MISSING — отсутствует; UNKNOWN — проверить невозможно (нет компонента или стенда).

---

## 1. Проверенная конфигурация

Проверка выполнена на машине, на которой запущен агент (Windows, пользователь `hlepnik`), реальными командами, без установки или изменения компонентов.

| Компонент | Статус | Фактически проверенное значение | Комментарий |
|---|---|---|---|
| Операционная система | FOUND | Windows 11 Enterprise, версия `10.0.26200`, сборка `26200`, x64 | Целевая Windows 10 22H2 x64 на этой машине не проверялась (отдельный стенд) |
| Visual Studio | FOUND | Visual Studio Build Tools 2022 `17.14.45` (`17.14.37906.3`), путь `C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools` | Полная IDE Visual Studio не устанавливалась; Build Tools достаточно для CMake/Ninja/MSVC |
| Компилятор MSVC | FOUND | Toolset `14.44.35207`; `cl.exe` версии `19.44.35230` для x64 (`Hostx64\x64`) | x64-компилятор вызывается после `vcvars64.bat`; в `PATH` по умолчанию отсутствует |
| Компоновщик / MSBuild | FOUND | `link.exe` `14.44.35230.0`; MSBuild `17.14.60.43110`; `dumpbin.exe`, `nmake.exe` в каталоге MSVC | Доступны после `vcvars64.bat` |
| Windows SDK | FOUND | `10.0.26100.0` (пакет установки `10.1.26100.9457`) | Заголовки и x64-библиотеки проверены, см. раздел 2 |
| CMake | FOUND | `3.31.6-msvc6` внутри Build Tools | В `PATH` по умолчанию отсутствует; доступен после `vcvars64.bat`; выше минимума 3.24 |
| Ninja | FOUND | `1.12.1` внутри Build Tools | В `PATH` по умолчанию отсутствует; доступен после `vcvars64.bat` |
| Генератор Visual Studio 17 2022 | FOUND | `Visual Studio 17 2022` присутствует в списке генераторов CMake | Запасной вариант, если Ninja не подойдёт |
| Qt SDK (C++) | MISSING | Не установлен | Нет `Qt6Config.cmake`, `qmake.exe`, `qtpaths.exe`, `windeployqt.exe`; каталоги `C:\Qt`, `C:\Program Files\Qt`, `C:\Program Files (x86)\Qt`, `%USERPROFILE%\Qt`, `%LOCALAPPDATA%\Qt`, `%APPDATA%\Qt`, `D:\Qt` отсутствуют |
| Qt-модули (Core, Gui, Qml, Quick, Test) | MISSING | Не установлены | Ни один из обязательных модулей не найден; версию Qt зафиксировать нельзя |
| Qt-компилятор QML и утилиты (`qmllint`, `qmlformat`, `qmlcachegen`, `qmltc`, `qsb`, `windeployqt`, `qmlimportscanner`, `qmltyperegistrar`) | MISSING | Не найдены в составе Qt SDK и в `PATH` | Посторонние копии в venv PySide6 не считаются тулчейном C++/Qt (см. раздел 5) |
| Git | FOUND | `2.56.1.windows.2`, `C:\Program Files\Git\cmd\git.exe` | В сборке и рантайме прототипа не требуется |
| Python | FOUND | `3.12.7`, `C:\Users\hlepnik\AppData\Local\Programs\Python\Python312\python.exe` | В сборке и рантайме прототипа не требуется; может понадобиться только для `aqtinstall` |
| `aqtinstall` | MISSING | Не установлен | Пакет не входит в текущее окружение Python |
| Права процесса | FOUND | `IsAdmin=False` | Текущий процесс без повышения прав |
| Дисплей | FOUND | 1 дисплей: `1920x1080`, рабочая область `1920x1032` (масштаб 100 %) | Второй дисплей с другим DPI не подтверждён |
| Свободное место на дисках | FOUND | `C:` ~24.7 ГБ свободно из 467.1 ГБ; `D:` ~1.1 ГБ свободно из 4 ГБ | Установка Qt потребует нескольких ГБ на `C:` (или на другой диск) |

### 1.1. Совместимость конфигурации `msvc2022_64`

| Проверка | Статус | Результат |
|---|---|---|
| Нативный тулчейн MSVC 2022 x64 + Windows SDK + CMake + Ninja | FOUND (проверено smoke-сборкой) | Временный проект C++20 с `windows.h`, `shellapi.h` и линковкой `shell32.lib`/`user32.lib` собран и запущен с кодом 0 |
| CMake 3.31.6 + Ninja 1.12.1 + MSVC 14.44 | FOUND (проверено) | Configure и build временного проекта завершились успешно; CMake определил компилятор `MSVC 19.44.35230.0` |
| Наличие официального kit `msvc2022_64` для Qt 6.12.x | FOUND (по официальному репозиторию) | В `download.qt.io` в ветке `qt6_6121` присутствует пакет `qt.qt6.6121.win64_msvc2022_64`; это **кандидат на установку**, а не установленный Qt |
| Совместимость Qt 6.12.x `msvc2022_64` с MSVC `14.44.35207` и Windows SDK `10.0.26100.0` | UNKNOWN | Не проверялось: Qt не установлен; требуется установка после согласования и smoke-сборка |
| Совместимость `qt_add_qml_module` с CMake 3.31.6 и Ninja 1.12.1 | UNKNOWN | Не проверялось: Qt и QML-модули отсутствуют |
| Qt Quick/RHI/D3D11 на данной машине | UNKNOWN | Не проверялось: Qt не установлен |

---

## 2. Проверка Windows SDK `10.0.26100.0`

Подтверждено наличие файлов в `C:\Program Files (x86)\Windows Kits\10`:

- заголовки: `Include\10.0.26100.0\um\windows.h`, `shellapi.h`, `winuser.h`, `processthreadsapi.h`, `synchapi.h`, `winrt\Windows.Foundation.h`;
- x64-библиотеки: `Lib\10.0.26100.0\um\x64\shell32.lib`, `user32.lib`, `gdi32.lib`, `kernel32.lib`, `Lib\10.0.26100.0\ucrt\x64\ucrt.lib`;
- утилиты: `bin\10.0.26100.0\x64\rc.exe`, `mt.exe`.

Фактически выбранная `vcvars64.bat` версия SDK:

```text
VSCMD_VER=17.14.45
VCToolsVersion=14.44.35207
WindowsSDKVersion=10.0.26100.0\
Platform=x64
VSCMD_ARG_TGT_ARCH=x64
```

---

## 3. Qt: что проверено и чего нет

**Qt SDK не установлен.** Проверка выполнялась следующими способами:

- поиск каталогов установки Qt в типовых местах (`C:\Qt`, `C:\Program Files\Qt`, `C:\Program Files (x86)\Qt`, `%USERPROFILE%\Qt`, `%LOCALAPPDATA%\Qt`, `%APPDATA%\Qt`, `D:\Qt`) — не найдены;
- поиск по диску `C:` файлов `qmake.exe` и `Qt6Config.cmake` — не найдены;
- проверка `PATH`: `qmake`, `qmake6`, `qtpaths`, `qtpaths6`, `windeployqt`, `qmllint`, `qmlformat`, `qmlcachegen`, `qmltc`, `qsb`, `qml`, `qmlscene` отсутствуют;
- проверка переменных окружения с именами `QT*`/`QML*` — не заданы;
- проверка реестра установки Qt и списка установленных программ — Qt SDK не найден.

### 3.1. Обязательные модули (требуются для P1)

| Модуль | CMake-цель | Статус |
|---|---|---|
| Qt Core | `Qt6::Core` | MISSING |
| Qt Gui | `Qt6::Gui` | MISSING |
| Qt Qml | `Qt6::Qml` | MISSING |
| Qt Quick | `Qt6::Quick` | MISSING |
| Qt Test | `Qt6::Test` | MISSING |

### 3.2. Дополнительные модули

`QuickControls2`, `Network`, `Sql`, `ShaderTools`, `Concurrent`, `Svg`, `ImageFormats`, `LinguistTools` намеренно **не устанавливались** и не требуются для первого прототипа согласно `windows/QT_DEPENDENCIES.md`. Их статус — MISSING; это ожидаемо и не является блокером P1.

### 3.3. Проверка поиска Qt через CMake

Временный `CMakeLists.txt` с `find_package(Qt6 6.9 REQUIRED COMPONENTS Core Gui Qml Quick Test)` после `vcvars64.bat` ожидаемо завершился с ошибкой конфигурации:

```text
Could not find a package configuration file provided by "Qt6" (requested
version 6.9) with any of the following names:

  Qt6Config.cmake
  qt6-config.cmake

Add the installation prefix of "Qt6" to CMAKE_PREFIX_PATH or set "Qt6_DIR"
to a directory containing one of the above files.
```

---

## 4. Команды проверки (воспроизводимо)

Все команды выполняются в обычной консоли без прав администратора.

### 4.1. Инициализация окружения MSVC x64 и проверка версий (cmd)

```bat
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
cl
link
cmake --version
ninja --version
msbuild -version
where cl cmake ninja msbuild dumpbin rc
```

Ожидаемые фактические значения на 15.12.2026: `cl` 19.44.35230 x64 (toolset 14.44.35207), CMake 3.31.6-msvc6, Ninja 1.12.1, MSBuild 17.14.60.43110.

### 4.2. Проверка Windows SDK (PowerShell)

```powershell
$sdk = 'C:\Program Files (x86)\Windows Kits\10'
Get-ChildItem "$sdk\Include" -Directory | Select-Object -ExpandProperty Name
Get-ChildItem "$sdk\Lib" -Directory | Select-Object -ExpandProperty Name
Test-Path "$sdk\Include\10.0.26100.0\um\shellapi.h"
Test-Path "$sdk\Lib\10.0.26100.0\um\x64\shell32.lib"
```

### 4.3. Проверка Qt (PowerShell; после установки Qt)

```powershell
foreach ($t in 'qmake','qtpaths','windeployqt','qmllint','qmlformat','qmlcachegen','qmltc','qsb') {
  $c = Get-Command $t -ErrorAction SilentlyContinue
  if ($c) { "$t => $($c.Source)" } else { "$t => NOT FOUND" }
}
Test-Path 'C:\Qt\6.12.1\msvc2022_64\lib\cmake\Qt6\Qt6Config.cmake'
```

После установки Qt в `cmd` после `vcvars64.bat`:

```bat
set QT_PREFIX=C:\Qt\6.12.1\msvc2022_64
"%QT_PREFIX%\bin\qmake.exe" -query QT_VERSION
"%QT_PREFIX%\bin\qmake.exe" -query QT_INSTALL_PREFIX
"%QT_PREFIX%\bin\qtpaths.exe" --qt-version
"%QT_PREFIX%\bin\qmllint.exe" --version
dir "%QT_PREFIX%\lib\cmake\Qt6Quick\Qt6QuickConfig.cmake"
dir "%QT_PREFIX%\lib\cmake\Qt6Qml\Qt6QmlConfig.cmake"
dir "%QT_PREFIX%\lib\cmake\Qt6Test\Qt6TestConfig.cmake"
```

> Путь `C:\Qt\6.12.1\msvc2022_64` — **планируемый**; фактический путь и версия должны быть записаны здесь после установки. Команды выше после установки ещё не выполнялись.

---

## 5. Выявленные ограничения и посторонние компоненты

1. **Qt отсутствует** — единственный блокер P1. Ни версия Qt, ни состав модулей, ни наличие `qmllint`/`qmlformat`/`qmlcachegen` в составе Qt SDK не подтверждены.
2. **Проверка выполнена на Windows 11, не на Windows 10 22H2.** Целевая поддержка Windows 10 и совместимость Qt 6.12.x с ней по-прежнему не проверены на стенде.
3. **Один дисплей** `1920x1080` (100 %). Второй дисплей с другим масштабом для будущих проверок multi-DPI отсутствует/не подтверждён.
4. **Нет прав администратора** у текущего процесса. Установка Qt в `C:\Qt` или через Qt Online Installer может потребовать UAC-подтверждения; альтернатива — установка в пользовательский каталог (например, `%USERPROFILE%\Qt`) после отдельного согласования.
5. **Мало свободного места на `D:`** (~1.1 ГБ); для Qt следует использовать `C:` (~24.7 ГБ свободно) или освободить место.
6. **Инструменты VS не в `PATH` по умолчанию** — `cl`, `cmake`, `ninja`, `msbuild`, `dumpbin`, `rc` доступны только после `vcvars64.bat` / x64 Native Tools Command Prompt. Это не блокер, но должно быть отражено в инструкции сборки и `CMakePresets.json`.
7. **Найден PySide6 6.9.3 в постороннем окружении** (`C:\Users\hlepnik\Documents\pc link\pc_host\.venv\Lib\site-packages\PySide6`): там есть DLL Qt 6.9.3 и утилиты `qmllint.exe`, `qmlformat.exe`, `qmlcachegen.exe`, `qsb.exe` и др., но **нет** `Qt6Config.cmake`, `qmake.exe`, `qtpaths.exe`, `windeployqt.exe`, заголовков/`.lib` для MSVC. Это не Qt SDK и не может использоваться как тулчейн C++/Qt; в `PATH` эти файлы не входят.
8. **Запись в реестре `HKCU\SOFTWARE\QtProject` с `qtVersion=5.15.16`** относится к настройкам диалогов другого приложения и не является установленным Qt SDK.
9. **Официальный репозиторий Qt доступен** (`download.qt.io` отвечает HTTP 200); в ветке `qt6_6121` присутствует пакет `qt.qt6.6121.win64_msvc2022_64`. Это подтверждает доступность кандидата Qt 6.12.1, но не заменяет установку и smoke-сборку.
10. Файл назван `TOOLCHAIN.md` по заданию P0; в существующих документах встречается ссылка на `windows/docs/toolchain.md` (на Windows это тот же путь, но на регистрозависимых системах имя может отличаться).

---

## 6. Что необходимо установить в будущем (после согласования)

1. **Qt 6.12.x для MSVC 2022 x64** (рекомендуемый кандидат — последний патч ветки 6.12, на 15.12.2026 в официальном репозитории доступен `6.12.1`, kit `msvc2022_64`). Причина выбора 6.12.x, а не более новой ветки: согласно `windows/QT_DEPENDENCIES.md`, 6.12 — последняя ветка Qt с поддержкой Windows 10, которая остаётся целевой ОС.
   - способ установки: только официальный Qt Online Installer или `aqtinstall` с официального `download.qt.io`;
   - обязательные компоненты: Qt Core, Qt Gui, Qt Qml, Qt Quick, Qt Test (в поставке kit входят базовые модули; после установки проверить `Qt6Config.cmake` и цели `Qt6::Core`, `Qt6::Gui`, `Qt6::Qml`, `Qt6::Quick`, `Qt6::Test`);
   - инструменты, которые должны появиться в `bin` kit: `qmake.exe`/`qtpaths.exe`, `qmllint.exe`, `qmlformat.exe`, `qmlcachegen.exe`, `qmlimportscanner.exe`, `qmltyperegistrar.exe`, `windeployqt.exe`;
   - **не устанавливать** MinGW/clang-cl kit, дополнительные Qt-модули (`QuickControls2`, `Network`, `Sql`, `ShaderTools`, `Concurrent`, `Svg`, `ImageFormats`, `LinguistTools`) и Linux-зависимости upstream (`DBus`, `PkgConfig`, `libqalculate`, PipeWire, Aubio, Cava, `sensorslib`, `LayerShellQt`) на этапе P0/P1;
   - исходники Qt — по желанию (для LGPL-обязательств и отладки), не обязательны для сборки.
2. **`aqtinstall`** — только если будет выбран этот способ вместо Qt Online Installer (ставится в пользовательское окружение Python, например `python -m pip install --user aqtinstall`; сейчас не установлен).
3. **Qt Creator** не обязателен; достаточно x64 Native Tools Command Prompt / `vcvars64.bat`.
4. **MSVC, Windows SDK, CMake, Ninja** уже установлены и проверены; обновление на этом этапе не требуется.

---

## 7. Критерии готовности к P1

P1 (создание минимального CMake-проекта с Qt Quick/QML) **сейчас НЕ ГОТОВ** — заблокирован отсутствием Qt 6.9+ (`msvc2022_64`) и его QML-инструментов.

P1 можно начинать только после отдельного согласования установки и выполнения post-install проверки:

- [ ] Qt 6.12.x (≥ 6.9) установлен из официального источника с kit `msvc2022_64`;
- [ ] `qmake -query QT_VERSION` (или `qtpaths --qt-version`) возвращает версию ≥ 6.9, путь указывает на выбранный kit;
- [ ] `find_package(Qt6 6.9 REQUIRED COMPONENTS Core Gui Qml Quick Test)` после `vcvars64.bat` проходит успешно;
- [ ] `qmllint`, `qmlformat`, `qmlcachegen`, `qmlimportscanner`, `qmltyperegistrar`, `windeployqt` доступны из `bin` kit;
- [ ] smoke-сборка и запуск минимального Qt Quick-приложения с `qt_add_qml_module` проходят с MSVC 14.44 и Windows SDK 10.0.26100.0;
- [ ] фактические версия и путь Qt, версии MSVC/CMake/SDK/Ninja и результаты проверок зафиксированы в этом документе;
- [ ] только после этого создаются `windows/CMakeLists.txt`, `windows/CMakePresets.json` и исходники P1 (отдельная задача, сейчас не выполнялась).

---

## 8. Связанные документы

- `windows/QT_DEPENDENCIES.md` — требования к Qt, модулям и тулчейну.
- `windows/PROTOTYPE_PLAN.md` — этапы P0–P4 и шлюз P5.
- `windows/PROJECT_STRUCTURE.md` — будущая структура `windows/`, включая `windows/docs/`.
- `windows/ACCEPTANCE_CRITERIA.md` — критерии AC-A (сборка и тулчейн) и остальные группы приёмки.
