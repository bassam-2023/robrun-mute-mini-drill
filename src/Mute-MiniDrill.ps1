# Mutes (or restores) the Mini Drill sound in ROB RUN.
#
#   Mute-MiniDrill.ps1            make the Mini Drill silent
#   Mute-MiniDrill.ps1 -Restore   put the original sound back
#
# Only one file is changed: 343156663.wem in the game's sound cache
# (%USERPROFILE%\AppData\LocalLow\Kefir\ROB RUN\Media). The game's install
# folder is never touched. A backup of the original goes in the "backup"
# folder next to this kit.
param([switch]$Restore)

$ErrorActionPreference = 'Stop'
$SoundId = '343156663'
$Media   = Join-Path $env:USERPROFILE 'AppData\LocalLow\Kefir\ROB RUN\Media'
$Target  = Join-Path $Media "$SoundId.wem"
$Kit     = Split-Path -Parent $PSScriptRoot
$Backup  = Join-Path $Kit 'backup'
$Saved   = Join-Path $Backup "$SoundId.wem"

function Get-Md5($path) { (Get-FileHash -Algorithm MD5 -LiteralPath $path).Hash.ToLower() }
function Say($text, $color = 'Gray') { Write-Host $text -ForegroundColor $color }

Say ''
Say 'ROB RUN - Mini Drill mute' White
Say '-------------------------' White

if (Get-Process -Name 'ROB RUN' -ErrorAction SilentlyContinue) {
    Say 'ROB RUN is running. Close the game first, then run this again.' Yellow
    exit 1
}
if (-not (Test-Path -LiteralPath $Target)) {
    Say "Couldn't find the Mini Drill sound file:" Yellow
    Say "  $Target"
    Say 'Start ROB RUN once and let it finish loading (it downloads its sounds then), close it, and run this again.'
    exit 1
}

if ($Restore) {
    if (-not (Test-Path -LiteralPath $Saved)) {
        Say 'There is no backup in this kit, so there is nothing to restore from.' Yellow
        Say "To get the sound back anyway, delete these two files and start the game; it should download them again:"
        Say "  $Target"
        Say "  $Target.md5"
        exit 1
    }
    Copy-Item -LiteralPath $Saved -Destination $Target -Force
    Say 'Done: the original Mini Drill sound is back.' Green
    exit 0
}

$tmp = Join-Path $env:TEMP "$SoundId.silent.wem"
try {
    & (Join-Path $PSScriptRoot 'Silence-Wem.ps1') -In $Target -Out $tmp
} catch {
    Say "The sound file isn't in a format this kit understands (maybe a game update changed it). Nothing was changed." Red
    Say "Details: $($_.Exception.Message)"
    exit 1
}

if ((Get-Md5 $tmp) -eq (Get-Md5 $Target)) {
    Remove-Item -LiteralPath $tmp -Force
    Say 'The Mini Drill is already muted. Nothing to do.' Green
    exit 0
}

New-Item -ItemType Directory -Force -Path $Backup | Out-Null
Copy-Item -LiteralPath $Target -Destination $Saved -Force
# Only the .wem is replaced. The .wem.md5 next to it stays as the game wrote it,
# so the game keeps treating its copy as up to date.
Copy-Item -LiteralPath $tmp -Destination $Target -Force
Remove-Item -LiteralPath $tmp -Force
Say 'Done: the Mini Drill is now silent.' Green
Say "Original saved in: $Saved"
exit 0
