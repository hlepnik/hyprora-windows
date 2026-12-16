cmake_minimum_required(VERSION 3.24)

project(Hyprora VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

find_package(Qt6 6.12.1 REQUIRED COMPONENTS Core Gui Qml Quick Svg Test ShaderTools)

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
        qml/overlay/OverlaySurface.qml
        qml/background/BackgroundSurface.qml
    SOURCES
        platform/windows/qml/PanelWindow.h
        platform/windows/qml/PanelWindow.cpp
        platform/windows/qml/OverlayWindow.h
        platform/windows/qml/OverlayWindow.cpp
        platform/windows/qml/BackgroundWindow.h
        platform/windows/qml/BackgroundWindow.cpp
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
        platform/hyprstack/compat/WindowsServices.h
        platform/hyprstack/compat/WindowsServices.cpp
)

qt_add_qml_module(quickshell_wayland_compat
    URI Quickshell.Wayland
    VERSION 1.0
    STATIC
    SOURCES
        platform/hyprstack/compat/WaylandCompat.h
        platform/hyprstack/compat/WaylandCompat.cpp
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

# --- Original Hyprstack.Blobs renderer (SDF shapes + DesktopFrame) -------
# Upstream draws the desktop frame (`ContentWindow.qml` DesktopFrame:
# BlobInvertedRect inside BlobGroup) with its own SceneGraph material and
# blob.frag SDF shader.  Porting the same code keeps the frame geometry,
# smoothing (Config.border.smoothing) and rounding (Config.border.rounding)
# identical on Windows.
qt_add_qml_module(hyprstack_blobs
    URI Hyprstack.Blobs
    VERSION 1.0
    STATIC
    SOURCES
        platform/hyprstack/blobs/blobgroup.hpp
        platform/hyprstack/blobs/blobgroup.cpp
        platform/hyprstack/blobs/blobshape.hpp
        platform/hyprstack/blobs/blobshape.cpp
        platform/hyprstack/blobs/blobinvertedrect.hpp
        platform/hyprstack/blobs/blobinvertedrect.cpp
        platform/hyprstack/blobs/blobmaterial.hpp
        platform/hyprstack/blobs/blobmaterial.cpp
)

target_include_directories(hyprstack_blobs PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/platform/hyprstack/blobs"
)

target_link_libraries(hyprstack_blobs PUBLIC
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
)

# --- Original Hyprstack.Images module (asynchronous cached image provider) -
# Upstream `shell/plugin/src/Hyprstack/Images` (IUtils + ImageCacher +
# CachingImageProvider) used by qs.components.images.CachingImage and the
# background Wallpaper.qml.  The only Windows change is the cache directory
# (%LOCALAPPDATA%\Hyprora\cache\imagecache) and drive-letter path decoding.
qt_add_qml_module(hyprstack_images
    URI Hyprstack.Images
    VERSION 1.0
    STATIC
    SOURCES
        platform/hyprstack/images/iutils.hpp
        platform/hyprstack/images/iutils.cpp
        platform/hyprstack/images/cachingimageprovider.hpp
        platform/hyprstack/images/cachingimageprovider.cpp
        platform/hyprstack/images/imagecacher.hpp
        platform/hyprstack/images/imagecacher.cpp
)

target_include_directories(hyprstack_images PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/platform/hyprstack/images"
)

target_link_libraries(hyprstack_images PUBLIC
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
)

qt_add_shaders(hyprstack_blobs "blob_shaders"
    BATCHABLE
    GLSL "300es,330"
    PREFIX "/"
    BASE "${CMAKE_CURRENT_SOURCE_DIR}/platform/hyprstack/blobs"
    FILES
        platform/hyprstack/blobs/shaders/blob.frag
        platform/hyprstack/blobs/shaders/blob.vert
)

target_include_directories(quickshell_compat PUBLIC
    "${CMAKE_CURRENT_SOURCE_DIR}/platform/hyprstack/compat"
)

target_include_directories(quickshell_wayland_compat PUBLIC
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
    dwmapi
    powrprof
    ole32
    uuid
    wininet
    rasapi32
)

target_link_libraries(Hyprora PRIVATE
    quickshell_compat
    quickshell_compatplugin
    quickshell_wayland_compat
    quickshell_wayland_compatplugin
    hyprstack_components
    hyprstack_componentsplugin
    hyprstack_blobs
    hyprstack_blobsplugin
    hyprstack_images
    hyprstack_imagesplugin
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

# Session drawer animation asset from the read-only upstream shell assets.
set(HYPRORA_KURUKURU_GIF "${CMAKE_CURRENT_SOURCE_DIR}/../shell/assets/kurukuru.gif")
if(NOT EXISTS "${HYPRORA_KURUKURU_GIF}")
    message(FATAL_ERROR "Missing upstream asset: ${HYPRORA_KURUKURU_GIF}")
endif()
set_source_files_properties("${HYPRORA_KURUKURU_GIF}" PROPERTIES
    QT_RESOURCE_ALIAS "kurukuru.gif")
qt_add_resources(Hyprora "hyprstack_assets"
    PREFIX "/assets"
    FILES
        "${HYPRORA_KURUKURU_GIF}"
)

# Hyprora branding: the user-provided SVG icon stays the primary source
# (embedded verbatim and rendered into the application/window icon at runtime)
# and the wallpaper is the pixel-exact PNG decode of ../hyprora-wallpaper.webp
# (the Qt runtime has no WebP image plugin, so the lossless PNG is bundled as
# the default wallpaper resource).  windows/resources/windows/hyprora.ico is
# rendered from the same SVG at 16..256 px for the executable resource.
set(HYPRORA_ICON_SVG "${CMAKE_CURRENT_SOURCE_DIR}/../icon_hyprora.svg")
set(HYPRORA_WALLPAPER_SRC "${CMAKE_CURRENT_SOURCE_DIR}/../hyprora-wallpaper.webp")
set(HYPRORA_WALLPAPER_PNG "${CMAKE_CURRENT_SOURCE_DIR}/resources/branding/hyprora-wallpaper.png")
set(HYPRORA_ICON_ICO "${CMAKE_CURRENT_SOURCE_DIR}/resources/windows/hyprora.ico")
foreach(branding_file "${HYPRORA_ICON_SVG}" "${HYPRORA_WALLPAPER_SRC}" "${HYPRORA_WALLPAPER_PNG}" "${HYPRORA_ICON_ICO}")
    if(NOT EXISTS "${branding_file}")
        message(FATAL_ERROR "Missing Hyprora branding asset: ${branding_file}")
    endif()
endforeach()
set_source_files_properties("${HYPRORA_ICON_SVG}" PROPERTIES
    QT_RESOURCE_ALIAS "icon_hyprora.svg")
set_source_files_properties("${HYPRORA_WALLPAPER_PNG}" PROPERTIES
    QT_RESOURCE_ALIAS "hyprora-wallpaper.png")
qt_add_resources(Hyprora "hyprora_branding"
    PREFIX "/branding"
    FILES
        "${HYPRORA_ICON_SVG}"
        "${HYPRORA_WALLPAPER_PNG}"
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
    Qt6::Svg
    user32
    shell32
    ole32
    dwmapi
    powrprof
    uuid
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
# The test executable is not covered by the windeployqt step that provisions
# Hyprora.exe, so without Qt's bin directory on PATH it dies at loader time
# with 0xc0000135 (STATUS_DLL_NOT_FOUND) before QTest even starts.  Wrap the
# command in `cmake -E env` instead of ENVIRONMENT_MODIFICATION, which this
# toolchain's ctest rejects.
add_test(NAME test_panelwindow
    COMMAND "${CMAKE_COMMAND}" -E env
        "PATH=$<TARGET_FILE_DIR:Qt6::Core>;$ENV{PATH}"
        "$<TARGET_FILE:test_panelwindow>")

# resources/windows/app.manifest is listed among the target sources on purpose:
# Qt then uses it as the application manifest instead of generating a default.

