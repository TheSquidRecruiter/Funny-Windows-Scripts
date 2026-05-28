
$ErrorActionPreference = 'SilentlyContinue'

if (-not ([System.Management.Automation.PSTypeName]'GhostCursorAPI').Type) {
    Add-Type @"
using System;
using System.Runtime.InteropServices;

public static class GhostCursorAPI {
    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X, Y; }

    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
    [DllImport("user32.dll")] public static extern int GetSystemMetrics(int n);
}
"@
}

$SW = [GhostCursorAPI]::GetSystemMetrics(0)
$SH = [GhostCursorAPI]::GetSystemMetrics(1)
$CX = $SW / 2
$CY = $SH / 2

Clear-Host
Write-Host ""
Write-Host "  BOO! Your cursor is haunted!" -ForegroundColor Cyan
Write-Host "  Press Ctrl+C to exorcise the ghost." -ForegroundColor DarkGray
Write-Host ""
Start-Sleep -Milliseconds 1500

$startTime = [DateTime]::UtcNow

function Glide-To {
    param([int]$TargetX, [int]$TargetY, [int]$Steps = 8, [int]$StepMs = 12)
    $p = New-Object GhostCursorAPI+POINT
    [GhostCursorAPI]::GetCursorPos([ref]$p) | Out-Null
    for ($i = 1; $i -le $Steps; $i++) {
        $t  = $i / $Steps
        $et = $t * $t * (3.0 - 2.0 * $t)   # smoothstep easing
        $x  = [int]($p.X + ($TargetX - $p.X) * $et)
        $y  = [int]($p.Y + ($TargetY - $p.Y) * $et)
        [GhostCursorAPI]::SetCursorPos($x, $y) | Out-Null
        Start-Sleep -Milliseconds $StepMs
    }
}

try {
    while ($true) {
        $elapsed   = ([DateTime]::UtcNow - $startTime).TotalSeconds
        $intensity = [Math]::Min(1.0, $elapsed / 45.0)

        $pause = [int](2000 - 1700 * $intensity)
        Start-Sleep -Milliseconds (Get-Random -Minimum ([int]($pause * 0.6)) -Maximum $pause)

        $mode = Get-Random -Minimum 0 -Maximum 5

        switch ($mode) {
            0 {
                # Hard teleport to a random position
                $tx = Get-Random -Minimum 50 -Maximum ($SW - 50)
                $ty = Get-Random -Minimum 50 -Maximum ($SH - 50)
                [GhostCursorAPI]::SetCursorPos($tx, $ty) | Out-Null
            }
            1 {
                # Creepy glide to a random position
                $tx = Get-Random -Minimum 80 -Maximum ($SW - 80)
                $ty = Get-Random -Minimum 80 -Maximum ($SH - 80)
                Glide-To -TargetX $tx -TargetY $ty -Steps 14 -StepMs 10
            }
            2 {
                # Flee to the nearest screen edge
                $p = New-Object GhostCursorAPI+POINT
                [GhostCursorAPI]::GetCursorPos([ref]$p) | Out-Null
                $dists = @(
                    @{ D = $p.X;         X = 0;    Y = $p.Y },
                    @{ D = $SW - $p.X;   X = $SW;  Y = $p.Y },
                    @{ D = $p.Y;         X = $p.X; Y = 0    },
                    @{ D = $SH - $p.Y;   X = $p.X; Y = $SH  }
                )
                $nearest = $dists | Sort-Object { $_.D } | Select-Object -First 1
                Glide-To -TargetX $nearest.X -TargetY $nearest.Y -Steps 10 -StepMs 8
            }
            3 {
                # Spin in a circle around the current cursor position
                $p = New-Object GhostCursorAPI+POINT
                [GhostCursorAPI]::GetCursorPos([ref]$p) | Out-Null
                $radius = Get-Random -Minimum 80 -Maximum 200
                $spins  = 1 + [int](2 * $intensity)
                $total  = 36 * $spins
                for ($i = 0; $i -lt $total; $i++) {
                    $a  = $i * [Math]::PI * 2.0 / 36.0
                    $x  = [int]($p.X + $radius * [Math]::Cos($a))
                    $y  = [int]($p.Y + $radius * [Math]::Sin($a) * 0.6)
                    [GhostCursorAPI]::SetCursorPos($x, $y) | Out-Null
                    Start-Sleep -Milliseconds 14
                }
            }
            4 {
                # Spiral toward screen center then explode outward
                $p = New-Object GhostCursorAPI+POINT
                [GhostCursorAPI]::GetCursorPos([ref]$p) | Out-Null
                $steps = 40
                for ($i = 0; $i -lt $steps; $i++) {
                    $t   = $i / ($steps - 1)
                    $r   = (1.0 - $t) * 220.0
                    $a   = $t * [Math]::PI * 4.0
                    $x   = [int]($CX + $r * [Math]::Cos($a))
                    $y   = [int]($CY + $r * [Math]::Sin($a) * 0.55)
                    [GhostCursorAPI]::SetCursorPos($x, $y) | Out-Null
                    Start-Sleep -Milliseconds 12
                }
                # Burst to random edge
                $tx = Get-Random -Minimum 0 -Maximum $SW
                $ty = if ((Get-Random -Minimum 0 -Maximum 2) -eq 0) { 0 } else { $SH }
                Glide-To -TargetX $tx -TargetY $ty -Steps 8 -StepMs 6
            }
        }
    }
}
finally {
    # Return cursor to center so user can regain control easily
    [GhostCursorAPI]::SetCursorPos($CX, $CY) | Out-Null
    Write-Host ""
    Write-Host "  Ghost exorcised! Your cursor is free!" -ForegroundColor Green
    Write-Host ""
}
