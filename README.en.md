[Русский](README.md)

<h1 align="center">Hyprora</h1>

<p align="center">
  <b>A modern desktop shell concept for Windows.</b>
</p>

<p align="center">
  <a href="#demo">Demo</a> ·
  <a href="#planned-features">Planned features</a> ·
  <a href="#development">Development</a> ·
  <a href="#technology">Technology</a> ·
  <a href="#credits-and-license">Credits</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/PLATFORM-Windows%2010%20%7C%2011-0078D6?style=flat-square&logo=windows&logoColor=white" alt="Windows 10 and 11">
  <img src="https://img.shields.io/badge/STATUS-IN%20DEVELOPMENT-orange?style=flat-square" alt="In development">
  <img src="https://img.shields.io/badge/C%2B%2B-20-00599C?style=flat-square&logo=cplusplus&logoColor=white" alt="C++20">
  <img src="https://img.shields.io/badge/Qt-6-41CD52?style=flat-square&logo=qt&logoColor=white" alt="Qt 6">
  <img src="https://img.shields.io/badge/License-GPL--3.0-blue?style=flat-square" alt="GPL-3.0">
</p>

---

> [!WARNING]
> **Hyprora is under active development.**
>
> There is no ready-to-use public release yet. The architecture, interface and Windows compatibility are still being explored. Features listed below are plans, not implemented functionality. Stability and compatibility are not guaranteed.

Hyprora is my project to bring the visual ideas and desktop experience of [Hyprstack Shell](https://github.com/hase9awa/hyprstack-shell) to Windows 10 and Windows 11.

I want to adapt the parts of the original project that I like — a clean interface, smooth animations, a useful panel and flexible customization — while building a separate application around Windows APIs and desktop conventions.

This is not a ready-made port of the Linux shell. Some interface ideas may be reusable, while Linux-, Wayland- and Hyprland-specific functionality will need a Windows implementation.

## Demo

The animations below show the original Hyprstack Shell. I keep them here as visual references for the direction of Hyprora; they are **not screenshots of a working Windows build**.

![Hyprstack visual showcase](docs/media/showcase.gif)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/media/dashboard.gif" width="100%" alt="Dashboard">
      <br><b>Dashboard</b>
      <br>Calendar, media and widgets
    </td>
    <td align="center" width="50%">
      <img src="docs/media/panel-tools.gif" width="100%" alt="Panel tools">
      <br><b>Panel</b>
      <br>Notifications and quick actions
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/media/customization.gif" width="100%" alt="Customization">
      <br><b>Customization</b>
      <br>Transparency, shadows and scale
    </td>
    <td align="center">
      <img src="docs/media/overview.gif" width="100%" alt="Window overview">
      <br><b>Window overview</b>
      <br>Navigation between open windows
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/media/app-colours.gif" width="100%" alt="Application colours">
      <br><b>Application colours</b>
      <br>Shared colour schemes
    </td>
    <td align="center">
      <img src="docs/media/vpn.gif" width="100%" alt="System menu">
      <br><b>System controls</b>
      <br>An example of system integration
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/media/trackpad-swipes.gif" width="100%" alt="Touchpad gestures">
      <br><b>Gestures</b>
      <br>Navigation across the workspace
    </td>
  </tr>
</table>

## Planned features

These are areas I would like to explore as development progresses:

- **Desktop panel.** A custom panel with applications, clock, system tray and quick actions.
- **Launcher.** Search and launch installed applications.
- **Window overview.** A clearer way to navigate open windows.
- **Dashboard.** Calendar, media controls, widgets and system information.
- **Notifications.** A dedicated notification centre.
- **Quick settings.** Access to common Windows controls.
- **Customization.** Themes, colors, transparency, rounded corners and animations.
- **Multiple displays.** Multi-monitor support and DPI scaling.
- **Settings.** One place to configure the shell.

None of these features should be considered implemented until there is a working build.

## Development

I expect this to be a moderately long, multi-month project rather than a quick port. Adapting a Linux desktop shell to Windows involves understanding the original code, testing what can be reused and implementing platform-specific behavior separately.

I plan to work in small steps and prioritize a stable foundation over adding lots of features at once.

- [x] Initial review of the original Hyprstack project.
- [x] First-pass analysis of source code and dependencies.
- [x] Preliminary Windows architecture research.
- [ ] Validate the proposed technology stack on Windows.
- [ ] Create the first Hyprora application prototype.
- [ ] Build the initial desktop panel.
- [ ] Develop the launcher and settings interface.
- [ ] Integrate selected Windows system features.
- [ ] Test, refine and optimize.
- [ ] Prepare the first public release.

There is no fixed release date.

## Technology

The current technology candidates are:

| Area | Technology |
|:--|:--|
| Main language | C++20 |
| UI framework | Qt 6 |
| Interface and animations | Qt Quick / QML |
| Build system | CMake |
| Windows integration | Win32 / WinRT / COM |

This stack is provisional and may change after technical tests.

## Architecture

Hyprora is intended to become a standalone Windows application with its own UI layer and Windows system integration.

The original Hyprstack project is closely tied to Linux, Hyprland and Wayland. Some visual components may be adaptable, but platform-specific functionality will need to be redesigned for Windows.

The first prototypes are intended to run alongside the standard Windows desktop. Replacing the Windows shell is not part of the initial development stage.

## Installation

There is no public build or installer yet.

Build and installation instructions will be added when the first working prototype is available.

## Original project

Hyprora takes inspiration from the interface and ideas of:

[Hyprstack Shell](https://github.com/hase9awa/hyprstack-shell)

Hyprstack is designed for Linux and Hyprland. Hyprora is a separate, Windows-focused development effort.

## Credits and license

The original Hyprstack Shell is licensed under GPL-3.0. Any use or redistribution of its source code must comply with the applicable license terms.

Third-party components and their licenses are documented in [THIRD_PARTY.md](THIRD_PARTY.md).

[GPL-3.0](LICENSE) · [Third-party components](THIRD_PARTY.md)
