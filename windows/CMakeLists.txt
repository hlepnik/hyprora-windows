cmake_minimum_required(VERSION 3.24)

project(Hyprora VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

find_package(Qt6 6.12.1 REQUIRED COMPONENTS Core Gui Qml Quick Test ShaderTools)

qt_standard_project_setup(REQUIRES 6.12)

qt_add_executable(Hyprora WIN32
    app/main.cpp
    app/Application.cpp
    app/Application.h
    app/PanelManager.cpp
    app/PanelManager.h
    app/SingleInstance.cpp
    app/SingleInstance.h
    core/Logging.cpp
    core/Logging.h
    platform/windows/UserPaths.cpp
    platform/windows/UserPaths.h
    platform/windows/WindowStyle.cpp
    platform/windows/WindowStyle.h
    resources/windows/app.manifest
    resources/windows/app.rc
)

set_source_files_properties(qml/theme/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(Hyprora
    URI Hyprora.Ui
    VERSION 1.0
    QML_FILES
        qml/theme/Theme.qml
        qml/components/HyprSurface.qml
        qml/components/HyprText.qml
        qml/components/HyprIcon.qml
        qml/components/HyprLogo.qml
        qml/components/HyprStateLayer.qml
        qml/components/HyprIconButton.qml
        qml/components/HyprChip.qml
        qml/bar/HyprBarText.qml
        qml/bar/HyprBarIcon.qml
        qml/bar/HyprBarStateLayer.qml
        qml/bar/HyprBarLogo.qml
        qml/bar/HyprBarWorkspaces.qml
        qml/bar/HyprBarActiveWindow.qml
        qml/bar/HyprBarClock.qml
        qml/bar/HyprBarStatusEntry.qml
        qml/bar/HyprBarStatusIcons.qml
        qml/bar/HyprBarTray.qml
        qml/bar/HyprBarNotificationButton.qml
        qml/bar/HyprBarPowerButton.qml
        qml/bar/HyprBarTasks.qml
        qml/bar/HyprBar.qml
        qml/bar/HyprBarWrapper.qml
        qml/panels/PanelSurface.qml
    SOURCES
        platform/windows/qml/PanelWindow.h
        platform/windows/qml/PanelWindow.cpp
)

# --- Original Hyprstack QML port: C++ QML modules -------------------------
# The original Hyprstack QML lives verbatim (minimally patched) under
# qml-imports/ and imports three C++ QML modules that are provided here:
#   Quickshell            Windows compat types consumed by the original QML
#   Hyprstack.Components  the original LazyListView / AnimatedRepeater
#   M3Shapes              vendored Material 3 shape renderer (third_party)
set(QT_QML_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/qml")

add_subdirectory(third_party/m3shapes)

qt_add_qml_module(quickshell_compat
    URI Quickshell
    VERSION 1.0
    STATIC
    SOURCES
        platform/hyprstack/compat/QmlCompat.h
        platform/hyprstack/compat/QmlCompat.cpp
)

qt_add_qml_module(hyprstack_components
    URI Hyprstack.Components
    VERSION 1.0
    STATIC
    SOURCES
        platform/hyprstack/components/lazylistview.hpp
        platform/hyprstack/components/lazylistview.cpp
        platform/hyprstack/components/animatedrepeater.hpp
        platform/hyprstack/components/animatedrepeater.cpp
)

target_include_directories(hyprstack_components PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/platform/hyprstack/components"
)

target_link_libraries(hyprstack_components PUBLIC
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
)

target_include_directories(quickshell_compat PUBLIC
    "${CMAKE_CURRENT_SOURCE_DIR}/platform/hyprstack/compat"
)

target_compile_definitions(quickshell_compat PRIVATE
    WIN32_LEAN_AND_MEAN
    NOMINMAX
    UNICODE
    _UNICODE
)

target_link_libraries(quickshell_compat PUBLIC
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    wininet
)

target_link_libraries(Hyprora PRIVATE
    quickshell_compat
    quickshell_compatplugin
    hyprstack_components
    hyprstack_componentsplugin
    m3shapes
    wininet
)

qt_import_qml_plugins(Hyprora)

target_compile_definitions(Hyprora PRIVATE
    HYPRORA_SOURCE_QML_IMPORT_DIR="${CMAKE_CURRENT_SOURCE_DIR}/qml-imports"
    HYPRORA_BUILD_QML_DIR="${CMAKE_BINARY_DIR}/qml"
)

# Fonts are reused read-only from the upstream Hyprstack assets in this
# repository and embedded into the executable, so the panel looks like
# Hyprstack without copying or modifying the original files.
set(HYPRORA_FONT_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../shell/assets")
set(HYPRORA_GOOGLE_SANS_FLEX
    "${HYPRORA_FONT_DIR}/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf")
set(HYPRORA_MATERIAL_SYMBOLS
    "${HYPRORA_FONT_DIR}/material-symbols/MaterialSymbolsRounded.ttf")
if(NOT EXISTS "${HYPRORA_GOOGLE_SANS_FLEX}")
    message(FATAL_ERROR "Missing upstream font: ${HYPRORA_GOOGLE_SANS_FLEX}")
endif()
if(NOT EXISTS "${HYPRORA_MATERIAL_SYMBOLS}")
    message(FATAL_ERROR "Missing upstream font: ${HYPRORA_MATERIAL_SYMBOLS}")
endif()
set_source_files_properties("${HYPRORA_GOOGLE_SANS_FLEX}" PROPERTIES
    QT_RESOURCE_ALIAS "GoogleSansFlex.ttf")
set_source_files_properties("${HYPRORA_MATERIAL_SYMBOLS}" PROPERTIES
    QT_RESOURCE_ALIAS "MaterialSymbolsRounded.ttf")
qt_add_resources(Hyprora "hyprora_fonts"
    PREFIX "/fonts"
    FILES
        "${HYPRORA_GOOGLE_SANS_FLEX}"
        "${HYPRORA_MATERIAL_SYMBOLS}"
)

target_include_directories(Hyprora PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}"
    "${CMAKE_CURRENT_SOURCE_DIR}/platform/windows/qml"
)

target_compile_definitions(Hyprora PRIVATE
    WIN32_LEAN_AND_MEAN
    NOMINMAX
    UNICODE
    _UNICODE
    WINVER=0x0A00
    _WIN32_WINNT=0x0A00
)

target_link_libraries(Hyprora PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    user32
    shell32
    ole32
)

# P1 unit tests for PanelWindow (configured as a console executable).
enable_testing()

qt_add_executable(test_panelwindow
    tests/unit/test_panelwindow.cpp
    platform/windows/qml/PanelWindow.h
    platform/windows/qml/PanelWindow.cpp
    platform/windows/WindowStyle.h
    platform/windows/WindowStyle.cpp
)

target_include_directories(test_panelwindow PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}"
    "${CMAKE_CURRENT_SOURCE_DIR}/platform/windows/qml"
)

target_compile_definitions(test_panelwindow PRIVATE
    WIN32_LEAN_AND_MEAN
    NOMINMAX
    UNICODE
    _UNICODE
    WINVER=0x0A00
    _WIN32_WINNT=0x0A00
)

target_link_libraries(test_panelwindow PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::Test
    user32
    shell32
    ole32
)

set_target_properties(test_panelwindow PROPERTIES WIN32_EXECUTABLE FALSE)
add_test(NAME test_panelwindow COMMAND test_panelwindow)

# resources/windows/app.manifest is listed among the target sources on purpose:
# Qt then uses it as the application manifest instead of generating a default.

