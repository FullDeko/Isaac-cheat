param(
    [Parameter(Mandatory=$true)]
    [string]$SaveFile,
    [switch]$Apply,
    [switch]$TaintedOnly
)

$ErrorActionPreference = 'Stop'

# Format reference: TeamREPENTOGON/REPENTOGON, SaveSyncing/SaveFile.h.
# Achievement IDs: https://repentogon.com/enums/Achievement.html
# KAGE uses an arithmetic shift when constructing its CRC table.
if (-not ('Planetarium.SaveChecksum' -as [type])) {
    Add-Type -TypeDefinition @'
namespace Planetarium {
    public static class SaveChecksum {
        public static uint Calculate(byte[] bytes) {
            uint[] table = new uint[256];
            for (int i = 0; i < table.Length; i++) {
                int value = i;
                for (int bit = 0; bit < 8; bit++) {
                    value = (value & 1) != 0
                        ? (value >> 1) ^ unchecked((int)0xEDB88320)
                        : value >> 1;
                }
                table[i] = unchecked((uint)value);
            }
            uint checksum = ~0xFEDCBA76u;
            for (int i = 16; i < bytes.Length - 4; i++) {
                checksum = table[(checksum ^ bytes[i]) & 255] ^ (checksum >> 8);
            }
            return ~checksum;
        }
    }
}
'@
}

$SaveFile = (Resolve-Path -LiteralPath $SaveFile).Path
[byte[]]$original = [IO.File]::ReadAllBytes($SaveFile)
if ($original.Length -lt 700 -or
    [Text.Encoding]::ASCII.GetString($original, 0, 16) -ne 'ISAACNGSAVE09R  ' -or
    [BitConverter]::ToInt32($original, 20) -ne 1 -or
    [BitConverter]::ToInt32($original, 24) -ne 638 -or
    [BitConverter]::ToInt32($original, 28) -ne 638) {
    throw 'Unsupported save: expected the ordinary Repentance format with 638 achievement flags.'
}
if ([Planetarium.SaveChecksum]::Calculate($original) -ne
    [BitConverter]::ToUInt32($original, $original.Length - 4)) {
    throw 'Original save checksum is invalid. No changes written.'
}
for ($i = 32; $i -lt 670; $i++) {
    if ($original[$i] -gt 1) { throw 'Invalid achievement flag. No changes written.' }
}

$names = @('Isaac','Magdalene','Cain','Judas','Blue Baby','Eve','Samson','Azazel',
    'Lazarus','Eden','The Lost','Lilith','Keeper','Apollyon','The Forgotten','Bethany','Jacob')
$baseUnlocks = @(0,1,2,3,32,42,67,79,80,81,82,199,251,340,390,404,405)
[byte[]]$updated = $original.Clone()
$changed = @()
for ($i = 0; $i -lt $names.Count; $i++) {
    $achievements = @(474 + $i)
    if (-not $TaintedOnly -and $baseUnlocks[$i] -ne 0) {
        $achievements += $baseUnlocks[$i]
    }
    foreach ($id in $achievements) {
        if ($updated[32 + $id] -eq 0) {
            $updated[32 + $id] = 1
            $changed += $id
        }
    }
}
$checksum = [BitConverter]::GetBytes([Planetarium.SaveChecksum]::Calculate($updated))
[Array]::Copy($checksum, 0, $updated, $updated.Length - 4, 4)

# Only character flags and the checksum may differ.
for ($i = 0; $i -lt $updated.Length - 4; $i++) {
    if ($updated[$i] -ne $original[$i] -and ($i - 32) -notin $changed) {
        throw 'Unexpected change outside the selected flags.'
    }
}
if (-not $Apply) {
    "Validated save. Locked character flags to enable: $($changed.Count). IDs: $($changed -join ', ')"
    return
}
if (Get-Process -Name 'isaac-ng' -ErrorAction SilentlyContinue) {
    throw 'Close Isaac normally before applying. No changes written.'
}
if ($changed.Count -eq 0) {
    'All requested character flags are already unlocked. Nothing written.'
    return
}

$backup = $SaveFile + '.characters-' + [guid]::NewGuid().ToString('N') + '.bak'
$temporary = $SaveFile + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
try {
    [IO.File]::WriteAllBytes($temporary, $updated)
    # Detect a save/cloud update between inspection and replacement.
    $current = [Convert]::ToBase64String([IO.File]::ReadAllBytes($SaveFile))
    if ($current -cne [Convert]::ToBase64String($original)) {
        throw 'Save changed while preparing the update. Retry after closing the game.'
    }
    [IO.File]::Replace($temporary, $SaveFile, $backup)
    $written = [IO.File]::ReadAllBytes($SaveFile)
    if ([Convert]::ToBase64String($written) -cne [Convert]::ToBase64String($updated)) {
        throw "Verification failed. Original save is backed up at $backup"
    }
    "Unlocked $($changed.Count) character flags. Backup: $backup"
} finally {
    if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) }
}
