#Requires -Version 7.4
param([string] $Folder = "$PSScriptRoot/../dist/packages")
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/../module/GliderUI/Private/Platform.ps1"
$manifest = Get-Content -Raw -LiteralPath "$Folder/manifest.json" | ConvertFrom-Json -AsHashtable
foreach ($rid in $script:supportedServerRids) {
    $path = (Resolve-Path -LiteralPath "$Folder/$rid.zip").Path
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $manifest[$rid]) {
        throw "Digest mismatch for $rid"
    }
    $zip = [IO.Compression.ZipFile]::OpenRead($path)
    try {
        $base = "module/GliderUI.Server.$rid"
        $server = "$base/bin/net11.0/GliderUI.Server"
        $appHost = if ($rid.StartsWith('win-')) { "$server.exe" } else { $server }
        foreach ($entry in @('LICENSE', 'module/GliderUI/GliderUI.psd1', 'module/GliderUI/bin/net11.0/GliderUI.dll',
                "$base/GliderUI.Server.$rid.psd1", "$server.dll", "$server.runtimeconfig.json", $appHost)) {
            if (!$zip.GetEntry($entry)) { throw "Missing $entry in $rid" }
        }
        if ($zip.Entries.FullName -match '(^examples/|\.pdb$|^/|\\|\.\./)') { throw "Unexpected file in $rid" }
        if ($rid.StartsWith('linux-')) {
            $reader = [IO.BinaryReader]::new($zip.GetEntry($appHost).Open())
            try { $header = $reader.ReadBytes(20) } finally { $reader.Dispose() }
            $machine = if ($rid -eq 'linux-x64') { 62 } else { 183 }
            if ([BitConverter]::ToString($header, 0, 5) -ne '7F-45-4C-46-02' -or $header[18] -ne $machine) {
                throw "Incorrect ELF architecture in $rid"
            }
        }
        Write-Host "Verified $rid"
    } finally { $zip.Dispose() }
}
