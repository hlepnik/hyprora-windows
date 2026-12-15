# Hyprora for Windows

This directory is the isolated development area for the Windows version of Hyprora.

The repository also contains the original Hyprstack Shell source tree. That source targets Linux, Hyprland and Wayland; it is retained as the upstream reference and is not a Windows build.

## Current status

**P0 (toolchain, layout) and P1 (panel, DPI, monitors) are implemented in `windows/` on the `windows-port` branch.** There is no public Windows release yet: the repository builds a prototype `Hyprora.exe` (Qt 6.12.1 MSVC 2022 x64, C++20, CMake + Ninja) with a single overlay panel whose visual layer follows the Hyprstack Shell: Kanagawa Wave palette, Hyprstack mark, Google Sans Flex text, Material Symbols Rounded icons, rounded group pills and a soft shadow inside the same 40 DIP window. Only the power/exit button is interactive; clock, workspaces, tasks, tray, status icons, launcher and settings remain future stages. P2 (clock, themes, settings), P3 (test apps A/B/C) and P4/P5 are not implemented.

P1 was verified on a single 1920x1080 display at 100 % DPI (22 automated checks PASS, 0 FAIL, 8/8 unit tests; see the [P1 test report](docs/P1_TEST_REPORT.md) and the [visual redesign report](docs/P1_VISUAL_REDESIGN.md) with before/after evidence).

**P1.2 replaces the invented P1.1 three-island layout with a port of the actual Hyprstack bar** (`Bar.qml`/`BarWrapper.qml`): logo, workspaces, centred active-window title, clock, status icons, notifications, power and the stacking task pill, with the animated Scrolling (top, 60 DIP) ↔ Stacking (bottom, 40 DIP) transition of the original shell. Because Windows has no Hyprland, the layout mode is a temporary, clearly labelled simulated state with a UI test toggle — not a window manager. Workspaces, active window, tasks and status icons show static sample data; only the layout toggle and the power/exit button are interactive. P1.2 was verified with 14/14 transition checks, 9/9 unit tests and a 22/22 P1 regression run; see the [P1.2 visual comparison](docs/P1.2_VISUAL_COMPARISON.md). 150 % DPI, a second monitor, mixed-DPI and hot-plug checks are **BLOCKED** on the current single-display test stand; Ctrl+Alt+Del/Win+L and top-positioned taskbar are **NOT RUN**. The panel is overlay-only: it does not reserve work area and may cover the top of maximized windows; see [P1 panel documentation](docs/P1_PANEL.md) for limitations.

Quick build and run (see [P1 panel documentation](docs/P1_PANEL.md) for details):

```powershell
# from x64 Native Tools Command Prompt for VS 2022, in windows\
cmake --preset windows-x64-release
cmake --build --preset windows-x64-release
# then from PowerShell:
$env:PATH = "C:\Qt\6.12.1\msvc2022_64\bin;$env:PATH"
.\build\bin\Hyprora.exe
```

Do not set `QT_SCALE_FACTOR` or other manual scale overrides. License notices for the Windows port are in [THIRD_PARTY.md](THIRD_PARTY.md).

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
- [Toolchain verification (P0)](docs/TOOLCHAIN.md) — Qt 6.12.1 `msvc2022_64` / MSVC 2022 / CMake + Ninja check.
- [P1 panel, DPI and monitors](docs/P1_PANEL.md) — architecture, geometry rules, build/run, safety boundaries, limitations.
- [P1 test report](docs/P1_TEST_REPORT.md) — actual build, unit-test and desktop acceptance results with evidence in [`docs/evidence/p1/`](docs/evidence/p1/) (pre-redesign run).
- [P1 visual audit](docs/P1_VISUAL_AUDIT.md) — analysis of the original Hyprstack look and the redesign plan.
- [P1 visual redesign](docs/P1_VISUAL_REDESIGN.md) — implemented components, before/after screenshots and the repeated 22/0 acceptance run in [`docs/evidence/p1-redesign/`](docs/evidence/p1-redesign/).
- [Third-party notices](THIRD_PARTY.md) and [LGPL-3.0 text](LICENSES/LGPL-3.0.txt) — Qt LGPL-3.0 and upstream font/licence notices for the Windows port.

## Next milestone

P1 is complete for a single 100 % display; the remaining P1 verification (150 % DPI, second monitor, hot-plug, top taskbar, Ctrl+Alt+Del/Win+L) is blocked on the current stand and needs a multi-monitor / different-DPI test machine. Next implementation steps are P2 (clock, themes, settings), P3 (test apps A/B/C and launcher) and P4 (full acceptance per `ACCEPTANCE_CRITERIA.md`), followed by the P5 safety gate before any AppBar or work-area reservation.
