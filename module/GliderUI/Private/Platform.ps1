$script:clientNetVersion = 'net11.0'
$script:serverNetVersion = $script:clientNetVersion
$script:supportedServerRids = @(
    'win-x64'
    'win-arm64'
    'osx-arm64'
    'linux-x64'
    'linux-arm64'
)
$script:moduleRootPath = Split-Path $PSScriptRoot -Parent

function GetExecutableExtension() {
    if ($IsWindows) {
        '.exe'
    } else {
        ''
    }
}

function GetRid() {
    [System.Runtime.InteropServices.RuntimeInformation]::RuntimeIdentifier
}

function GetServerModuleName() {
    $rid = GetRid
    "GliderUI.Server.$rid"
}

function GetServerExePath($ModuleRoot) {
    $name = GetServerModuleName
    $version = GetGliderUIVersion
    $fileName = "GliderUI.Server$(GetExecutableExtension)"
    $query = $name
    if ($ModuleRoot) {
        $query = Join-Path $ModuleRoot $name
        if (!(Test-Path -LiteralPath "$query/$name.psd1" -PathType Leaf)) { return }
    }
    $modules = Get-Module -Name $query -ListAvailable -Refresh | Where-Object Version -eq $version
    foreach ($candidate in $modules) {
        $path = Join-Path $candidate.ModuleBase "bin/$serverNetVersion/$fileName"
        if (Test-Path -LiteralPath $path -PathType Leaf) { return $path }
    }
}

function SetServerExecutablePermission([string]$Path) {
    if (!$IsWindows) {
        $mode = [IO.File]::GetUnixFileMode($Path)
        if (!($mode -band [IO.UnixFileMode]::UserExecute)) {
            [IO.File]::SetUnixFileMode($Path, ($mode -bor [IO.UnixFileMode]::UserExecute))
        }
    }
}

function ResolveServerExecutable($ModuleRoot) {
    $name = GetServerModuleName
    $version = GetGliderUIVersion
    # A source checkout has a sibling server module. Never mix it with gallery binaries.
    if (!$ModuleRoot) {
        $parent = Split-Path $script:moduleRootPath -Parent
        if (Test-Path -LiteralPath (Join-Path $parent "$name/$name.psd1")) {
            $ModuleRoot = $parent
        }
    }
    $path = GetServerExePath $ModuleRoot
    if (!$path -and $ModuleRoot) {
        throw "Missing $name $version ($script:serverNetVersion) under '$ModuleRoot'. Run ./Build.ps1 -ExportApi in the project root or check ServerModuleRoot."
    }
    if (!$path -and $env:GLIDERUI_AUTO_INSTALL -in '0','false','off') {
        throw "Automatic installation is disabled. Install $name $version or unset GLIDERUI_AUTO_INSTALL."
    }
    if (!$path) {
        # Two shells can import the module at the same time.
        $mutex = [Threading.Mutex]::new($false, "GliderUI.Install.$name.$version")
        $locked = $false
        try {
            try { $locked = $mutex.WaitOne([TimeSpan]::FromMinutes(5)) }
            catch [Threading.AbandonedMutexException] { $locked = $true }
            if (!$locked) { throw "Timed out waiting for another server installation." }
            $path = GetServerExePath
            if (!$path) {
                Write-Host "Installing $name $version for the current user from PSGallery..."
                Install-GLIServer -Repository PSGallery -Scope CurrentUser -Reinstall -ErrorAction Stop
                $path = GetServerExePath
                if (!$path) { throw 'The package did not provide a compatible server executable.' }
            }
        } catch {
            throw "Could not install $name $version. Check PSGallery or run 'Install-PSResource $name -Version $version -Scope CurrentUser -Reinstall' and retry. $($_.Exception.Message)"
        } finally {
            if ($locked) { $mutex.ReleaseMutex() }
            $mutex.Dispose()
        }
    }
    SetServerExecutablePermission $path
    return $path
}

function WriteErrorIfRidNotSupported() {
    $rid = GetRid
    if ($supportedServerRids -contains $rid) {
        $false
    } else {
        Write-Error "Server runtime id [$rid] is not supported. Supported runtime ids are [$supportedServerRids]."
        $true
    }
}

function GetGliderUIVersion() {
    $psd1 = Join-Path $script:moduleRootPath 'GliderUI.psd1'
    $manifest = Import-PowerShellDataFile -Path $psd1
    $manifest.ModuleVersion
}
