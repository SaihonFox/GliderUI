#Requires -Version 7.7
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)] [string] $Script,
    [Parameter(Mandatory)] [uri] $BaseUrl,
    [ValidateSet('win-x64', 'win-arm64', 'osx-arm64')] [string[]] $Runtime = @('win-x64'),
    [string] $Output = "$PSScriptRoot/../dist",
    [string[]] $Include = @()
)

$ErrorActionPreference = 'Stop'
if (!$BaseUrl.IsAbsoluteUri -or $BaseUrl.UserInfo -or $BaseUrl.Query -or $BaseUrl.Fragment -or
    ($BaseUrl.Scheme -ne 'https' -and !($BaseUrl.Scheme -eq 'http' -and $BaseUrl.IsLoopback))) {
    throw 'BaseUrl must be an HTTPS directory URL without credentials, query or fragment. HTTP is allowed on localhost for tests.'
}
. "$PSScriptRoot/New-GliderArchive.ps1"
$app = Get-Item -LiteralPath $Script
if ($app.Name -notmatch '^[a-zA-Z0-9_-]+\.ps1$') { throw 'Use a simple script name such as QuickStart.ps1.' }
$name = $app.BaseName
$assets = @($app)
$view = Join-Path $app.DirectoryName "$name.axaml"
if (Test-Path -LiteralPath $view -PathType Leaf) { $assets += Get-Item -LiteralPath $view }
foreach ($path in $Include) {
    $asset = Get-Item -LiteralPath $path
    if ($asset.PSIsContainer -or $asset.Name -in $assets.Name) { throw "Expected a unique resource file: $path" }
    $assets += $asset
}

# Official PowerShell v7.7.1 release ZIP digests, pinned in the generated launcher.
$hashes = @{
    'win-x64' = '8f4c3878c8da9a5a599c23294fd585ab3c4269a4ec140cf18b7904cdca132a48'
    'win-arm64' = 'b0717912547d5ec7c1cf02ab61543fe1034ac6d1e91a4bba96d317cab5b9fe42'
}
$Output = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output)
$launcher = Join-Path $Output "$name.ps1"
if ($launcher -in $assets.FullName) { throw 'Choose an output directory separate from the source script.' }
$null = [IO.Directory]::CreateDirectory($Output)
$packages = foreach ($rid in ($Runtime | Sort-Object -Unique)) {
    $zip = Join-Path $Output "$name-$rid.zip"
    New-GliderArchive $rid $zip $assets
    $digest = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
    $portable = if ($hashes[$rid]) { "; PowerShell = '$($hashes[$rid])'" } else { '' }
    "        '$rid' = @{ App = '$digest'$portable }"
    Write-Host "Created $zip"
}
$template = Get-Content -LiteralPath "$PSScriptRoot/Launcher.ps1.template" -Raw
$base = $BaseUrl.AbsoluteUri.TrimEnd('/').Replace("'", "''")
$source = $template.Replace('@PACKAGES@', ($packages -join [Environment]::NewLine)).Replace('@NAME@', $name).Replace('@BASE@', $base)
[IO.File]::WriteAllText($launcher, $source, [Text.UTF8Encoding]::new($false))
Write-Host "Created $launcher"
