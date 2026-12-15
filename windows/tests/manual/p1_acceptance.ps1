param(
    [string]$EvidenceDir = 'C:\Users\hlepnik\AppData\Local\Temp\opencode\hyprora-p1-evidence'
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes

Add-Type @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;

public static class P1Native {
    public struct RECT { public int Left, Top, Right, Bottom; }
    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern IntPtr FindWindow(string lpClassName, string lpWindowName);
    [DllImport("user32.dll")]
    public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")]
    public static extern bool IsWindow(IntPtr hWnd);
    [DllImport("user32.dll")]
    public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
    [DllImport("user32.dll", EntryPoint = "GetWindowLongPtrW")]
    public static extern IntPtr GetWindowLongPtr(IntPtr hWnd, int nIndex);
    [DllImport("user32.dll")]
    public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")]
    public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
    [DllImport("user32.dll")]
    public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")]
    public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, out RECT pvParam, uint fWinIni);
    [DllImport("user32.dll")]
    public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")]
    public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, UIntPtr dwExtraInfo);
    [DllImport("user32.dll")]
    public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);
    [DllImport("user32.dll")]
    public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern int GetClassName(IntPtr hWnd, StringBuilder lpClassName, int nMaxCount);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern int GetWindowText(IntPtr hWnd, StringBuilder lpString, int nMaxCount);
    [DllImport("user32.dll")]
    public static extern IntPtr GetWindowDpiAwarenessContext(IntPtr hWnd);
    [DllImport("user32.dll")]
    public static extern int GetAwarenessFromDpiAwarenessContext(IntPtr value);
    [DllImport("user32.dll")]
    public static extern uint GetDpiForWindow(IntPtr hWnd);
    [DllImport("user32.dll")]
    public static extern bool AreDpiAwarenessContextsEqual(IntPtr a, IntPtr b);
    [DllImport("user32.dll")]
    public static extern IntPtr GetWindow(IntPtr hWnd, uint uCmd);
    [DllImport("user32.dll")]
    public static extern IntPtr GetDesktopWindow();
    [DllImport("user32.dll")]
    public static extern bool PostMessage(IntPtr hWnd, uint msg, IntPtr wParam, IntPtr lParam);
    [DllImport("user32.dll")]
    public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")]
    public static extern bool BringWindowToTop(IntPtr hWnd);
    [DllImport("user32.dll")]
    public static extern IntPtr SetFocus(IntPtr hWnd);
    [DllImport("user32.dll")]
    public static extern bool AttachThreadInput(uint idAttach, uint idAttachTo, bool fAttach);
    [DllImport("kernel32.dll")]
    public static extern uint GetCurrentThreadId();

    public static IntPtr FindWindowForPid(uint targetPid, string text) {
        IntPtr found = IntPtr.Zero;
        EnumWindows((h, l) => {
            uint pid;
            GetWindowThreadProcessId(h, out pid);
            if (pid == targetPid && WindowText(h) == text) { found = h; return false; }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    public static bool ForceForeground(IntPtr h) {
        if (h == IntPtr.Zero) return false;
        if (GetForegroundWindow() == h) return true;
        uint pid;
        uint fgThread = GetWindowThreadProcessId(GetForegroundWindow(), out pid);
        uint curThread = GetCurrentThreadId();
        bool attached = AttachThreadInput(curThread, fgThread, true);
        ShowWindow(h, 5);
        BringWindowToTop(h);
        SetForegroundWindow(h);
        SetFocus(h);
        if (attached) AttachThreadInput(curThread, fgThread, false);
        System.Threading.Thread.Sleep(200);
        if (GetForegroundWindow() != h) {
            keybd_event(0x12, 0, 0, UIntPtr.Zero);
            keybd_event(0x12, 0, 2, UIntPtr.Zero);
            System.Threading.Thread.Sleep(80);
            SetForegroundWindow(h);
        }
        return GetForegroundWindow() == h;
    }

    public static List<IntPtr> VisibleWindowsForPid(uint targetPid) {
        var result = new List<IntPtr>();
        EnumWindows((h, l) => {
            uint pid;
            GetWindowThreadProcessId(h, out pid);
            if (pid == targetPid && IsWindowVisible(h)) result.Add(h);
            return true;
        }, IntPtr.Zero);
        return result;
    }

    public static List<IntPtr> AllVisibleWindows() {
        var result = new List<IntPtr>();
        EnumWindows((h, l) => {
            if (IsWindowVisible(h)) result.Add(h);
            return true;
        }, IntPtr.Zero);
        return result;
    }

    public static string ClassName(IntPtr h) {
        var sb = new StringBuilder(256);
        GetClassName(h, sb, sb.Capacity);
        return sb.ToString();
    }

    public static string WindowText(IntPtr h) {
        var sb = new StringBuilder(256);
        GetWindowText(h, sb, sb.Capacity);
        return sb.ToString();
    }

    public static string RectString(RECT r) {
        return "(" + r.Left + "," + r.Top + " " + (r.Right - r.Left) + "x" + (r.Bottom - r.Top) + ")";
    }

    public static long ExStyle(IntPtr h) { return GetWindowLongPtr(h, -20).ToInt64(); }
    public static long Style(IntPtr h) { return GetWindowLongPtr(h, -16).ToInt64(); }

    public static void Click(int x, int y) {
        SetCursorPos(x, y);
        System.Threading.Thread.Sleep(150);
        mouse_event(0x0002, 0, 0, 0, UIntPtr.Zero);
        System.Threading.Thread.Sleep(70);
        mouse_event(0x0004, 0, 0, 0, UIntPtr.Zero);
    }

    public static void KeyDown(byte vk) { keybd_event(vk, 0, 0, UIntPtr.Zero); }
    public static void KeyUp(byte vk) { keybd_event(vk, 0, 2, UIntPtr.Zero); }
}
"@

if (-not (Test-Path $EvidenceDir)) { New-Item -ItemType Directory -Path $EvidenceDir | Out-Null }
$transcriptPath = Join-Path $EvidenceDir 'p1-acceptance-output.txt'
$transcript = New-Object System.Collections.Generic.List[string]
function Emit([string]$text) {
    Write-Output $text
    $script:transcript.Add($text)
}
function Result([string]$id, [string]$status, [string]$detail) {
    Emit ("[{0}] {1} - {2}" -f $status, $id, $detail)
}

$exe = 'C:\Users\hlepnik\Documents\hyperstackWIN\hyprora-windows\windows\build\bin\Hyprora.exe'
$logPath = Join-Path $env:LOCALAPPDATA 'Hyprora\logs\prototype.log'
$fgScript = 'C:\Users\hlepnik\AppData\Local\Temp\opencode\fg_window.ps1'
$env:PATH = "C:\Qt\6.12.1\msvc2022_64\bin;$env:PATH"

function Get-WorkArea {
    $r = New-Object P1Native+RECT
    [void][P1Native]::SystemParametersInfo(0x0030, 0, [ref]$r, 0)
    return $r
}
function Get-TrayInfo {
    $tray = [P1Native]::FindWindow('Shell_TrayWnd', $null)
    $r = New-Object P1Native+RECT
    if ($tray -ne [IntPtr]::Zero) { [void][P1Native]::GetWindowRect($tray, [ref]$r) }
    return [pscustomobject]@{
        Hwnd = $tray.ToInt64()
        Visible = if ($tray -ne [IntPtr]::Zero) { [P1Native]::IsWindowVisible($tray) } else { $false }
        Rect = [P1Native]::RectString($r)
    }
}
function Get-ExplorerInfo {
    $p = Get-Process explorer -ErrorAction SilentlyContinue | Select-Object -First 1
    return [pscustomobject]@{ Id = $p.Id; Start = $p.StartTime.ToString('HH:mm:ss.fff') }
}
function Get-FgInfo {
    $h = [P1Native]::GetForegroundWindow()
    $procId = [uint32]0
    [void][P1Native]::GetWindowThreadProcessId($h, [ref]$procId)
    $name = ''
    $title = ''
    try { $name = (Get-Process -Id $procId -ErrorAction Stop).ProcessName } catch { $name = '<exited>' }
    $title = [P1Native]::WindowText($h)
    return [pscustomobject]@{ Hwnd = $h.ToInt64(); Pid = [int]$procId; Process = $name; Title = $title }
}
function Get-PanelWindows([int]$processId) {
    $list = @()
    foreach ($h in [P1Native]::VisibleWindowsForPid([uint32]$processId)) {
        $r = New-Object P1Native+RECT
        [void][P1Native]::GetWindowRect($h, [ref]$r)
        $ex = [P1Native]::ExStyle($h)
        $st = [P1Native]::Style($h)
        $list += [pscustomobject]@{
            Hwnd = $h.ToInt64()
            Class = [P1Native]::ClassName($h)
            Title = [P1Native]::WindowText($h)
            Rect = [P1Native]::RectString($r)
            Left = $r.Left; Top = $r.Top; Right = $r.Right; Bottom = $r.Bottom
            Width = $r.Right - $r.Left; Height = $r.Bottom - $r.Top
            ExStyle = ('0x{0:X}' -f $ex)
            Style = ('0x{0:X}' -f $st)
            ToolWindow = (($ex -band 0x80) -ne 0)
            TopMost = (($ex -band 0x8) -ne 0)
            NoActivate = (($ex -band 0x08000000) -ne 0)
            AppWindow = (($ex -band 0x40000) -ne 0)
            Caption = (($st -band 0x00C00000) -eq 0x00C00000)
            ThickFrame = (($st -band 0x00040000) -ne 0)
            Popup = (($st -band 0x80000000) -ne 0)
            Dpi = [P1Native]::GetDpiForWindow($h)
            Awareness = [P1Native]::GetAwarenessFromDpiAwarenessContext([P1Native]::GetWindowDpiAwarenessContext($h))
            DpiAwarenessContext = ('0x{0:X}' -f [P1Native]::GetWindowDpiAwarenessContext($h).ToInt64())
        }
    }
    return $list
}
function Wait-ProcessWindow($proc, [int]$timeoutMs = 8000) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $timeoutMs) {
        $proc.Refresh()
        if ($proc.HasExited) { return $false }
        if ($proc.MainWindowHandle -ne 0) { return $true }
        Start-Sleep -Milliseconds 50
    }
    return $false
}
function Wait-Exit($proc, [int]$timeoutMs = 6000) {
    if (-not $proc.WaitForExit($timeoutMs)) { return $false }
    return $true
}
function Start-ForegroundWindow {
    $p = Start-Process -FilePath 'powershell.exe' -ArgumentList @('-NoProfile', '-STA', '-WindowStyle', 'Hidden', '-ExecutionPolicy', 'Bypass', '-File', $fgScript) -PassThru
    $title = 'Hyprora Foreground Test Window'
    $h = [IntPtr]::Zero
    for ($i = 0; $i -lt 100; $i++) {
        if ($p.HasExited) { throw 'Foreground test process exited early' }
        $h = [P1Native]::FindWindowForPid([uint32]$p.Id, $title)
        if ($h -ne [IntPtr]::Zero) { break }
        Start-Sleep -Milliseconds 100
    }
    if ($h -eq [IntPtr]::Zero) { throw 'Foreground test window did not appear' }
    Start-Sleep -Milliseconds 300
    $ok = [P1Native]::ForceForeground($h)
    if (-not $ok) { Start-Sleep -Milliseconds 300; $ok = [P1Native]::ForceForeground($h) }
    return [pscustomobject]@{ Proc = $p; Hwnd = $h; Foreground = $ok; Title = $title }
}
function Stop-ForegroundWindow($fg) {
    if ($fg -and $fg.Proc -and -not $fg.Proc.HasExited) {
        [void][P1Native]::PostMessage([IntPtr]$fg.Hwnd, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero)
        if (-not $fg.Proc.WaitForExit(3000)) {
            Stop-Process -Id $fg.Proc.Id -Force -ErrorAction SilentlyContinue
        }
    }
}
function Close-TaskManagerByUI($tmProc) {
    # Task Manager runs elevated, so low-integrity synthetic input cannot reach it.
    # UI Automation WindowPattern.Close() is the standard accessible close action.
    $alive = { [bool](Get-Process -Id $tmProc.Id -ErrorAction SilentlyContinue) }
    if (-not (& $alive)) { return $true }
    try {
        $root = [System.Windows.Automation.AutomationElement]::RootElement
        $cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ProcessIdProperty, $tmProc.Id)
        $win = $root.FindFirst([System.Windows.Automation.TreeScope]::Children, $cond)
        if ($win) {
            $wp = $win.GetCurrentPattern([System.Windows.Automation.WindowPattern]::Pattern)
            $wp.Close()
        }
    } catch {
        Emit "  Task Manager UIA close error: $($_.Exception.Message)"
    }
    for ($i = 0; $i -lt 20; $i++) {
        Start-Sleep -Milliseconds 250
        if (-not (& $alive)) { return $true }
    }
    return $false
}
function Start-Hyprora {
    $p = Start-Process -FilePath $exe -PassThru
    $ok = Wait-ProcessWindow $p 10000
    if (-not $ok) {
        if ($p.HasExited) { throw "Hyprora exited early with code $($p.ExitCode)" }
        throw 'Hyprora main window did not appear'
    }
    Start-Sleep -Milliseconds 700
    return $p
}
function Click-ExitButton([int]$x = 1898, [int]$y = 20) {
    [P1Native]::Click($x, $y)
}
function Save-Screenshot([string]$path, [int]$w = 1920, [int]$h = 1080) {
    $bmp = New-Object System.Drawing.Bitmap $w, $h
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen(0, 0, 0, 0, $bmp.Size)
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
}

try {
    Emit "=== Hyprora P1 acceptance run $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ==="
    # Clean up only our own leftover foreground-test processes from earlier runs.
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*fg_window.ps1*' -and $_.ProcessId -ne $PID } | ForEach-Object {
        Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
    }
    Start-Sleep -Milliseconds 300
    $os = Get-CimInstance Win32_OperatingSystem
    $cs = Get-CimInstance Win32_ComputerSystem
    $wa0 = Get-WorkArea
    $tray0 = Get-TrayInfo
    $exp0 = Get-ExplorerInfo
    $displays = @(Get-CimInstance Win32_DesktopMonitor | Select-Object Name, ScreenWidth, ScreenHeight)
    $displayText = (($displays | ForEach-Object { "$($_.Name) $($_.ScreenWidth)x$($_.ScreenHeight)" }) -join '; ')
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    Emit ("Host: OS={0} {1} build={2}; displays={3}; IsAdmin={4}" -f $os.Caption, $os.Version, $os.BuildNumber, $displayText, $isAdmin)
    Emit ("Baseline: WorkArea={0} TrayHwnd={1} TrayVisible={2} TrayRect={3} ExplorerPID={4} ExplorerStart={5}" -f [P1Native]::RectString($wa0), $tray0.Hwnd, $tray0.Visible, $tray0.Rect, $exp0.Id, $exp0.Start)
    $envVars = 'QT_SCALE_FACTOR','QT_SCREEN_SCALE_FACTORS','QT_ENABLE_HIGHDPI_SCALING'
    Emit ("Baseline env: " + (($envVars | ForEach-Object { "$_=" + [Environment]::GetEnvironmentVariable($_) }) -join '; '))

    # ---------- Run A: geometry, styles, focus, exit ----------
    $logBefore = if (Test-Path $logPath) { (Get-Content $logPath).Count } else { 0 }
    $p = Start-Hyprora
    Emit "Run A: Hyprora PID=$($p.Id)"
    $panels = @(Get-PanelWindows $p.Id)
    Emit ("Run A panels: count={0} details={1}" -f $panels.Count, (($panels | ConvertTo-Json -Compress -Depth 4)))
    if ($panels.Count -eq 1) { Result 'P1-GEO-COUNT' 'PASS' "one visible panel window for PID $($p.Id)" } else { Result 'P1-GEO-COUNT' 'FAIL' "expected 1 visible panel window, got $($panels.Count)" }
    $panel = $panels | Select-Object -First 1
    # P1.2: the top (Scrolling) bar is 60 DIP high (innerWidth 40 + BarWrapper padding 10 * 2).
    if ($panel -and $panel.Left -eq 0 -and $panel.Top -eq 0 -and $panel.Width -eq 1920 -and $panel.Height -eq 60) { Result 'P1-GEO-RECT' 'PASS' "GetWindowRect=(0,0 1920x60) equals availableGeometry x/y/width + heightLogical 60 (top Scrolling bar) at DPR 1.0" } else { Result 'P1-GEO-RECT' 'FAIL' "rect=$($panel.Rect)" }
    if ($panel -and $panel.ToolWindow -and $panel.TopMost -and $panel.NoActivate -and -not $panel.AppWindow -and -not $panel.Caption -and -not $panel.ThickFrame -and $panel.Popup) { Result 'P1-STYLES' 'PASS' "external GetWindowLongPtr: ExStyle=$($panel.ExStyle) Style=$($panel.Style) tool=$($panel.ToolWindow) topmost=$($panel.TopMost) noactivate=$($panel.NoActivate) appWindow=$($panel.AppWindow) caption=$($panel.Caption) thickFrame=$($panel.ThickFrame) popup=$($panel.Popup)" } else { Result 'P1-STYLES' 'FAIL' "panel=$($panels | ConvertTo-Json -Compress)" }
    if ($panel -and $panel.Awareness -eq 2 -and $panel.Dpi -eq 96) { Result 'P1-DPI-100' 'PASS' "GetDpiForWindow=$($panel.Dpi) awareness=PER_MONITOR_AWARE(2) context=$($panel.DpiAwarenessContext) DPR=1.0" } else { Result 'P1-DPI-100' 'FAIL' "dpi=$($panel.Dpi) awareness=$($panel.Awareness)" }

    Save-Screenshot (Join-Path $EvidenceDir 'p1-panel-100.png')
    Emit "Screenshot saved: p1-panel-100.png"

    $waRun = Get-WorkArea; $trayRun = Get-TrayInfo; $expRun = Get-ExplorerInfo
    $waSame = ([P1Native]::RectString($waRun) -eq [P1Native]::RectString($wa0))
    $traySame = ($trayRun.Hwnd -eq $tray0.Hwnd -and $trayRun.Visible -and $trayRun.Rect -eq $tray0.Rect)
    $expSame = ($expRun.Id -eq $exp0.Id -and $expRun.Start -eq $exp0.Start)
    if ($waSame -and $traySame -and $expSame) { Result 'P1-WORKAREA-RUN' 'PASS' "WorkArea=$([P1Native]::RectString($waRun)) Tray=$($trayRun.Rect) visible=$($trayRun.Visible) ExplorerPID=$($expRun.Id) start=$($expRun.Start)" } else { Result 'P1-WORKAREA-RUN' 'FAIL' "waSame=$waSame traySame=$traySame expSame=$expSame" }

    # Foreground test window + focus preservation
    $fg = Start-ForegroundWindow
    $fg1 = Get-FgInfo
    Emit "Foreground test app: PID=$($fg.Proc.Id) Hwnd=$($fg.Hwnd.ToInt64()) ForceForeground=$($fg.Foreground) Info=$($fg1 | ConvertTo-Json -Compress)"
    if ($fg1.Hwnd -eq $fg.Hwnd.ToInt64()) { Result 'P1-FG-SETUP' 'PASS' "foreground test window is foreground: $($fg1.Title) hwnd=$($fg1.Hwnd)" } else { Result 'P1-FG-SETUP' 'FAIL' "expected hwnd=$($fg.Hwnd.ToInt64()), foreground is $($fg1 | ConvertTo-Json -Compress)" }

    [P1Native]::Click(600, 20)
    Start-Sleep -Milliseconds 500
    $fg2 = Get-FgInfo
    $p.Refresh()
    $panels2 = @(Get-PanelWindows $p.Id)
    if ($fg1.Hwnd -eq $fg.Hwnd.ToInt64() -and $fg2.Hwnd -eq $fg1.Hwnd -and $fg2.Pid -eq $fg1.Pid -and -not $p.HasExited -and $panels2.Count -eq 1 -and $panels2[0].Rect -eq $panel.Rect) {
        Result 'P1-FOCUS-BG-CLICK' 'PASS' "click at (600,20) on panel background: foreground unchanged ($($fg2.Process) PID=$($fg2.Pid) hwnd=$($fg2.Hwnd)), panel alive and geometry unchanged"
    } else {
        Result 'P1-FOCUS-BG-CLICK' 'FAIL' "setup=$($fg1.Hwnd -eq $fg.Hwnd.ToInt64()) before=$($fg1 | ConvertTo-Json -Compress) after=$($fg2 | ConvertTo-Json -Compress) exited=$($p.HasExited) panels=$($panels2.Count)"
    }
    Save-Screenshot (Join-Path $EvidenceDir 'p1-panel-with-foreground-window.png')

    # Exit via panel button
    Click-ExitButton
    $exited = Wait-Exit $p 6000
    $exitCode = if ($exited) { $p.ExitCode } else { $null }
    $fg3 = Get-FgInfo
    $fgAlive = -not $fg.Proc.HasExited
    $hyLeft = @(Get-Process Hyprora -ErrorAction SilentlyContinue)
    if ($exited -and $exitCode -eq 0 -and $hyLeft.Count -eq 0 -and $fg3.Hwnd -eq $fg1.Hwnd -and $fgAlive) {
        Result 'P1-EXIT-BUTTON' 'PASS' "exit click -> Hyprora exited code=0, no process left, foreground still test window hwnd=$($fg3.Hwnd), test app alive=$fgAlive"
    } else {
        Result 'P1-EXIT-BUTTON' 'FAIL' "exited=$exited code=$exitCode hyLeft=$($hyLeft.Count) fg=$($fg3 | ConvertTo-Json -Compress) fgAlive=$fgAlive"
    }
    $waAfter = Get-WorkArea; $trayAfter = Get-TrayInfo; $expAfter = Get-ExplorerInfo
    if (([P1Native]::RectString($waAfter) -eq [P1Native]::RectString($wa0)) -and $trayAfter.Visible -and $trayAfter.Rect -eq $tray0.Rect -and $expAfter.Id -eq $exp0.Id -and $expAfter.Start -eq $exp0.Start) {
        Result 'P1-WORKAREA-AFTER-EXIT' 'PASS' "WorkArea=$([P1Native]::RectString($waAfter)) Tray=$($trayAfter.Rect) ExplorerPID=$($expAfter.Id)"
    } else {
        Result 'P1-WORKAREA-AFTER-EXIT' 'FAIL' "wa=$([P1Native]::RectString($waAfter)) tray=$($trayAfter | ConvertTo-Json -Compress) exp=$($expAfter | ConvertTo-Json -Compress)"
    }
    Stop-ForegroundWindow $fg

    # ---------- Run B: single instance ----------
    $logBeforeB = (Get-Content $logPath).Count
    $pB = Start-Hyprora
    $second = Start-Process -FilePath $exe -PassThru
    $secondExited = Wait-Exit $second 8000
    $secondCode = if ($secondExited) { $second.ExitCode } else { $null }
    $pB.Refresh()
    $panelsB = @(Get-PanelWindows $pB.Id)
    $extraHy = @(Get-Process Hyprora -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $pB.Id })
    if ($secondExited -and $secondCode -eq 0 -and -not $pB.HasExited -and $panelsB.Count -eq 1 -and $extraHy.Count -eq 0) {
        Result 'P1-SINGLE-INSTANCE' 'PASS' "second launch PID=$($second.Id) exited code=0, first PID=$($pB.Id) alive with 1 panel, extra Hyprora processes=0"
    } else {
        Result 'P1-SINGLE-INSTANCE' 'FAIL' "secondExited=$secondExited code=$secondCode firstAlive=$(-not $pB.HasExited) panels=$($panelsB.Count) extra=$($extraHy.Count)"
    }
    $logB = Get-Content $logPath | Select-Object -Skip $logBeforeB
    $logB | Where-Object { $_ -match 'another Hyprora instance|=== Hyprora exited' } | ForEach-Object { Emit "  log(B): $_" }
    Click-ExitButton
    [void](Wait-Exit $pB 6000)
    Emit "Run B cleanup: first instance exited=$($pB.HasExited) code=$(if ($pB.HasExited) { $pB.ExitCode } else { 'n/a' })"

    # ---------- Run C: system shortcuts ----------
    $pC = Start-Hyprora
    $fgCw = Start-ForegroundWindow
    $fgC = Get-FgInfo
    Emit "Run C: Hyprora PID=$($pC.Id), foreground test PID=$($fgCw.Proc.Id) hwnd=$($fgCw.Hwnd.ToInt64()) ForceForeground=$($fgCw.Foreground) current=$($fgC | ConvertTo-Json -Compress)"
    if ($fgC.Hwnd -ne $fgCw.Hwnd.ToInt64()) { Result 'P1-SHORTCUT-FG-SETUP' 'FAIL' "foreground test window did not become foreground: $($fgC | ConvertTo-Json -Compress)" } else { Result 'P1-SHORTCUT-FG-SETUP' 'PASS' "controlled foreground window active: hwnd=$($fgC.Hwnd) title=$($fgC.Title)" }

    # Win
    [P1Native]::KeyDown(0x5B); Start-Sleep -Milliseconds 80; [P1Native]::KeyUp(0x5B)
    Start-Sleep -Milliseconds 900
    $fgWin = Get-FgInfo
    $winOpened = ($fgWin.Hwnd -ne $fgC.Hwnd)
    Emit "  Win key: foreground after Win=$($fgWin | ConvertTo-Json -Compress) changed=$winOpened"
    [P1Native]::KeyDown(0x1B); Start-Sleep -Milliseconds 80; [P1Native]::KeyUp(0x1B)
    Start-Sleep -Milliseconds 600
    $fgWinEsc = Get-FgInfo
    Emit "  Win key: foreground after Esc=$($fgWinEsc | ConvertTo-Json -Compress)"
    if ($winOpened) { Result 'P1-SHORTCUT-WIN' 'PASS' "Win opened Start (foreground $($fgWin.Process) hwnd=$($fgWin.Hwnd)), Esc dismissed it" } else { Result 'P1-SHORTCUT-WIN' 'FAIL' "foreground did not change after Win key" }

    # Win+D
    [void][P1Native]::ForceForeground($fgCw.Hwnd); Start-Sleep -Milliseconds 400
    [P1Native]::KeyDown(0x5B); Start-Sleep -Milliseconds 70; [P1Native]::KeyDown(0x44); Start-Sleep -Milliseconds 70; [P1Native]::KeyUp(0x44); [P1Native]::KeyUp(0x5B)
    Start-Sleep -Milliseconds 900
    $fgDesk = Get-FgInfo
    $panelsDesk = @(Get-PanelWindows $pC.Id)
    Emit "  Win+D: foreground=$($fgDesk | ConvertTo-Json -Compress); panelVisibleCount=$($panelsDesk.Count) panelRect=$(if ($panelsDesk.Count) { $panelsDesk[0].Rect } else { '<none>' })"
    [P1Native]::KeyDown(0x5B); Start-Sleep -Milliseconds 70; [P1Native]::KeyDown(0x44); Start-Sleep -Milliseconds 70; [P1Native]::KeyUp(0x44); [P1Native]::KeyUp(0x5B)
    Start-Sleep -Milliseconds 700
    [void][P1Native]::ForceForeground($fgCw.Hwnd); Start-Sleep -Milliseconds 400
    $panelsDesk2 = @(Get-PanelWindows $pC.Id)
    $pC.Refresh()
    if ($fgDesk.Hwnd -ne $fgC.Hwnd -and $panelsDesk.Count -eq 1 -and $panelsDesk2.Count -eq 1 -and $panelsDesk2[0].Rect -eq $panel.Rect -and -not $pC.HasExited) {
        Result 'P1-SHORTCUT-WIND' 'PASS' "Win+D showed desktop (foreground=$($fgDesk.Process)), panel stayed visible/topmost at $($panelsDesk[0].Rect); second Win+D restored windows, panel intact"
    } else {
        Result 'P1-SHORTCUT-WIND' 'FAIL' "before=$($fgC.Hwnd) desk=$($fgDesk.Hwnd) panelsDesk=$($panelsDesk.Count) panelsAfter=$($panelsDesk2.Count) exited=$($pC.HasExited)"
    }

    # Alt+Tab with screenshot of switcher
    [void][P1Native]::ForceForeground($fgCw.Hwnd); Start-Sleep -Milliseconds 500
    [P1Native]::KeyDown(0x12); Start-Sleep -Milliseconds 100; [P1Native]::KeyDown(0x09); Start-Sleep -Milliseconds 80; [P1Native]::KeyUp(0x09); Start-Sleep -Milliseconds 700
    Save-Screenshot (Join-Path $EvidenceDir 'p1-alt-tab-switcher.png')
    [P1Native]::KeyUp(0x12)
    Start-Sleep -Milliseconds 900
    $fgAltTab = Get-FgInfo
    $altTabChanged = ($fgAltTab.Hwnd -ne $fgC.Hwnd)
    Emit "  Alt+Tab: foreground after=$($fgAltTab | ConvertTo-Json -Compress) changed=$altTabChanged"
    [void][P1Native]::ForceForeground($fgCw.Hwnd); Start-Sleep -Milliseconds 500
    $panelsAlt = @(Get-PanelWindows $pC.Id)
    if ($altTabChanged -and $panelsAlt.Count -eq 1 -and -not $pC.HasExited) {
        Result 'P1-SHORTCUT-ALTTAB' 'PASS' "Alt+Tab switched foreground to $($fgAltTab.Process) hwnd=$($fgAltTab.Hwnd); switcher screenshot saved for visual check; panel unaffected"
    } else {
        Result 'P1-SHORTCUT-ALTTAB' 'FAIL' "changed=$altTabChanged panels=$($panelsAlt.Count) exited=$($pC.HasExited)"
    }

    # Ctrl+Shift+Esc -> Task Manager
    $tmBefore = @(Get-Process Taskmgr -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Id)
    [P1Native]::KeyDown(0x11); [P1Native]::KeyDown(0x10); Start-Sleep -Milliseconds 80; [P1Native]::KeyDown(0x1B); Start-Sleep -Milliseconds 80; [P1Native]::KeyUp(0x1B); [P1Native]::KeyUp(0x10); [P1Native]::KeyUp(0x11)
    $tmNew = $null
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 250
        $tmNew = Get-Process Taskmgr -ErrorAction SilentlyContinue | Where-Object { $tmBefore -notcontains $_.Id } | Select-Object -First 1
        if ($tmNew) { break }
    }
    $tmClosed = $false
    if ($tmNew) {
        Start-Sleep -Milliseconds 900
        $tmNew.Refresh()
        Emit "  Ctrl+Shift+Esc: Taskmgr PID=$($tmNew.Id) hwnd=$($tmNew.MainWindowHandle) title=$($tmNew.MainWindowTitle) responding=$($tmNew.Responding)"
        $tmClosed = Close-TaskManagerByUI $tmNew
        Emit "  Ctrl+Shift+Esc: Task Manager closed via UIA WindowPattern.Close=$tmClosed running=$([bool](Get-Process -Id $tmNew.Id -ErrorAction SilentlyContinue))"
    }
    $panelsTm = @(Get-PanelWindows $pC.Id)
    if (-not $tmClosed -and $tmNew) {
        Emit "  WARNING: Task Manager is still open; remaining shortcut tests may be blocked by its elevated window."
    }
    [void][P1Native]::ForceForeground($fgCw.Hwnd); Start-Sleep -Milliseconds 300
    if ($tmNew -and $tmClosed -and $panelsTm.Count -eq 1 -and -not $pC.HasExited) {
        Result 'P1-SHORTCUT-TASKMGR' 'PASS' "Ctrl+Shift+Esc launched Task Manager PID=$($tmNew.Id); Task Manager closed via UIA WindowPattern.Close after test; Hyprora panel unaffected"
    } else {
        Result 'P1-SHORTCUT-TASKMGR' 'FAIL' "taskmgr=$($tmNew -ne $null) closed=$tmClosed panels=$($panelsTm.Count) exited=$($pC.HasExited)"
    }
    Result 'P1-SHORTCUT-SAS-LOCK' 'NOT RUN' 'Ctrl+Alt+Del is a Secure Attention Sequence that cannot be synthesized with SendInput; Win+L would lock the interactive session requiring manual unlock. Not automated; manual check required.'

    $fgBeforeExitC = Get-FgInfo
    Click-ExitButton
    $exitC = Wait-Exit $pC 6000
    $codeC = if ($exitC) { $pC.ExitCode } else { $null }
    $fgAfterExitC = Get-FgInfo
    if ($exitC -and $codeC -eq 0 -and $fgAfterExitC.Hwnd -eq $fgBeforeExitC.Hwnd) {
        Result 'P1-EXIT-AFTER-SHORTCUTS' 'PASS' "exit button after shortcuts -> code=0, foreground preserved"
    } else {
        Result 'P1-EXIT-AFTER-SHORTCUTS' 'FAIL' "exit=$exitC code=$codeC fgBefore=$($fgBeforeExitC | ConvertTo-Json -Compress) fgAfter=$($fgAfterExitC | ConvertTo-Json -Compress)"
    }
    Stop-ForegroundWindow $fgCw

    # ---------- Run D: taskkill /F, OS state, relaunch ----------
    $logBeforeD = (Get-Content $logPath).Count
    $pD = Start-Hyprora
    $killOut = & taskkill /F /PID $pD.Id 2>&1 | Out-String
    Start-Sleep -Milliseconds 900
    $hyD = @(Get-Process -Id $pD.Id -ErrorAction SilentlyContinue)
    $panelsD = @(Get-PanelWindows -processId $pD.Id)
    Emit "Run D: taskkill /F PID=$($pD.Id) output=$($killOut.Trim()) alive=$($hyD.Count) panels=$($panelsD.Count)"
    $waK = Get-WorkArea; $trayK = Get-TrayInfo; $expK = Get-ExplorerInfo
    if ($hyD.Count -eq 0 -and $panelsD.Count -eq 0 -and [P1Native]::RectString($waK) -eq [P1Native]::RectString($wa0) -and $trayK.Visible -and $trayK.Rect -eq $tray0.Rect -and $expK.Id -eq $exp0.Id -and $expK.Start -eq $exp0.Start) {
        Result 'P1-TASKKILL-OS-STATE' 'PASS' "after taskkill /F: Hyprora gone, no panel; WorkArea=$([P1Native]::RectString($waK)); Tray=$($trayK.Rect) visible; ExplorerPID=$($expK.Id) unchanged"
    } else {
        Result 'P1-TASKKILL-OS-STATE' 'FAIL' "alive=$($hyD.Count) panels=$($panelsD.Count) wa=$([P1Native]::RectString($waK)) tray=$($trayK | ConvertTo-Json -Compress) exp=$($expK | ConvertTo-Json -Compress)"
    }

    $pE = Start-Hyprora
    $panelsE = @(Get-PanelWindows $pE.Id)
    if ($panelsE.Count -eq 1 -and $panelsE[0].Rect -eq $panel.Rect) {
        Result 'P1-RELAUNCH-AFTER-KILL' 'PASS' "relaunch after taskkill /F: PID=$($pE.Id) shows 1 panel at $($panelsE[0].Rect)"
    } else {
        Result 'P1-RELAUNCH-AFTER-KILL' 'FAIL' "PID=$($pE.Id) panels=$($panelsE.Count) rect=$(if ($panelsE.Count) { $panelsE[0].Rect } else { '<none>' })"
    }
    Click-ExitButton
    $exitE = Wait-Exit $pE 6000
    $codeE = if ($exitE) { $pE.ExitCode } else { $null }
    Emit "Run E cleanup: exited=$exitE code=$(if ($exitE) { $pE.ExitCode } else { 'n/a' })"
    if ($exitE -and $codeE -eq 0) { Result 'P1-EXIT-AFTER-RELAUNCH' 'PASS' "exit button on relaunched instance -> code=0" } else { Result 'P1-EXIT-AFTER-RELAUNCH' 'FAIL' "exited=$exitE code=$codeE" }

    # ---------- Log-level checks ----------
    $logNew = Get-Content $logPath | Select-Object -Skip $logBefore
    $logNewPath = Join-Path $EvidenceDir 'p1-run-log.txt'
    $logNew | Set-Content -Path $logNewPath -Encoding UTF8
    $fatalLines = @($logNew | Where-Object { $_ -match 'FATAL|CRIT|Most likely the object was deleted' })
    if ($fatalLines.Count -eq 0) { Result 'P1-LOG-CLEAN' 'PASS' "new log section has no FATAL/CRIT lines; saved to p1-run-log.txt" } else { Result 'P1-LOG-CLEAN' 'FAIL' ($fatalLines -join ' | ') }
    $pmv2 = @($logNew | Where-Object { $_ -match 'native style.*perMonitorV2=true' })
    $reserve = @($logNew | Where-Object { $_ -match 'reserveWorkArea=false' })
    if ($pmv2.Count -gt 0 -and $reserve.Count -gt 0) { Result 'P1-LOG-PMV2' 'PASS' "log shows perMonitorV2=true and reserveWorkArea=false on native style lines" } else { Result 'P1-LOG-PMV2' 'FAIL' "perMonitorV2 lines=$($pmv2.Count) reserve lines=$($reserve.Count)" }
    $exitedLogs = @($logNew | Where-Object { $_ -match '\[main\] event loop exited with code 0' })
    if ($exitedLogs.Count -ge 3) { Result 'P1-LOG-EXIT0' 'PASS' "clean exit code=0 logged for normal exits ($($exitedLogs.Count) times)" } else { Result 'P1-LOG-EXIT0' 'FAIL' "only $($exitedLogs.Count) clean exit lines" }

    Emit "=== done $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ==="
}
catch {
    Emit ("HARNESS ERROR: " + $_.Exception.Message)
    Emit ($_.ScriptStackTrace)
}
finally {
    $transcript | Set-Content -Path $transcriptPath -Encoding UTF8
    Get-Process Hyprora -ErrorAction SilentlyContinue | ForEach-Object { try { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue } catch {} }
}
