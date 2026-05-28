Add-Type @"
using System;
using System.Runtime.InteropServices;
using System.Collections.Generic;
using System.Text;

public class WinAPI {
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lp);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern int  GetWindowText(IntPtr hWnd, StringBuilder sb, int n);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT r);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr z, int x, int y, int cx, int cy, uint f);
    [DllImport("user32.dll")] public static extern IntPtr GetShellWindow();
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
    [DllImport("kernel32.dll")] public static extern uint GetCurrentProcessId();
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vKey);
    [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);

    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lp);

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int L, T, R, B; }

    public const uint NOSIZE   = 0x0001;
    public const uint NOZORDER = 0x0004;
    public const uint NOACT    = 0x0010;

    public static List<IntPtr> GetWindows() {
        IntPtr shell   = GetShellWindow();
        uint   selfPid = GetCurrentProcessId();
        var    list    = new List<IntPtr>();
        EnumWindows((hWnd, _) => {
            if (!IsWindowVisible(hWnd)) return true;
            if (IsIconic(hWnd))        return true;
            if (hWnd == shell)         return true;
            uint pid;
            GetWindowThreadProcessId(hWnd, out pid);
            if (pid == selfPid) return true;
            var sb = new StringBuilder(256);
            if (GetWindowText(hWnd, sb, 256) == 0) return true;
            string t = sb.ToString().Trim();
            if (t == "" || t == "Program Manager") return true;
            list.Add(hWnd);
            return true;
        }, IntPtr.Zero);
        return list;
    }
}
"@

Add-Type @"
public class Screen2 {
    [System.Runtime.InteropServices.DllImport("user32.dll")]
    public static extern int GetSystemMetrics(int n);
}
"@

$SW = [Screen2]::GetSystemMetrics(0)
$SH = [Screen2]::GetSystemMetrics(1)
$CX = $SW / 2.0
$CY = $SH / 2.0

[WinAPI]::ShowWindow([WinAPI]::GetConsoleWindow(), 0) | Out-Null

$_kb = ""
function Test-Azerty {
    foreach ($v in @(0x41,0x5A,0x45,0x52,0x54,0x59)) {
        if ([WinAPI]::GetAsyncKeyState($v) -band 1) {
            $script:_kb = ($script:_kb + [char]$v)[-6..-1] -join ''
            if ($script:_kb -eq 'AZERTY') { return $true }
        }
    }
    return $false
}
$PI2 = 2.0 * [Math]::PI

$saved    = @{}
$liveAngle = @{}

function Refresh-Windows {
    $fresh = [WinAPI]::GetWindows()
    foreach ($h in $fresh) {
        if (-not $saved.ContainsKey($h)) {
            $r = New-Object WinAPI+RECT
            if ([WinAPI]::GetWindowRect($h, [ref]$r)) {
                $saved[$h]     = @{ X=$r.L; Y=$r.T; W=($r.R-$r.L); H=($r.B-$r.T) }
                $liveAngle[$h] = $PI2 * (Get-Random -Minimum 0 -Maximum 100) / 100.0
            }
        }
    }
    $toRemove = @()
    foreach ($h in @($saved.Keys)) {
        if ($fresh -notcontains $h) { $toRemove += $h }
    }
    foreach ($h in $toRemove) {
        $saved.Remove($h)
        $liveAngle.Remove($h)
    }
}

Refresh-Windows
$N = $saved.Count

if ($N -eq 0) { exit }

$FRAME_MS   = 8
$frame      = 0
$masterAngle = 0.0

$easeFrames = 36
for ($f = 0; $f -lt $easeFrames; $f++) {
    $t = $f / ($easeFrames - 1)
    $e = 1 - [Math]::Pow(1 - $t, 3)
    $idx = 0    
    foreach ($h in @($saved.Keys)) {
        $p  = $saved[$h]
        $ox = $p.X + $p.W/2 - $CX
        $oy = $p.Y + $p.H/2 - $CY
        $sa = [Math]::Atan2($oy, $ox)
        $sr = [Math]::Sqrt($ox*$ox + $oy*$oy)
        $norm = if ($saved.Count -gt 1) { $idx / ($saved.Count - 1) } else { 0.0 }
        $tr = 80 + $norm * ($SW * 0.34)
        $r  = $sr + ($tr - $sr) * $e
        $a  = $sa + $e * ($PI2 * $idx / [Math]::Max($saved.Count,1))
        $nx = [int]($CX + $r * [Math]::Cos($a) - $p.W/2)
        $ny = [int]($CY + $r * [Math]::Sin($a) * 0.50 - $p.H/2)
        [WinAPI]::SetWindowPos($h, [IntPtr]::Zero, $nx, $ny, 0, 0,
            [WinAPI]::NOSIZE -bor [WinAPI]::NOZORDER -bor [WinAPI]::NOACT) | Out-Null
        $idx++
    }
    Start-Sleep -Milliseconds 11
}

try {
    while ($true) {
        if (Test-Azerty) { break }
        if ($frame % 90 -eq 0) { Refresh-Windows }

        $cyclePos  = ($masterAngle % ($PI2 * 6)) / ($PI2 * 6)
        $vortexPulse  = 1.0 + 0.28 * [Math]::Sin($masterAngle * 0.18)
        $speedBoost   = 1.0 + 0.55 * [Math]::Pow([Math]::Sin($masterAngle * 0.09), 2)
        $tiltY        = 0.44 + 0.10 * [Math]::Sin($masterAngle * 0.07)

        $keys = @($saved.Keys)
        $total = $keys.Count
        for ($i = 0; $i -lt $total; $i++) {
            $h    = $keys[$i]
            $p    = $saved[$h]
            $norm = if ($total -gt 1) { $i / ($total - 1) } else { 0.0 }

            $baseR   = (75 + $norm * ($SW * 0.36)) * $vortexPulse
            $b1      = [Math]::Sin($masterAngle * 2.1 + $i * 0.7) * 38
            $b2      = [Math]::Sin($masterAngle * 1.1 - $i * 0.4) * 18
            $b3      = [Math]::Sin($masterAngle * 3.3 + $i * 1.2) * 10
            $radius  = $baseR + $b1 + $b2 + $b3

            $kepler  = 1.0 - $norm * 0.42
            $offset  = $PI2 * $i / [Math]::Max($total, 1)
            $wobble  = [Math]::Sin($masterAngle * 0.5 + $i) * 0.12
            $theta   = $masterAngle * $kepler * $speedBoost + $offset + $wobble

            $wx = [int]($CX + $radius * [Math]::Cos($theta) - $p.W / 2)
            $wy = [int]($CY + $radius * [Math]::Sin($theta) * $tiltY - $p.H / 2)

            [WinAPI]::SetWindowPos($h, [IntPtr]::Zero, $wx, $wy, 0, 0,
                [WinAPI]::NOSIZE -bor [WinAPI]::NOZORDER -bor [WinAPI]::NOACT) | Out-Null
        }

        $masterAngle += 0.072 * $speedBoost
        if ($masterAngle -gt $PI2 * 10000) { $masterAngle -= $PI2 * 10000 }

        $frame++
        Start-Sleep -Milliseconds $FRAME_MS
    }
} finally {
    foreach ($h in @($saved.Keys)) {
        $p = $saved[$h]
        [WinAPI]::SetWindowPos($h, [IntPtr]::Zero,
            $p.X, $p.Y, $p.W, $p.H,
            [WinAPI]::NOZORDER -bor [WinAPI]::NOACT) | Out-Null
    }
}