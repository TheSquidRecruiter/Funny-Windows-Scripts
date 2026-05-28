$ErrorActionPreference = 'SilentlyContinue'

if (-not ([System.Management.Automation.PSTypeName]'WRC').Type) {
    Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class WRC {
    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }

    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lp);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
    [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern IntPtr GetShellWindow();
    [DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr z, int x, int y, int cx, int cy, uint f);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("kernel32.dll")] public static extern uint GetCurrentProcessId();
    [DllImport("user32.dll")] public static extern int GetSystemMetrics(int n);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);

    public const uint NOZORDER   = 0x0004;
    public const uint NOACTIVATE = 0x0010;

    public static List<IntPtr> GetWindows() {
        IntPtr shell = GetShellWindow();
        uint   self  = GetCurrentProcessId();
        var    list  = new List<IntPtr>();
        EnumWindows((h, _) => {
            if (!IsWindowVisible(h) || IsIconic(h) || h == shell) return true;
            if (GetWindowTextLength(h) == 0) return true;
            uint pid; GetWindowThreadProcessId(h, out pid);
            if (pid == self) return true;
            var sb = new StringBuilder(256);
            GetWindowText(h, sb, 256);
            string t = sb.ToString().Trim();
            if (string.IsNullOrWhiteSpace(t) || t == "Program Manager") return true;
            list.Add(h);
            return true;
        }, IntPtr.Zero);
        return list;
    }
}
"@
}

$SW = [WRC]::GetSystemMetrics(0)
$SH = [WRC]::GetSystemMetrics(1)

# ── Capture original window sizes at startup ──────────────────────────────────
$originals = @{}

function Snapshot-Windows {
    foreach ($h in [WRC]::GetWindows()) {
        if (-not $originals.ContainsKey($h)) {
            $r = New-Object WRC+RECT
            if ([WRC]::GetWindowRect($h, [ref]$r)) {
                $originals[$h] = @{
                    X = $r.Left; Y = $r.Top
                    W = $r.Right - $r.Left
                    H = $r.Bottom - $r.Top
                }
            }
        }
    }
}

# ── Resize a window to a "chaos" dimension ────────────────────────────────────
function Chaos-Resize {
    param([IntPtr]$Handle, [double]$Intensity)

    if (-not [WRC]::IsWindow($Handle)) { return }

    $mode = Get-Random -Minimum 0 -Maximum 4

    switch ($mode) {
        0 {
            # Tiny stamp
            $w = Get-Random -Minimum 120 -Maximum 280
            $h = Get-Random -Minimum 80  -Maximum 180
        }
        1 {
            # Tall & skinny
            $w = Get-Random -Minimum 80  -Maximum 200
            $h = Get-Random -Minimum 400 -Maximum ($SH - 50)
        }
        2 {
            # Wide & flat
            $w = Get-Random -Minimum 600 -Maximum ($SW - 50)
            $h = Get-Random -Minimum 60  -Maximum 140
        }
        3 {
            # Huge (nearly fullscreen)
            $w = Get-Random -Minimum ([int]($SW * 0.7)) -Maximum ($SW - 10)
            $h = Get-Random -Minimum ([int]($SH * 0.7)) -Maximum ($SH - 40)
        }
    }

    # Keep window on-screen
    $orig = $originals[$Handle]
    $x    = if ($orig) { [Math]::Max(0, [Math]::Min($orig.X, $SW - $w)) } else { 0 }
    $y    = if ($orig) { [Math]::Max(0, [Math]::Min($orig.Y, $SH - $h)) } else { 0 }

    [WRC]::SetWindowPos($Handle, [IntPtr]::Zero, $x, $y, $w, $h,
        [WRC]::NOZORDER -bor [WRC]::NOACTIVATE) | Out-Null
}

Clear-Host
Write-Host ""
Write-Host "  WINDOW RESIZE CHAOS" -ForegroundColor Yellow
Write-Host "  Your windows will never be the same size twice." -ForegroundColor DarkYellow
Write-Host "  Press Ctrl+C to restore everything." -ForegroundColor DarkGray
Write-Host ""

Snapshot-Windows
Start-Sleep -Milliseconds 1200

$startTime = [DateTime]::UtcNow

try {
    while ($true) {
        $elapsed   = ([DateTime]::UtcNow - $startTime).TotalSeconds
        $intensity = [Math]::Min(1.0, $elapsed / 60.0)

        # Snapshot any new windows that appeared
        if ([int]($elapsed * 10) % 30 -eq 0) { Snapshot-Windows }

        # Pick how many windows to resize this round
        $allHandles = @($originals.Keys | Where-Object { [WRC]::IsWindow($_) })
        if ($allHandles.Count -gt 0) {
            $count = [Math]::Max(1, [int][Math]::Ceiling($allHandles.Count * (0.2 + 0.6 * $intensity)))
            $targets = $allHandles | Sort-Object { Get-Random } | Select-Object -First $count
            foreach ($h in $targets) {
                Chaos-Resize -Handle $h -Intensity $intensity
            }
        }

        # Interval: starts at 2.5s, shrinks to 0.4s
        $delay = [int](2500 - 2100 * $intensity)
        Start-Sleep -Milliseconds (Get-Random -Minimum ([int]($delay * 0.7)) -Maximum $delay)
    }
}
finally {
    Write-Host ""
    Write-Host "  Restoring all window sizes..." -ForegroundColor Yellow
    foreach ($h in @($originals.Keys)) {
        if (-not [WRC]::IsWindow($h)) { continue }
        $o = $originals[$h]
        [WRC]::SetWindowPos($h, [IntPtr]::Zero, $o.X, $o.Y, $o.W, $o.H,
            [WRC]::NOZORDER -bor [WRC]::NOACTIVATE) | Out-Null
    }
    Write-Host "  All windows restored. Your layout lives another day." -ForegroundColor Green
    Write-Host ""
}
