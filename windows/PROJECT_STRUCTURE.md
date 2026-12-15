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
