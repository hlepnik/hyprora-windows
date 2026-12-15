cmake_minimum_required(VERSION 3.24)

project(Hyprora VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

find_package(Qt6 6.12.1 REQUIRED COMPONENTS Core Gui Qml Quick Test)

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

qt_add_qml_module(Hyprora
    URI Hyprora.Ui
    VERSION 1.0
    QML_FILES
        qml/panels/PanelSurface.qml
    SOURCES
        platform/windows/qml/PanelWindow.h
        platform/windows/qml/PanelWindow.cpp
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

