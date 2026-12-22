#Requires -Version 7.4
param([string] $Output = "$PSScriptRoot/../dist/packages")

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/New-GliderArchive.ps1"
. "$PSScriptRoot/../module/GliderUI/Private/Platform.ps1"
$Output = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output)
$null = [IO.Directory]::CreateDirectory($Output)
$manifest = [ordered]@{}
foreach ($rid in $script:supportedServerRids) {
    $zip = Join-Path $Output "$rid.zip"
    New-GliderArchive $rid $zip
    $manifest[$rid] = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
    Write-Host "Created $zip"
}
$manifest | ConvertTo-Json | Set-Content -LiteralPath "$Output/manifest.json" -Encoding utf8NoBOM
