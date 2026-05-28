$ErrorActionPreference = 'SilentlyContinue'

if (-not ([System.Management.Automation.PSTypeName]'FakeErrAPI').Type) {
    Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class FakeErrAPI {
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vKey);
    [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
}
"@
}
[FakeErrAPI]::ShowWindow([FakeErrAPI]::GetConsoleWindow(), 0) | Out-Null

$_kb = ""
function Test-Azerty {
    foreach ($v in @(0x41,0x5A,0x45,0x52,0x54,0x59)) {
        if ([FakeErrAPI]::GetAsyncKeyState($v) -band 1) {
            $script:_kb = ($script:_kb + [char]$v)[-6..-1] -join ''
            if ($script:_kb -eq 'AZERTY') { return $true }
        }
    }
    return $false
}

$ERROR_MESSAGES = @(
    @{ T = "Critical System Failure";     M = "Your PC has detected a critical failure in module BRAIN.EXE`n`nError code: 0x0000BRUH`n`nPlease restart your life." },
    @{ T = "Windows Defender Alert";      M = "Threat detected: SKILL_ISSUE.exe`n`nThis file is attempting to delete your confidence.`n`nRecommended action: Touch grass." },
    @{ T = "RAM Error";                   M = "Your RAM is running out of memory.`n`nOnly 0 bytes remaining for coherent thoughts.`n`nConsider adding more braincells." },
    @{ T = "Printer Error";              M = "The printer on LPT1 is on fire.`n`nPlease extinguish printer and try again.`n`nError: PC LOAD LETTER" },
    @{ T = "Driver Update Required";      M = "Your graphics driver is outdated.`n`nYour monitor is threatening to go on strike.`n`nPlease bribe it with a better wallpaper." },
    @{ T = "Disk Space Warning";          M = "C:\\ is full.`n`nReason: You have too many memes.`n`nPlease delete some cringe to continue." },
    @{ T = "Network Error";               M = "Connection to the internet lost.`n`nPossible cause: Wi-Fi is judging your search history.`n`nError code: 404_DIGNITY_NOT_FOUND" },
    @{ T = "Windows Update";              M = "Mandatory update installing: COMMON_SENSE_2025.exe`n`nDo not turn off your computer.`n`nEstimated time: forever" },
    @{ T = "System Shock";                M = "svchost.exe (32) has consumed 100% of your will to live.`n`nEnd task? (This may cause data loss, existential dread, or both)" },
    @{ T = "Security Alert";              M = "Your webcam detected a suspicious entity.`n`nDescription: you, staring at this error message.`n`nPlease go touch grass immediately." },
    @{ T = "Kernel Panic";                M = "KERNEL_VIBES_UNMATCHED`n`n*** STOP: 0x000000GG ***`n`nYour kernel cannot handle this much L energy." },
    @{ T = "Audio Device Error";          M = "No audio output device detected.`n`nSolution: Have you tried turning up the rizz?`n`nRizz level: 0 (critical)" },
    @{ T = "License Expired";             M = "Your license for BEING_NORMAL.exe has expired.`n`nPlease purchase a subscription to: Sigma Male Grindset Premium`n`nOr continue as a free-tier NPC." },
    @{ T = "Firewall Alert";              M = "Incoming connection blocked:`n`nSource: REALITY.EXE`n`nReason: you are not ready.`n`nAction taken: Denied (ratio applied)" },
    @{ T = "Low Battery";                M = "Brain.bat battery at 3%.`n`nConnect to a charger (sleep, water, food) immediately.`n`nHibernation in T-minus 5 minutes." },
    @{ T = "Error 42";                    M = "An unknown error has occurred.`n`nError description: Error description unavailable.`n`nHelp: There is no help." },
    @{ T = "Disk Defragmentation";        M = "Your thought processes are severely fragmented.`n`nDefragmentation required: estimated 8 hours of sleep.`n`nProgress: [####......] 43%" },
    @{ T = "Update Completed";            M = "PERSONALITY_UPDATE_3.0 failed to install.`n`nRolling back to previous version: boring.`n`nRestart required: of your entire life." },
    @{ T = "Clipboard Error";             M = "Clipboard content has been corrupted.`n`nOriginal content: [REDACTED]`n`nReplaced with: never gonna give you up" },
    @{ T = "System Restore";             M = "System Restore cannot restore this PC to the point`n`nbefore you opened this script.`n`nRIP." }
)

$trackedProcs = [System.Collections.Generic.List[System.Diagnostics.Process]]::new()
$MAX_DIALOGS  = 10

function Spawn-FakeError {
    param([hashtable]$ErrorEntry)
    if ($trackedProcs.Count -ge $MAX_DIALOGS) { return }

    $script = @"
Add-Type -AssemblyName System.Windows.Forms
[System.Windows.Forms.MessageBox]::Show(
    '$($ErrorEntry.M.Replace("'","''"))',
    '$($ErrorEntry.T.Replace("'","''"))',
    [System.Windows.Forms.MessageBoxButtons]::OK,
    [System.Windows.Forms.MessageBoxIcon]::Error
) | Out-Null
"@
    $bytes   = [System.Text.Encoding]::Unicode.GetBytes($script)
    $encoded = [Convert]::ToBase64String($bytes)
    $p = Start-Process powershell -ArgumentList @(
        "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden",
        "-EncodedCommand", $encoded
    ) -PassThru -ErrorAction SilentlyContinue
    if ($p) { [void]$trackedProcs.Add($p) }
}


function Purge-Dead {
    for ($i = $trackedProcs.Count - 1; $i -ge 0; $i--) {
        if ($trackedProcs[$i].HasExited) { $trackedProcs.RemoveAt($i) }
    }
}


$startTime = [DateTime]::UtcNow
$shuffled  = $ERROR_MESSAGES | Sort-Object { Get-Random }
$msgIndex  = 0

try {
    while ($true) {
        if (Test-Azerty) { break }
        $elapsed   = ([DateTime]::UtcNow - $startTime).TotalSeconds
        $intensity = [Math]::Min(1.0, $elapsed / 50.0)

        Purge-Dead

        if ($trackedProcs.Count -lt $MAX_DIALOGS) {
            $entry = $shuffled[$msgIndex % $shuffled.Count]
            $msgIndex++
            Spawn-FakeError -ErrorEntry $entry
        }


        $delay = [int](4000 - 3500 * $intensity)
        Start-Sleep -Milliseconds (Get-Random -Minimum ([int]($delay * 0.7)) -Maximum $delay)
    }
}
finally {
    foreach ($p in $trackedProcs) {
        if (-not $p.HasExited) {
            Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
        }
    }
}
