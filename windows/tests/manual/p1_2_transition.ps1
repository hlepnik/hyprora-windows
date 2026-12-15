param(
    [string]$EvidenceDir = 'C:\Users\hlepnik\AppData\Local\Temp\opencode\hyprora-p1.2-evidence'
)

# P1.2 manual/automated harness: Hyprstack bar Scrolling (top, 60 DIP) <->
# Stacking (bottom, 40 DIP) transition, geometry, DPI, work-area preservation
# and exit. The toggle is the temporary simulated layout control in the free
# bar space; no real window manager is involved.

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class P12Native {
    public struct RECT { public int Left, Top, Right, Bottom; }
    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT r);
    [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint action, uint param, out RECT r, uint winIni);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint dx, uint dy, uint data, UIntPtr extra);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lParam);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
    [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern IntPtr GetWindowDpiAwarenessContext(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern int GetAwarenessFromDpiAwarenessContext(IntPtr ctx);
    [DllImport("user32.dll", EntryPoint = "GetWindowLongPtrW")] public static extern IntPtr GetWindowLongPtr(IntPtr h, int idx);

    public static List<IntPtr> VisibleWindowsForPid(uint targetPid) {
        var list = new List<IntPtr>();
        EnumWindows((h, l) => {
            uint pid; GetWindowThreadProcessId(h, out pid);
            if (pid == targetPid && IsWindowVisible(h)) list.Add(h);
            return true;
        }, IntPtr.Zero);
        return list;
    }
    public static string RectString(RECT r) {
        return "(" + r.Left + "," + r.Top + " " + (r.Right - r.Left) + "x" + (r.Bottom - r.Top) + ")";
    }
    public static void Click(int x, int y) {
        SetCursorPos(x, y);
        System.Threading.Thread.Sleep(150);
        mouse_event(0x0002, 0, 0, 0, UIntPtr.Zero);
        System.Threading.Thread.Sleep(70);
        mouse_event(0x0004, 0, 0, 0, UIntPtr.Zero);
    }
}
"@

if (-not (Test-Path $EvidenceDir)) { New-Item -ItemType Directory -Path $EvidenceDir | Out-Null }
$transcriptPath = Join-Path $EvidenceDir 'p1.2-transition-output.txt'
$transcript = New-Object System.Collections.Generic.List[string]
$script:pass = 0
$script:fail = 0
function Emit([string]$text) { Write-Output $text; $script:transcript.Add($text) }
function Check([string]$id, [bool]$ok, [string]$detail) {
    if ($ok) { $script:pass++; Emit ("[PASS] {0} - {1}" -f $id, $detail) }
    else { $script:fail++; Emit ("[FAIL] {0} - {1}" -f $id, $detail) }
}

$exe = 'C:\Users\hlepnik\Documents\hyperstackWIN\hyprora-windows\windows\build\bin\Hyprora.exe'
$logPath = Join-Path $env:LOCALAPPDATA 'Hyprora\logs\prototype.log'
$env:PATH = "C:\Qt\6.12.1\msvc2022_64\bin;$env:PATH"

function Get-WorkArea {
    $r = New-Object P12Native+RECT
    [void][P12Native]::SystemParametersInfo(0x0030, 0, [ref]$r, 0)
    return [P12Native]::RectString($r)
}
function Get-TrayInfo {
    $tray = [P12Native]::FindWindow('Shell_TrayWnd', $null)
    $r = New-Object P12Native+RECT
    if ($tray -ne [IntPtr]::Zero) { [void][P12Native]::GetWindowRect($tray, [ref]$r) }
    return [pscustomobject]@{
        Hwnd = $tray.ToInt64()
        Visible = if ($tray -ne [IntPtr]::Zero) { [P12Native]::IsWindowVisible($tray) } else { $false }
        Rect = [P12Native]::RectString($r)
    }
}
function Get-ExplorerInfo {
    $p = Get-Process explorer -ErrorAction SilentlyContinue | Select-Object -First 1
    return [pscustomobject]@{ Id = $p.Id; Start = $p.StartTime.ToString('HH:mm:ss.fff') }
}
function Get-Panel([int]$processId) {
    $list = @()
    foreach ($h in [P12Native]::VisibleWindowsForPid([uint32]$processId)) {
        $r = New-Object P12Native+RECT
        [void][P12Native]::GetWindowRect($h, [ref]$r)
        $ex = [P12Native]::GetWindowLongPtr($h, -20).ToInt64()
        $st = [P12Native]::GetWindowLongPtr($h, -16).ToInt64()
        $list += [pscustomobject]@{
            Hwnd = $h.ToInt64()
            Left = $r.Left; Top = $r.Top; Right = $r.Right; Bottom = $r.Bottom
            Width = $r.Right - $r.Left; Height = $r.Bottom - $r.Top
            Rect = [P12Native]::RectString($r)
            ExStyle = ('0x{0:X}' -f $ex); Style = ('0x{0:X}' -f $st)
            ToolWindow = (($ex -band 0x80) -ne 0)
            TopMost = (($ex -band 0x8) -ne 0)
            NoActivate = (($ex -band 0x08000000) -ne 0)
            AppWindow = (($ex -band 0x40000) -ne 0)
            Caption = (($st -band 0x00C00000) -eq 0x00C00000)
            ThickFrame = (($st -band 0x00040000) -ne 0)
            Dpi = [P12Native]::GetDpiForWindow($h)
            Awareness = [P12Native]::GetAwarenessFromDpiAwarenessContext([P12Native]::GetWindowDpiAwarenessContext($h))
        }
    }
    return $list
}
function Wait-ProcessWindow($proc, [int]$timeoutMs = 10000) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $timeoutMs) {
        $proc.Refresh()
        if ($proc.HasExited) { return $false }
        if ($proc.MainWindowHandle -ne 0) { return $true }
        Start-Sleep -Milliseconds 50
    }
    return $false
}
function Save-Screenshot([string]$name) {
    $path = Join-Path $EvidenceDir $name
    $bmp = New-Object System.Drawing.Bitmap 1920, 1080
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen(0, 0, 0, 0, $bmp.Size)
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Emit "Screenshot saved: $name"
}
function Get-GeometryLines([string[]]$lines) {
    return @($lines | Where-Object { $_ -match '\[PanelWindow\] geometry .*stackingProgress changed' })
}
function Get-Requested([string]$line) {
    if ($line -match 'requested=\((-?\d+),(-?\d+) (\d+)x(\d+)\)') { return "$($Matches[1]),$($Matches[2]) $($Matches[3])x$($Matches[4])" }
    return ''
}
function Get-Progress([string]$line) {
    if ($line -match 'stackProgress=([\d.]+)') { return [double]$Matches[1] }
    return -1
}
function Test-HostUnchanged([string]$wa, $tray, $exp, $wa0, $tray0, $exp0) {
    return ($wa -eq $wa0) -and ($tray.Hwnd -eq $tray0.Hwnd) -and $tray.Visible -and ($tray.Rect -eq $tray0.Rect) -and ($exp.Id -eq $exp0.Id) -and ($exp.Start -eq $exp0.Start)
}

try {
    Emit "=== Hyprora P1.2 transition acceptance run $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ==="
    $wa0 = Get-WorkArea; $tray0 = Get-TrayInfo; $exp0 = Get-ExplorerInfo
    Emit "Baseline: WorkArea=$wa0 TrayHwnd=$($tray0.Hwnd) TrayVisible=$($tray0.Visible) TrayRect=$($tray0.Rect) ExplorerPID=$($exp0.Id) ExplorerStart=$($exp0.Start)"
    $logBefore = if (Test-Path $logPath) { (Get-Content $logPath).Count } else { 0 }

    Get-Process Hyprora -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 400
    $p = Start-Process -FilePath $exe -PassThru
    if (-not (Wait-ProcessWindow $p)) { throw 'Hyprora main window did not appear' }
    Start-Sleep -Milliseconds 900

    # ---------- Top (Scrolling) ----------
    $panels = @(Get-Panel $p.Id)
    $panel = $panels | Select-Object -First 1
    Check 'P1.2-TOP-WINDOW' ($panels.Count -eq 1 -and $panel.Rect -eq '(0,0 1920x60)') "visible panels=$($panels.Count) rect=$($panel.Rect)"
    Check 'P1.2-TOP-DPI' ($panel.Dpi -eq 96 -and $panel.Awareness -eq 2) "GetDpiForWindow=$($panel.Dpi) awareness=$($panel.Awareness) (PER_MONITOR_AWARE)"
    Check 'P1.2-TOP-STYLES' ($panel.ToolWindow -and $panel.TopMost -and $panel.NoActivate -and -not $panel.AppWindow -and -not $panel.Caption -and -not $panel.ThickFrame) "ExStyle=$($panel.ExStyle) Style=$($panel.Style) tool=$($panel.ToolWindow) topmost=$($panel.TopMost) noactivate=$($panel.NoActivate)"
    $wa = Get-WorkArea; $tray = Get-TrayInfo; $exp = Get-ExplorerInfo
    Check 'P1.2-TOP-WORKAREA' (Test-HostUnchanged $wa $tray $exp $wa0 $tray0 $exp0) "WorkArea=$wa Tray=$($tray.Rect) visible=$($tray.Visible) ExplorerPID=$($exp.Id)"
    Save-Screenshot 'top-1920x1080.png'

    # ---------- Toggle to Stacking (bottom) ----------
    [P12Native]::Click(330, 30)
    Start-Sleep -Milliseconds 1000
    $panelsB = @(Get-Panel $p.Id)
    $panelB = $panelsB | Select-Object -First 1
    Check 'P1.2-BOTTOM-WINDOW' ($panelsB.Count -eq 1 -and $panelB.Rect -eq '(0,992 1920x40)') "after toggle rect=$($panelB.Rect) (available height 1032 - 40 = 992 on the taskbar edge overlay)"
    Check 'P1.2-BOTTOM-DPI' ($panelB.Dpi -eq 96 -and $panelB.Awareness -eq 2) "GetDpiForWindow=$($panelB.Dpi) awareness=$($panelB.Awareness)"
    $waB = Get-WorkArea; $trayB = Get-TrayInfo; $expB = Get-ExplorerInfo
    Check 'P1.2-BOTTOM-WORKAREA' (Test-HostUnchanged $waB $trayB $expB $wa0 $tray0 $exp0) "WorkArea=$waB (unchanged) Tray=$($trayB.Rect) visible=$($trayB.Visible) ExplorerPID=$($expB.Id)"
    Save-Screenshot 'bottom-1920x1080.png'

    Start-Sleep -Milliseconds 300
    $logMid = @(Get-Content $logPath | Select-Object -Skip $logBefore)
    $geomFwd = @(Get-GeometryLines $logMid)
    $fwdInter = @($geomFwd | Where-Object { $r = Get-Requested $_; $r -ne '0,0 1920x60' -and $r -ne '0,992 1920x40' })
    $fwdLast = if ($geomFwd.Count) { Get-Requested $geomFwd[-1] } else { '' }
    $fwdBad = @($geomFwd | Where-Object { $_ -notmatch 'avail=\(0,0 1920x1032\)' -or $_ -notmatch 'dpr=1\.00' })
    Check 'P1.2-TRANSITION-GEOMETRY' ($geomFwd.Count -ge 100 -and $fwdInter.Count -ge 50 -and $fwdLast -eq '0,992 1920x40' -and $fwdBad.Count -eq 0) "geometry samples=$($geomFwd.Count), intermediate window rects=$($fwdInter.Count), final requested=$fwdLast, every sample avail=(0,0 1920x1032) dpr=1.00"
    if ($fwdInter.Count -ge 2) {
        $step = [Math]::Max(1, [int]($fwdInter.Count / 5))
        $samples = @()
        for ($i = 0; $i -lt $fwdInter.Count; $i += $step) {
            $samples += ("p=" + (Get-Progress $fwdInter[$i]) + " req=" + (Get-Requested $fwdInter[$i]))
        }
        Emit ("  top->bottom samples: " + ($samples -join ' | '))
    }
    $warnFwd = @($logMid | Where-Object { $_ -match 'WARN|CRIT|FATAL' })
    Check 'P1.2-LOG-CLEAN' ($warnFwd.Count -eq 0) "WARN/CRIT/FATAL lines since launch=$($warnFwd.Count)"
    $fwdFirstLine = if ($geomFwd.Count) { $geomFwd[0] } else { '' }
    $fwdLastLine = if ($geomFwd.Count) { $geomFwd[-1] } else { '' }
    Emit "  top->bottom first: $fwdFirstLine"
    Emit "  top->bottom last:  $fwdLastLine"

    # ---------- Toggle back to Scrolling (top) ----------
    [P12Native]::Click(180, 1012)
    Start-Sleep -Milliseconds 1000
    $panelsT = @(Get-Panel $p.Id)
    $panelT = $panelsT | Select-Object -First 1
    Check 'P1.2-RETURN-TOP-WINDOW' ($panelsT.Count -eq 1 -and $panelT.Rect -eq '(0,0 1920x60)') "after reverse toggle rect=$($panelT.Rect)"
    $waT = Get-WorkArea; $trayT = Get-TrayInfo; $expT = Get-ExplorerInfo
    Check 'P1.2-RETURN-WORKAREA' (Test-HostUnchanged $waT $trayT $expT $wa0 $tray0 $exp0) "WorkArea=$waT Tray=$($trayT.Rect) ExplorerPID=$($expT.Id)"
    Save-Screenshot 'returned-top-1920x1080.png'

    Start-Sleep -Milliseconds 300
    $logAll = @(Get-Content $logPath | Select-Object -Skip $logBefore)
    $geomAll = @(Get-GeometryLines $logAll)
    $revLines = @()
    if ($geomAll.Count -gt $geomFwd.Count) { $revLines = @($geomAll[$geomFwd.Count..($geomAll.Count - 1)]) }
    $revInter = @($revLines | Where-Object { $r = Get-Requested $_; $r -ne '0,0 1920x60' -and $r -ne '0,992 1920x40' })
    $revLast = if ($revLines.Count) { Get-Requested $revLines[-1] } else { '' }
    Check 'P1.2-TRANSITION-REVERSE' ($revLines.Count -ge 100 -and $revInter.Count -ge 50 -and $revLast -eq '0,0 1920x60') "reverse geometry samples=$($revLines.Count), intermediate window rects=$($revInter.Count), final requested=$revLast"
    if ($revInter.Count -ge 2) {
        $step = [Math]::Max(1, [int]($revInter.Count / 5))
        $samples = @()
        for ($i = 0; $i -lt $revInter.Count; $i += $step) {
            $samples += ("p=" + (Get-Progress $revInter[$i]) + " req=" + (Get-Requested $revInter[$i]))
        }
        Emit ("  bottom->top samples: " + ($samples -join ' | '))
    }

    # ---------- Exit through the bar power button ----------
    [P12Native]::Click(1898, 30)
    $exited = $p.WaitForExit(6000)
    $code = if ($exited) { $p.ExitCode } else { $null }
    Start-Sleep -Milliseconds 300
    $left = @(Get-Process Hyprora -ErrorAction SilentlyContinue)
    $waE = Get-WorkArea; $trayE = Get-TrayInfo; $expE = Get-ExplorerInfo
    Check 'P1.2-EXIT' ($exited -and $code -eq 0 -and $left.Count -eq 0) "exit click -> exited=$exited code=$code remaining Hyprora processes=$($left.Count)"
    Check 'P1.2-EXIT-WORKAREA' (Test-HostUnchanged $waE $trayE $expE $wa0 $tray0 $exp0) "WorkArea=$waE Tray=$($trayE.Rect) ExplorerPID=$($expE.Id) unchanged after exit"

    $logAll | Set-Content -Path (Join-Path $EvidenceDir 'p1.2-run-log.txt') -Encoding UTF8
    Emit ("=== P1.2 SUMMARY: pass={0} fail={1} ===" -f $script:pass, $script:fail)
}
catch {
    Emit ("HARNESS ERROR: " + $_.Exception.Message)
    Emit ($_.ScriptStackTrace)
}
finally {
    $transcript | Set-Content -Path $transcriptPath -Encoding UTF8
    Get-Process Hyprora -ErrorAction SilentlyContinue | ForEach-Object { try { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue } catch {} }
}
