# P2.1 Visual Polish — evidence

## Fixed in this pass

- `Hypr.qml`: restored upstream `Behavior on stackingProgress` (StyledAnim, 420 ms, OutCubic); `PanelSurface.toggleStacking()` only flips `Hypr.stacking`. Start state is `false`, `initialStacking` is applied in `Component.onCompleted`.
- `WindowsServices.cpp`: `WindowsIconProvider` converts `/` to native separators before `SHGetFileInfoW`, so `image://winicon/...` loads. `Icons.getAppIcon` resolves real application icons via `DesktopEntries` / `Quickshell.iconPath` with Material Symbols fallback.
- `OverlayWindow.cpp`: overlay uses `availableGeometry` (1920x1032), mask region uses the window size, `availableGeometryChanged` is connected. Stacking bar and lower frame edge sit above the Windows taskbar.
- `main.cpp`: the transparent, topmost, non-activating overlay with a native window region did not present later frames with D3D11 flip-model `SyncInterval=1` on the hardware adapter (hover/animations stayed frozen on the first frame). `QSG_NO_VSYNC=1` is set before `QGuiApplication` so the swapchain presents with interval 0. Tested: hardware NVIDIA adapter, hover and animations now repaint.

## Screenshots (1920x1080, DPR 1.0)

- `p21-01-default-desktop-1920x1080.png` — default desktop, frame ends above taskbar.
- `p21-02-bar-default-1920x60.png`, `p21-02a-bar-left-560x60.png`, `p21-02b-bar-right-520x60.png` — default bar.
- `p21-03-bar-hover-power-1920x60.png` — hover on power button; changed pixels bbox `(1872,14)-(1904,46)`.
- `p21-04-bar-hover-bell-1920x60.png` — hover on notification bell; changed pixels bbox `(1828,14)-(1860,46)`.
- `p21-05-compare-upstream-showcase-vs-hyprora-1920.png` — top: upstream showcase reference `p1-bar/upstream-showcase-bar-1920x84.png`; bottom: current Hyprora bar.
- `p21-21-stacking-desktop-1920x1080.png`, `p21-22-stacking-bar-bottom-1920x1080.png` — Stacking bar visible above the Windows taskbar with real app icons.
- `p21-23-stacking-hover-power-1920x1080.png` — hover in Stacking; bar strip changed pixels bbox `(1876,16)-(1908,48)` relative to strip y=980.

## Remaining differences (not P2.1 / data or P3 scope)

- Bar data differ from the upstream showcase: default wallpaper, window title "Рабочий стол" instead of "Hyprstack / Creative", and the workspace capsule shows icons of the actual open Windows apps.
- Status icon cluster follows `barconfig.hpp` defaults (lock status "1", wifi, bluetooth_disabled, balance) on this PC; audio/microphone/keyboard layout remain disabled by default.
- P3 items remain out of scope: scrim/session drawer visuals, popouts/drawers, panel backgrounds, hover ripple verified by QML properties (press ripple not part of this evidence).
- `QSG_NO_VSYNC=1` disables vsync for all shell windows; tear-free sync on the transparent overlay remains a platform follow-up.
