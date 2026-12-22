function New-GliderArchive {
    param([string] $rid, [string] $zip, [IO.FileInfo[]] $assets = @())

    $root = Split-Path $PSScriptRoot
    $server = "GliderUI.Server.$rid"
    $module = Join-Path $root 'module'
    $clientVersion = (Import-PowerShellDataFile "$module/GliderUI/GliderUI.psd1").ModuleVersion
    $serverVersion = (Import-PowerShellDataFile "$module/$server/$server.psd1").ModuleVersion
    if ($clientVersion -ne $serverVersion) { throw "$server version does not match the client." }
    $exe = if ($rid -like 'win-*') { 'GliderUI.Server.exe' } else { 'GliderUI.Server' }
    foreach ($required in 'GliderUI/bin/net11.0/GliderUI.dll', "$server/bin/net11.0/$exe") {
        if (!(Test-Path -LiteralPath "$module/$required" -PathType Leaf)) {
            throw "Missing $required. Run ./Build.ps1 for the target platform or use -BuildAllRuntimes."
        }
    }

    $tmp = "$zip.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        $archive = [IO.Compression.ZipFile]::Open($tmp, 'Create')
        try {
            function Add-Entry($File, $Entry) {
                $null = [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $File, $Entry, 'Optimal')
            }
            foreach ($asset in $assets) { Add-Entry $asset.FullName "examples/$($asset.Name)" }
            Add-Entry "$root/LICENSE" 'LICENSE'
            foreach ($item in 'GliderUI/GliderUI.psd1', 'GliderUI/GliderUI.psm1', 'GliderUI/Public',
                    'GliderUI/Private', 'GliderUI/bin/net11.0', "$server/$server.psd1", "$server/bin/net11.0") {
                foreach ($file in Get-ChildItem -LiteralPath "$module/$item" -Recurse -File) {
                    if ($file.Extension -eq '.pdb') { continue }
                    $relative = [IO.Path]::GetRelativePath($module, $file.FullName).Replace('\', '/')
                    Add-Entry $file.FullName "module/$relative"
                }
            }
        } finally { $archive.Dispose() }
        [IO.File]::Move($tmp, $zip, $true)
    } finally {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp }
    }
}
