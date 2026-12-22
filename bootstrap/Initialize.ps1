#Requires -Version 7.7
# Return the verified local module path without changing the caller's session.
param(
    [uri] $PackageRoot = 'https://raw.githubusercontent.com/SaihonFox/GliderUI/packages'
)
$ErrorActionPreference = 'Stop'
if (!$PackageRoot.IsAbsoluteUri -or ($PackageRoot.Scheme -ne 'https' -and
    !($PackageRoot.IsLoopback -and $PackageRoot.Scheme -eq 'http'))) {
    throw 'An HTTPS package source is required.'
}

$rid = [Runtime.InteropServices.RuntimeInformation]::RuntimeIdentifier
$cache = switch ($rid) {
    { $_ -in 'win-x64', 'win-arm64' } { Join-Path $env:LOCALAPPDATA 'GliderUI/Packages' }
    'osx-arm64' { Join-Path $HOME 'Library/Caches/GliderUI/Packages' }
    { $_ -in 'linux-x64', 'linux-arm64' } {
        $base = if ($env:XDG_CACHE_HOME) { $env:XDG_CACHE_HOME } else { Join-Path $HOME '.cache' }
        Join-Path $base 'GliderUI/Packages'
    }
    default { throw "Unsupported PowerShell runtime: $rid. Use native PowerShell 7.7+ on Windows, Linux or Apple Silicon." }
}
$url = $PackageRoot.AbsoluteUri.TrimEnd('/')
$manifest = Invoke-RestMethod "$url/manifest.json" -MaximumRetryCount 2
$hash = $manifest.$rid
if ($hash -isnot [string] -or $hash -notmatch '^[a-fA-F0-9]{64}$') {
    throw "Invalid or missing SHA-256 for $rid."
}
$dest = Join-Path $cache $hash
$modulePath = 'module/GliderUI/GliderUI.psd1'
$exe = if ($IsWindows) { 'GliderUI.Server.exe' } else { 'GliderUI.Server' }
$required = @($modulePath, 'module/GliderUI/bin/net11.0/GliderUI.dll', "module/GliderUI.Server.$rid/bin/net11.0/$exe")
function Test-Package([string] $Folder) {
    foreach ($file in $required) {
        if (!(Test-Path -LiteralPath (Join-Path $Folder $file) -PathType Leaf)) { return $false }
    }
    return $true
}
if (!(Test-Package $dest)) {
    if (Test-Path -LiteralPath $dest) { throw "Incomplete GliderUI cache. Remove '$dest' and retry." }
    $temp = Join-Path $cache ([guid]::NewGuid().ToString('N'))
    $null = [IO.Directory]::CreateDirectory($temp)
    try {
        $zip = Join-Path $temp 'package.zip'
        $stage = Join-Path $temp 'files'
        Write-Host "Downloading GliderUI for $rid..."
        Invoke-WebRequest "$url/$rid.zip?sha256=$hash" -OutFile $zip -MaximumRetryCount 2 -ProgressAction SilentlyContinue
        if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $hash) {
            throw "SHA-256 mismatch for $rid. The package was not installed."
        }
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $stage)
        if (!(Test-Package $stage)) { throw "Incomplete GliderUI package for $rid." }
        # Windows scanners may briefly hold extracted files. Another process can also win the race.
        for ($attempt = 0; ; $attempt++) {
            try {
                [IO.Directory]::Move($stage, $dest)
                break
            } catch [IO.IOException], [UnauthorizedAccessException] {
                if (Test-Package $dest) { break }
                if ($attempt -ge 5) { throw }
                Start-Sleep -Milliseconds (100 * [Math]::Pow(2, $attempt))
            }
        }
    } finally {
        Remove-Item -LiteralPath $temp -Recurse -Force
    }
}
Join-Path $dest $modulePath
