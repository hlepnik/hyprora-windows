# Hyprora for Windows

This directory is the isolated development area for the Windows version of Hyprora.

The repository also contains the original Hyprstack Shell source tree. That source targets Linux, Hyprland and Wayland; it is retained as the upstream reference and is not a Windows build.

## Current status

The Windows port is in the planning and architecture-validation stage. There is no working Windows shell or public Windows build yet.

The proposed implementation direction is C++20 with Qt 6 and Qt Quick/QML, built with CMake and integrated with Windows through native Windows APIs. This is a candidate stack, not a fully validated decision.

## Development principles

- Keep the original Linux-oriented source tree intact.
- Keep Windows-specific source code under `windows/`.
- Do not make the repository's existing top-level Linux CMake project pretend to be a Windows build.
- Reuse visual components only after checking their imports, runtime assumptions and licensing.
- Reimplement Linux/Wayland/Hyprland-specific behavior using Windows APIs where appropriate.
- Start as a normal desktop application and preserve the ability to return to the standard Windows desktop.
- Do not block system shortcuts, hide the Windows taskbar or replace Explorer during early development.
- Mark planned functionality as planned until it has been implemented and tested.

## Documents

- [Architecture](ARCHITECTURE.md) — proposed application layers and platform boundaries.
- [Project structure](PROJECT_STRUCTURE.md) — planned layout for future Windows-specific code.
- [Prototype plan](PROTOTYPE_PLAN.md) — P0–P4 prototype scope and P5 safety gate.
- [Qt dependencies](QT_DEPENDENCIES.md) — proposed Qt modules, toolchain and platform dependencies.
- [QML porting analysis](QML_PORTING_ANALYSIS.md) — upstream component inventory and porting order.
- [Acceptance criteria](ACCEPTANCE_CRITERIA.md) — testable criteria for prototype acceptance.

## Next milestone

Validate the toolchain and the proposed Qt/QML approach with a small, reversible technical investigation before creating the first application prototype.
