$ErrorActionPreference = 'SilentlyContinue'

if (-not ([System.Management.Automation.PSTypeName]'SBC').Type) {
    Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Threading;

public static class SBC {

    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }

    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lp);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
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

    public const uint NOSIZE     = 0x0001;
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

    [DllImport("winmm.dll", CharSet = CharSet.Auto)]
    public static extern int mciSendString(string cmd, StringBuilder ret, int retLen, IntPtr cb);

    private static int _id = 0;

    public static string OpenMp3(string filePath) {
        string alias = "sbc" + Interlocked.Increment(ref _id).ToString();
        int err = mciSendString("open \"" + filePath + "\" type mpegvideo alias " + alias, null, 0, IntPtr.Zero);
        if (err != 0) return null;
        mciSendString("play " + alias, null, 0, IntPtr.Zero);
        return alias;
    }

    public static bool IsPlaying(string alias) {
        var sb = new StringBuilder(32);
        mciSendString("status " + alias + " mode", sb, 32, IntPtr.Zero);
        string s = sb.ToString().Trim().ToLower();
        return s == "playing" || s == "seeking";
    }

    public static void CloseMp3(string alias) {
        mciSendString("stop "  + alias, null, 0, IntPtr.Zero);
        mciSendString("close " + alias, null, 0, IntPtr.Zero);
    }
}
"@
}

[SBC]::ShowWindow([SBC]::GetConsoleWindow(), 0) | Out-Null

$_kb = ""
function Test-Azerty {
    foreach ($v in @(0x41,0x5A,0x45,0x52,0x54,0x59)) {
        if ([SBC]::GetAsyncKeyState($v) -band 1) {
            $script:_kb = ($script:_kb + [char]$v)[-6..-1] -join ''
            if ($script:_kb -eq 'AZERTY') { return $true }
        }
    }
    return $false
}

$SOUNDS = @(
    "67.mp3", "999-social-credit-siren.mp3", "ack.mp3",
    "among-us-role-reveal-sound.mp3", "apple-pay.mp3", "bone-crack.mp3",
    "bruh.mp3", "buzzer.mp3", "cat-laugh-meme-1.mp3", "censor-beep.mp3",
    "chicken-on-tree-screaming.mp3", "death-sound-fortnite.mp3",
    "discord-notification.mp3", "dun-dun-dunnnnnnnn.mp3",
    "emotional-damage-meme.mp3", "error-soundss.mp3", "fahhhhhhhhhhhhhh.mp3",
    "fart-button.mp3", "fart.mp3", "gey-echo.mp3", "goo-goo-gagaaa.mp3",
    "gunshottttt.mp3", "hub-intro-sound.mp3", "i-got-this-fahhhhhh.mp3",
    "indian-song.mp3", "ive-got-this-faaaaaaaaahhhhh.mp3", "lizard-button.mp3",
    "m-e-o-w.mp3", "metal-pipe-clang.mp3", "oh-shit-not-good.mp3",
    "pluh.mp3", "prowler-sound-effect.mp3", "rehehehe.mp3",
    "rizz-sound-effect.mp3", "shocked-sound.mp3", "smoke-detector-beep.mp3",
    "spongebob-fail.mp3", "taco-bell-bong.mp3", "the-undertaker-bell.mp3",
    "tuco-get-out.mp3", "vine-boom-sound.mp3",
    "what-is-this-diddy-blud-doing-on-the.mp3", "yaaaaaaaay.mp3"
)

$BASE_URL = "https://raw.githubusercontent.com/TheSquidRecruiter/Funny-Windows-Scripts/refs/heads/main/Assets/SoundBoards"
$TEMP_DIR = Join-Path $env:TEMP "SoundBoardChaos"
if (-not (Test-Path $TEMP_DIR)) { New-Item -ItemType Directory -Path $TEMP_DIR -Force | Out-Null }


$soundCache = @{}

function Resolve-LocalSounds {
    if ($PSScriptRoot) {
        $localDir = Join-Path $PSScriptRoot '..\Assets\SoundBoards'
        if (Test-Path $localDir) {
            foreach ($f in (Get-ChildItem $localDir -Filter "*.mp3")) {
                $soundCache[$f.Name] = $f.FullName
            }
        }
    }
}

function Download-Sound {
    param([string]$Name)
    $dest = Join-Path $TEMP_DIR $Name
    if (Test-Path $dest) { $soundCache[$Name] = $dest; return $dest }
    try {
        $url = "$BASE_URL/$([System.Uri]::EscapeDataString($Name))"
        Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing -TimeoutSec 15 -ErrorAction Stop | Out-Null
        $soundCache[$Name] = $dest
        return $dest
    } catch { return $null }
}

Resolve-LocalSounds

if ($soundCache.Count -lt 5) {
    $toDownload = $SOUNDS | Sort-Object { Get-Random }
    foreach ($s in $toDownload) {
        if (-not $soundCache.ContainsKey($s)) {
            Download-Sound -Name $s | Out-Null
        }
    }
}

$availableSounds = @($soundCache.Keys)
if ($availableSounds.Count -eq 0) { exit 1 }

$SW = [SBC]::GetSystemMetrics(0)
$SH = [SBC]::GetSystemMetrics(1)

$windowStates = @{}

function Sync-Windows {
    $live = @{}
    foreach ($h in [SBC]::GetWindows()) {
        $live[$h] = $true
        if (-not $windowStates.ContainsKey($h)) {
            $r = New-Object SBC+RECT
            if ([SBC]::GetWindowRect($h, [ref]$r)) {
                $windowStates[$h] = [PSCustomObject]@{
                    BaseX     = [double]$r.Left
                    BaseY     = [double]$r.Top
                    Width     = [double]($r.Right  - $r.Left)
                    Height    = [double]($r.Bottom - $r.Top)
                    X         = [double]$r.Left
                    Y         = [double]$r.Top
                    VX        = 0.0
                    VY        = 0.0
                    ShakeAmp  = 0.0
                    ShakePhase = (Get-Random -Minimum 0.0 -Maximum 6.2832)
                }
            }
        }
    }
        if (-not $live.ContainsKey($key) -or -not [SBC]::IsWindow($key)) {
            $windowStates.Remove($key)
        }
    }
}

function Kick-Windows {
    param([double]$Intensity)
    $keys = @($windowStates.Keys)
    if ($keys.Count -eq 0) { return }
    $n = [Math]::Max(1, [int][Math]::Ceiling($keys.Count * (0.15 + 0.75 * $Intensity)))
    $picked = $keys | Sort-Object { Get-Random } | Select-Object -First $n
    foreach ($h in $picked) {
        $s = $windowStates[$h]
        $kick = 180.0 + 700.0 * $Intensity
        $s.VX       += (Get-Random -Minimum (-$kick) -Maximum $kick)
        $s.VY       -= 220.0 + 600.0 * $Intensity
        $s.ShakeAmp  = [Math]::Min(90.0, $s.ShakeAmp + 5.0 + 38.0 * $Intensity)
        $s.ShakePhase += Get-Random -Minimum 0.0 -Maximum 6.2832
    }
}

function Step-Windows {
    param([double]$Dt, [double]$Intensity, [double]$T)
    if ($Dt -le 0) { return }
    foreach ($h in @($windowStates.Keys)) {
        if (-not [SBC]::IsWindow($h)) { continue }
        $s      = $windowStates[$h]
        $spring = 14.0 + 22.0 * $Intensity
        $damp   = 7.0  +  9.0 * $Intensity
        $s.VX  += (($s.BaseX - $s.X) * $spring - $s.VX * $damp) * $Dt
        $s.VY  += (($s.BaseY - $s.Y) * $spring - $s.VY * $damp) * $Dt
        $s.X   += $s.VX * $Dt
        $s.Y   += $s.VY * $Dt
        $s.ShakeAmp *= [Math]::Exp(-(4.0 + 6.0 * $Intensity) * $Dt)
        $sx     = [Math]::Sin(($T * (16.0 + 22.0 * $Intensity)) + $s.ShakePhase)           * $s.ShakeAmp
        $sy     = [Math]::Cos(($T * (14.0 + 19.0 * $Intensity)) + ($s.ShakePhase * 1.27)) * ($s.ShakeAmp * 0.6)
        $jump   = [Math]::Max(0.0, [Math]::Sin(($T * (8.0 + 10.0 * $Intensity)) + ($s.ShakePhase * 0.7))) * ($s.ShakeAmp * (0.26 + 0.14 * $Intensity))
        $x      = [int][Math]::Max(0, [Math]::Min($SW - [int]$s.Width,  [Math]::Round($s.X + $sx)))
        $y      = [int][Math]::Max(0, [Math]::Min($SH - [int]$s.Height, [Math]::Round($s.Y + $sy - $jump)))
        [SBC]::SetWindowPos($h, [IntPtr]::Zero, $x, $y, 0, 0,
            [SBC]::NOSIZE -bor [SBC]::NOZORDER -bor [SBC]::NOACTIVATE) | Out-Null
    }
}


$activeSounds = @{}

function Play-Sound {
    param([double]$Intensity)
    $name = $availableSounds | Get-Random
    $path = $soundCache[$name]
    if (-not $path -or -not (Test-Path $path)) { return }
    $alias = [SBC]::OpenMp3($path)
    if ($alias) {
        $activeSounds[$alias] = @{ Started = [DateTime]::UtcNow }
        Kick-Windows -Intensity $Intensity
    }
}

function Cleanup-Sounds {
    $now = [DateTime]::UtcNow
    foreach ($alias in @($activeSounds.Keys)) {
        $age = ($now - $activeSounds[$alias].Started).TotalSeconds
        if ($age -gt 30 -or -not [SBC]::IsPlaying($alias)) {
            [SBC]::CloseMp3($alias)
            $activeSounds.Remove($alias)
        }
    }
}

Sync-Windows
Play-Sound -Intensity 0.05

$startTime = [DateTime]::UtcNow
$lastTick  = $startTime
$T         = 0.0
$frame     = 0

try {
    while ($true) {
        if (Test-Azerty) { break }
        $now  = [DateTime]::UtcNow
        $dt   = [Math]::Min(0.1, [Math]::Max(0.001, ($now - $lastTick).TotalSeconds))
        $lastTick = $now

        $elapsed   = ($now - $startTime).TotalSeconds
        $intensity = [Math]::Min(1.0, $elapsed / 60.0)

        if ($frame % 120 -eq 0) { Sync-Windows }
        if ($frame % 30  -eq 0) { Cleanup-Sounds }

        $spawnRate      = 0.5 + (9.0 * [Math]::Pow($intensity, 1.3))
        $maxConcurrent  = 1 + [int][Math]::Floor(10 * [Math]::Pow($intensity, 1.1))
        $expected       = $spawnRate * $dt
        $spawnCount     = [int][Math]::Floor($expected)
        if ((Get-Random -Minimum 0.0 -Maximum 1.0) -lt ($expected - $spawnCount)) { $spawnCount++ }

        for ($i = 0; $i -lt $spawnCount; $i++) {
            if ($activeSounds.Count -ge ($maxConcurrent + 2)) { break }
            Play-Sound -Intensity $intensity
        }

        Step-Windows -Dt $dt -Intensity $intensity -T $T
        $T     += $dt
        $frame ++
        Start-Sleep -Milliseconds 16
    }
}
finally {
    foreach ($alias in @($activeSounds.Keys)) { [SBC]::CloseMp3($alias) }
    foreach ($h in @($windowStates.Keys)) {
        if (-not [SBC]::IsWindow($h)) { continue }
        $s = $windowStates[$h]
        [SBC]::SetWindowPos($h, [IntPtr]::Zero,
            [int][Math]::Round($s.BaseX), [int][Math]::Round($s.BaseY), 0, 0,
            [SBC]::NOSIZE -bor [SBC]::NOZORDER -bor [SBC]::NOACTIVATE) | Out-Null
    }
}
