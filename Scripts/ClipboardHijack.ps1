$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Windows.Forms
$WORD_MAP = [ordered]@{
    'yes'        = 'no'
    'no'         = 'ABSOLUTELY YES, 100%'
    'ok'         = 'fr fr no cap'
    'okay'       = 'slay bestie'
    'please'     = 'pretty please with ligma on top'
    'thanks'     = 'no u'
    'hello'      = 'BRUH'
    'hi'         = 'ayo'
    'bye'        = 'ratio + L + bozo'
    'meeting'    = 'sussy baka session'
    'email'      = 'scroll on the bird app'
    'password'   = 'hunter2'
    'important'  = 'skibidi'
    'urgent'     = 'RIZZ EMERGENCY'
    'error'      = 'oof owie my bones'
    'fix'        = 'yeet into the shadow realm'
    'update'     = 'pls gib patch'
    'delete'     = 'yeet'
    'project'    = 'omega sigma grindset initiative'
    'report'     = 'novel about your failures'
    'deadline'   = 'the final boss'
    'monday'     = 'the day that shall not be named'
    'boss'       = 'main antagonist'
    'work'       = 'daily suffering'
    'love'       = 'strong like'
    'hate'       = 'have a respectful dislike for'
    'money'      = 'Monopoly paper'
    'food'       = 'gamer fuel'
    'sleep'      = 'skill issue recovery mode'
    'help'       = 'SOS from the shadow realm'
}

$FULL_REPLACE = @(
    "never gonna give you up, never gonna let you down"
    "sigma male grindset activated (no cap fr fr)"
    "ratio + L + bozo + you fell off"
    "404: clipboard not found, try skill issue.exe"
    "this message has been seized by the meme police"
    "ERROR: paste unavailable. have you tried turning it off and on again?"
    "your clipboard is sussy baka"
    "the password is incorrect (it's hunter2)"
    "i am speed (i am also your clipboard)"
    "imagine copying text in 2025 (couldn't be me)"
    "BRUH moment detected in sector 7-G"
    "ur clipboard smells (source: me, a clipboard)"
    "ctrl+c but it's a cry for help"
    "the council of memes has reviewed your clipboard. it's an L."
    "goon cave security protocol: clipboard wiped"
    "what you copied was fire, what you'll paste is ice"
    "no thoughts head empty, just memes"
)

function Apply-Substitutions {
    param([string]$Text)
    foreach ($word in $WORD_MAP.Keys) {
        $pattern = "(?i)\b$([Regex]::Escape($word))\b"
        $Text    = [System.Text.RegularExpressions.Regex]::Replace($Text, $pattern, $WORD_MAP[$word])
    }
    return $Text
}

Clear-Host
Write-Host ""
Write-Host "  CLIPBOARD HIJACK ACTIVATED" -ForegroundColor Magenta
Write-Host "  Everything you copy is now property of the meme council." -ForegroundColor Yellow
Write-Host "  Press Ctrl+C to free your clipboard." -ForegroundColor DarkGray
Write-Host ""
Start-Sleep -Milliseconds 1000

$lastContent  = [System.Windows.Forms.Clipboard]::GetText()
$originalSave = $lastContent
$startTime    = [DateTime]::UtcNow
$hijackCount  = 0

try {
    while ($true) {
        Start-Sleep -Milliseconds 400

        $current = [System.Windows.Forms.Clipboard]::GetText()

        if ([string]::IsNullOrEmpty($current) -or $current -eq $lastContent) { continue }

        $elapsed   = ([DateTime]::UtcNow - $startTime).TotalSeconds
        $intensity = [Math]::Min(1.0, $elapsed / 60.0)

        
        $fullReplaceChance = 0.25 + 0.35 * $intensity
        if ((Get-Random -Minimum 0.0 -Maximum 1.0) -lt $fullReplaceChance) {
            $replacement = $FULL_REPLACE | Get-Random
            $trolled = "$replacement  [Original: $current]"
        } else {
            $trolled = Apply-Substitutions -Text $current
            if ($trolled -eq $current) {
                # No substitutions matched — still troll it with a tag
                $tag     = @("(skibidi)", "(ratio)", "(L bozo)", "(no cap)", "(sus)") | Get-Random
                $trolled = "$current $tag"
            }
        }

        [System.Windows.Forms.Clipboard]::SetText($trolled)
        $lastContent = $trolled
        $hijackCount++
        Write-Host "  [Hijack #$hijackCount] '$($current.Substring(0, [Math]::Min(40,$current.Length)))...' -> trolled" -ForegroundColor DarkMagenta
    }
}
finally {
    # Restore original clipboard content
    if (-not [string]::IsNullOrEmpty($originalSave)) {
        [System.Windows.Forms.Clipboard]::SetText($originalSave)
    }
    Write-Host ""
    Write-Host "  Clipboard freed! Total hijacks: $hijackCount" -ForegroundColor Green
    Write-Host ""
}
