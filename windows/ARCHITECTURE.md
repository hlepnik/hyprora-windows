# Hyprora Windows Architecture

**Status:** proposal; not yet validated by a working Windows build.

## Goals

Hyprora for Windows should become a standalone desktop-shell application inspired by the visual language and interaction patterns of Hyprstack Shell.

The Windows port must not assume that Linux, Wayland or Hyprland facilities exist. Platform-specific behavior belongs behind Windows-specific interfaces.

## Candidate technology stack

| Area | Candidate |
|---|---|
| Main language | C++20 |
| UI framework | Qt 6 |
| Declarative UI | Qt Quick / QML |
| Build system | CMake |
| Windows integration | Win32, WinRT and COM where appropriate |

The exact Qt patch version, compiler toolset, Windows SDK and dependency set must be fixed during toolchain validation. If Windows 10 remains a target, the first candidate should be Qt 6.12.x: the official [Qt 6.12 Windows support matrix](https://doc.qt.io/qt-6.12/windows.html) lists Windows 10 (1809+) and Windows 11 with MSVC 2022, and identifies Qt 6.12 as the last version supporting Windows 10. The badge in the main README describes the current direction, not a completed compatibility test. Exact compatibility with the installed MSVC 14.44 toolset still requires a real build.

## Proposed layers

### 1. Application core

Responsible for application lifetime, configuration, logging, service coordination and shared data models. It should not directly depend on Linux desktop services.

### 2. UI layer

Qt Quick/QML components for the panel, launcher, dashboard, settings and other visual surfaces. UI components should communicate with the core through narrow, documented interfaces.

### 3. Windows platform layer

Windows-specific implementations for tasks such as:

- launching applications;
- enumerating displays and responding to DPI changes;
- reading system state where supported;
- integrating with notifications and system controls;
- managing app-bar or ordinary top-level windows;
- monitoring application lifecycle and graceful shutdown.

Each integration should have a documented fallback when the Windows API or permission is unavailable.

### 4. Configuration and resources

Store user configuration separately from the executable and bundled resources. Validate configuration input and keep safe defaults so a bad configuration cannot prevent the app from starting.

### 5. Tests

Keep unit tests for portable logic separate from Windows integration tests. Manual acceptance checks should cover startup, shutdown, display changes, DPI changes and recovery to the normal desktop.

## Relationship with upstream

The existing `shell/`, `native/`, `distribution/`, `third_party/` and Nix-related files belong to the Linux-oriented upstream project.

They must not be renamed or mass-edited as part of the Windows port. Before reusing any QML component, inspect its imports and dependencies. A component that imports Quickshell or relies on Hyprland-specific behavior is not automatically portable to Windows.

## Safety and recovery constraints

During early development:

- run as a normal user unless a specific feature truly requires elevation;
- do not replace Explorer or the Windows logon shell;
- do not hide the Windows taskbar or desktop;
- do not intercept or block secure/system recovery shortcuts;
- provide a normal exit path;
- ensure the standard Windows desktop remains accessible if Hyprora crashes or is closed.

## Validation gates

The architecture is not considered proven until the project demonstrates:

1. a clean build on a supported Windows development environment;
2. successful launch and graceful shutdown;
3. a basic Qt Quick window;
4. correct behavior when moved between displays with different DPI settings;
5. no disruption to the standard Windows shell or recovery shortcuts.

Only after these checks should the first implementation milestone be considered complete.


## Later safety gate: AppBar and work-area reservation

AppBar registration, work-area reservation and taskbar auto-hide are **outside prototype stages P0–P4**. They must remain disabled until a separate P5 design and acceptance plan has been reviewed and passed.

P5 must define a recovery mechanism before any feature is allowed to change the desktop work area. Its failure-injection coverage must include normal shutdown, forced process termination, an unresponsive UI process, watchdog failure, stale recovery state after restart, and Explorer restart. After each scenario, the standard Windows desktop, taskbar, work area and system shortcuts must remain usable.

The watchdog and recovery journal mentioned in the prototype plan are proposals for P5, not implemented components or permission to begin AppBar work. The P0–P4 overlay must not register an AppBar or reserve the work area.
