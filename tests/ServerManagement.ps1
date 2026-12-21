# Exercise server selection without downloading packages or changing installed modules.
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '../module/GliderUI'
. "$root/Private/Platform.ps1"
. "$root/Public/Install-GLIServer.ps1"

$originalPath = $env:PSModulePath
$originalInstall = $env:GLIDERUI_AUTO_INSTALL
$testRoot = [IO.Directory]::CreateTempSubdirectory('GliderUI-test-').FullName
$script:moduleRootPath = Join-Path $testRoot 'GliderUI/0.8.0'
$serverName = GetServerModuleName
$script:attempts = 0

function New-TestServer([string]$Version) {
    $moduleBase = Join-Path $testRoot "$serverName/$Version"
    $null = New-Item -ItemType Directory -Force -Path "$moduleBase/bin/$serverNetVersion"
    Set-Content -LiteralPath "$moduleBase/$serverName.psd1" -Value "@{ ModuleVersion = '$Version' }"
    $script:testExe = Join-Path $moduleBase "bin/$serverNetVersion/GliderUI.Server$(GetExecutableExtension)"
    Set-Content -LiteralPath $script:testExe -Value 'test'
}

# Stand in for PSResourceGet at the network boundary.
function Install-PSResource {
    [CmdletBinding()]
    param($Name, $Version, $Scope, $Repository, [switch]$PassThru, [switch]$TrustRepository,
          [switch]$Prerelease, [switch]$Reinstall)
    $script:attempts++
    if ($Name -ne $serverName -or $Version -ne '0.8.0' -or $Scope -ne 'CurrentUser' -or
        $Repository[0] -ne 'PSGallery' -or !$PassThru -or !$Reinstall -or $TrustRepository) {
        throw 'Unexpected installation parameters.'
    }
    New-TestServer $Version
    [pscustomobject]@{ Name = $Name; Version = $Version }
}

try {
    $env:PSModulePath = $testRoot + [IO.Path]::PathSeparator + "$PSHOME/Modules"
    $null = New-Item -ItemType Directory -Path $script:moduleRootPath
    Set-Content "$script:moduleRootPath/GliderUI.psd1" "@{ ModuleVersion = '0.8.0' }"
    New-TestServer '0.7.2'
    $oldServer = $script:testExe
    $env:GLIDERUI_AUTO_INSTALL = '0'
    try {
        ResolveServerExecutable
        throw 'Offline mode accepted the wrong version.'
    } catch {
        if ($_.Exception.Message -notlike '*installation is disabled*') { throw }
    }
    $env:GLIDERUI_AUTO_INSTALL = '1'
    try {
        ResolveServerExecutable "$testRoot/missing"
        throw 'Explicit server root was ignored.'
    } catch {
        if ($_.Exception.Message -notlike 'Missing *') { throw }
    }
    if ($script:attempts) { throw 'Unexpected network request.' }
    $found = ResolveServerExecutable
    if (!$found -or $found -ne $script:testExe -or !(Test-Path $oldServer)) { throw 'Version selection failed.' }
    if ((ResolveServerExecutable) -ne $found -or $script:attempts -ne 1) { throw 'Server was not reused.' }
    $other = Join-Path (Split-Path (Split-Path $found)) 'net10.0'
    $null = New-Item -ItemType Directory -Path $other
    Copy-Item -LiteralPath $found -Destination $other
    Remove-Item -LiteralPath $found
    if (GetServerExePath) { throw 'Accepted a server for an older runtime.' }
    if ((ResolveServerExecutable) -ne $found -or $script:attempts -ne 2) { throw 'Repair failed.' }
    'Server management passed'
} finally {
    $env:PSModulePath = $originalPath
    $env:GLIDERUI_AUTO_INSTALL = $originalInstall
    if ([IO.Path]::GetDirectoryName($testRoot) -eq [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetTempPath()) -and
        [IO.Path]::GetFileName($testRoot).StartsWith('GliderUI-test-')) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}
