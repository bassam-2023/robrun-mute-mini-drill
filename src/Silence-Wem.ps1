# Makes a silent copy of a Wwise .wem sound file, with the same size and length.
#
#   Silence-Wem.ps1 -In original.wem -Out silent.wem
#
# Wwise Vorbis: every audio packet keeps its block mode and exact size, but its
# floor flags are cleared, which the decoder plays as digital silence. Header,
# codebooks, seek table and length stay the same, so the game sees a normal file.
# Wwise PCM: the samples are set to zero.
param(
    [Parameter(Mandatory = $true)][string]$In,
    [Parameter(Mandatory = $true)][string]$Out
)
$ErrorActionPreference = 'Stop'

$script:d = $null
$script:pos = 0

function Read-Bits([int]$n) {
    $v = [int64]0
    for ($i = 0; $i -lt $n; $i++) {
        $byte = $script:d[$script:pos -shr 3]
        $bit = ($byte -shr ($script:pos -band 7)) -band 1
        $v = $v -bor ([int64]$bit -shl $i)
        $script:pos++
    }
    return $v
}

function Get-ILog([int64]$v) { $r = 0; while ($v -gt 0) { $r++; $v = $v -shr 1 }; return $r }

function Get-Modes([byte[]]$setup, [int]$channels) {
    # Walks Wwise's stripped Vorbis setup (external codebooks) to reach the mode list.
    $script:d = $setup; $script:pos = 0
    $n = (Read-Bits 8) + 1
    for ($i = 0; $i -lt $n; $i++) { [void](Read-Bits 10) }                 # codebook ids
    $n = (Read-Bits 6) + 1
    for ($f = 0; $f -lt $n; $f++) {                                         # floors (floor1)
        $parts = Read-Bits 5
        $classes = @(); for ($i = 0; $i -lt $parts; $i++) { $classes += Read-Bits 4 }
        $max = -1; foreach ($c in $classes) { if ($c -gt $max) { $max = $c } }
        $dims = @()
        for ($c = 0; $c -le $max; $c++) {
            $dims += (Read-Bits 3) + 1
            $sub = Read-Bits 2
            if ($sub) { [void](Read-Bits 8) }
            for ($k = 0; $k -lt (1 -shl $sub); $k++) { [void](Read-Bits 8) }
        }
        [void](Read-Bits 2)
        $rb = Read-Bits 4
        foreach ($c in $classes) { for ($k = 0; $k -lt $dims[$c]; $k++) { [void](Read-Bits $rb) } }
    }
    $n = (Read-Bits 6) + 1
    for ($r = 0; $r -lt $n; $r++) {                                         # residues
        [void](Read-Bits 2); [void](Read-Bits 24); [void](Read-Bits 24); [void](Read-Bits 24)
        $ncls = (Read-Bits 6) + 1
        [void](Read-Bits 8)
        $casc = @()
        for ($c = 0; $c -lt $ncls; $c++) {
            $low = Read-Bits 3
            $high = if (Read-Bits 1) { Read-Bits 5 } else { 0 }
            $casc += ($high -shl 3) -bor $low
        }
        foreach ($c in $casc) { for ($b = 0; $b -lt 8; $b++) { if (($c -shr $b) -band 1) { [void](Read-Bits 8) } } }
    }
    $n = (Read-Bits 6) + 1
    $cbits = Get-ILog ($channels - 1)
    for ($m = 0; $m -lt $n; $m++) {                                         # mappings
        $submaps = if (Read-Bits 1) { (Read-Bits 4) + 1 } else { 1 }
        if (Read-Bits 1) {
            $steps = (Read-Bits 8) + 1
            for ($s = 0; $s -lt $steps; $s++) { [void](Read-Bits $cbits); [void](Read-Bits $cbits) }
        }
        if ((Read-Bits 2) -ne 0) { throw 'Unexpected sound format (mapping).' }
        if ($submaps -gt 1) { for ($c = 0; $c -lt $channels; $c++) { [void](Read-Bits 4) } }
        for ($s = 0; $s -lt $submaps; $s++) { [void](Read-Bits 8); [void](Read-Bits 8); [void](Read-Bits 8) }
    }
    $count = (Read-Bits 6) + 1
    for ($m = 0; $m -lt $count; $m++) { [void](Read-Bits 1); [void](Read-Bits 8) }
    $used = [int](($script:pos + 7) -shr 3)
    if ($used -ne $setup.Length) { throw 'Unexpected sound format (setup).' }
    return $count
}

$b = [System.IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $In).Path)
if ([Text.Encoding]::ASCII.GetString($b, 0, 4) -ne 'RIFF' -or [Text.Encoding]::ASCII.GetString($b, 8, 4) -ne 'WAVE') {
    throw 'Not a Wwise .wem sound file.'
}

# find chunks
$chunks = @{}
$off = 12
while ($off + 8 -le $b.Length) {
    $id = [Text.Encoding]::ASCII.GetString($b, $off, 4)
    $size = [BitConverter]::ToUInt32($b, $off + 4)
    $chunks[$id] = @(($off + 8), [int64]$size)
    $off += 8 + $size + ($size -band 1)
}
if (-not $chunks.ContainsKey('fmt ') -or -not $chunks.ContainsKey('data')) { throw 'Not a Wwise .wem sound file.' }
$fo = [int]$chunks['fmt '][0]; $fs = $chunks['fmt '][1]
$do = [int]$chunks['data'][0]; $ds = [int]$chunks['data'][1]
$codec = [BitConverter]::ToUInt16($b, $fo)
$channels = [BitConverter]::ToUInt16($b, $fo + 2)
$bits = [BitConverter]::ToUInt16($b, $fo + 14)

if ($codec -eq 0xFFFE -and $fs -eq 0x18 -and $bits -eq 16) {
    [Array]::Clear($b, $do, $ds)                                            # PCM: zero samples
} elseif ($codec -eq 0xFFFF -and $fs -eq 0x42) {
    $setupOff = [BitConverter]::ToUInt32($b, $fo + 0x18 + 0x10)
    $audioOff = [BitConverter]::ToUInt32($b, $fo + 0x18 + 0x14)
    $setupSize = [BitConverter]::ToUInt16($b, $do + $setupOff)
    $setup = New-Object byte[] $setupSize
    [Array]::Copy($b, $do + $setupOff + 2, $setup, 0, $setupSize)
    $modes = Get-Modes $setup $channels
    $keep = (1 -shl (Get-ILog ($modes - 1))) - 1
    $p = $do + $audioOff; $end = $do + $ds
    while ($p + 2 -le $end) {
        $size = [BitConverter]::ToUInt16($b, $p)
        $pay = $p + 2
        if ($size -eq 0 -or $pay + $size -gt $end) { break }
        $b[$pay] = $b[$pay] -band $keep                                     # keep block mode
        if ($size -gt 1) { [Array]::Clear($b, $pay + 1, $size - 1) }        # floors unused -> silence
        $p = $pay + $size
    }
    if ($p -ne $end) { throw 'Unexpected sound format (packets).' }
} else {
    throw ('Unsupported sound format (codec 0x{0:X4}).' -f $codec)
}

[System.IO.File]::WriteAllBytes($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out), $b)
