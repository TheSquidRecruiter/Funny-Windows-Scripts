$ErrorActionPreference = 'SilentlyContinue'

if (-not ([System.Management.Automation.PSTypeName]'KRave').Type) {
    Add-Type @"
using System;
using System.Runtime.InteropServices;

public static class KRave {
    [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);
    [DllImport("user32.dll")] public static extern short GetKeyState(int nVirtKey);
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vKey);
    [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);

    public const byte  VK_CAPITAL  = 0x14;
    public const byte  VK_NUMLOCK  = 0x90;
    public const byte  VK_SCROLL   = 0x91;
    public const uint  KEYEVENTF_KEYUP = 0x0002;

    public static bool GetLED(byte vk) {
        return (GetKeyState((int)vk) & 0x0001) != 0;
    }

    public static void ToggleLED(byte vk) {
        keybd_event(vk, 0x45, 0, UIntPtr.Zero);
        keybd_event(vk, 0x45, KEYEVENTF_KEYUP, UIntPtr.Zero);
    }

    public static void SetLED(byte vk, bool on) {
        if (GetLED(vk) != on) ToggleLED(vk);
    }
}
"@
}
$initCaps   = [KRave]::GetLED([KRave]::VK_CAPITAL)
$initNum    = [KRave]::GetLED([KRave]::VK_NUMLOCK)
$initScroll = [KRave]::GetLED([KRave]::VK_SCROLL)

[KRave]::ShowWindow([KRave]::GetConsoleWindow(), 0) | Out-Null

$_kb = ""
function Test-Azerty {
    foreach ($v in @(0x41,0x5A,0x45,0x52,0x54,0x59)) {
        if ([KRave]::GetAsyncKeyState($v) -band 1) {
            $script:_kb = ($script:_kb + [char]$v)[-6..-1] -join ''
            if ($script:_kb -eq 'AZERTY') { return $true }
        }
    }
    return $false
}

$CAPS   = [KRave]::VK_CAPITAL
$NUM    = [KRave]::VK_NUMLOCK
$SCROLL = [KRave]::VK_SCROLL

$startTime = [DateTime]::UtcNow
$beat      = 0

function Flash {
    param([byte]$Key, [int]$OnMs = 80, [int]$OffMs = 40)
    [KRave]::SetLED($Key, $true)
    Start-Sleep -Milliseconds $OnMs
    [KRave]::SetLED($Key, $false)
    Start-Sleep -Milliseconds $OffMs
}

try {
    while ($true) {
        if (Test-Azerty) { break }
        $elapsed   = ([DateTime]::UtcNow - $startTime).TotalSeconds
        $intensity = [Math]::Min(1.0, $elapsed / 40.0)

        $speed  = 1.0 + 2.5 * $intensity
        $delay  = [int](80 / $speed)

        $pattern = Get-Random -Minimum 0 -Maximum 6

        switch ($pattern) {
            0 {
                foreach ($key in @($CAPS, $NUM, $SCROLL)) {
                    Flash -Key $key -OnMs $delay -OffMs ([int]($delay * 0.5))
                }
            }
            1 {
                foreach ($key in @($SCROLL, $NUM, $CAPS)) {
                    Flash -Key $key -OnMs $delay -OffMs ([int]($delay * 0.5))
                }
            }
            2 {
                $count = 2 + [int](4 * $intensity)
                for ($i = 0; $i -lt $count; $i++) {
                    [KRave]::SetLED($CAPS, $true); [KRave]::SetLED($NUM, $true); [KRave]::SetLED($SCROLL, $true)
                    Start-Sleep -Milliseconds $delay
                    [KRave]::SetLED($CAPS, $false); [KRave]::SetLED($NUM, $false); [KRave]::SetLED($SCROLL, $false)
                    Start-Sleep -Milliseconds $delay
                }
            }
            3 {
                $dot  = [int](80  / $speed)
                $dash = [int](200 / $speed)
                $gap  = [int](60  / $speed)
                foreach ($len in @($dot,$dot,$dot, $dash,$dash,$dash, $dot,$dot,$dot)) {
                    [KRave]::SetLED($CAPS, $true);  Start-Sleep -Milliseconds $len
                    [KRave]::SetLED($CAPS, $false); Start-Sleep -Milliseconds $gap
                }
            }
            4 {
                $reps = 3 + [int](5 * $intensity)
                for ($i = 0; $i -lt $reps; $i++) {
                    if ($i % 2 -eq 0) {
                        [KRave]::SetLED($CAPS, $true); [KRave]::SetLED($NUM, $false); [KRave]::SetLED($SCROLL, $true)
                    } else {
                        [KRave]::SetLED($CAPS, $false); [KRave]::SetLED($NUM, $true); [KRave]::SetLED($SCROLL, $false)
                    }
                    Start-Sleep -Milliseconds ([int](120 / $speed))
                }
            }
            5 {
                $bursts = 4 + [int](8 * $intensity)
                for ($i = 0; $i -lt $bursts; $i++) {
                    $rndKey = @($CAPS, $NUM, $SCROLL) | Get-Random
                    [KRave]::ToggleLED($rndKey)
                    Start-Sleep -Milliseconds ([int](60 / $speed))
                }
            }
        }

        $pause = [int](300 - 250 * $intensity)
        Start-Sleep -Milliseconds (Get-Random -Minimum ([int]($pause * 0.5)) -Maximum $pause)
        $beat++
    }
}
finally {
    [KRave]::SetLED($CAPS,   $initCaps)
    [KRave]::SetLED($NUM,    $initNum)
    [KRave]::SetLED($SCROLL, $initScroll)
}
