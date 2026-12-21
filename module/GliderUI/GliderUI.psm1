
param(
    [bool]$IsForegroundRunspace = $true,
    [String]$ServerModuleRoot
)

$privateScripts = @(Get-ChildItem $PSScriptRoot/Private/*.ps1 -Exclude _*)
$publicScripts = @(Get-ChildItem $PSScriptRoot/Public/*.ps1)
foreach ($private:script in ($privateScripts + $publicScripts)) {
    . $script.FullName
}

if (WriteErrorIfRidNotSupported) {
    return
}

$clientDll = "$PSScriptRoot/bin/$($script:clientNetVersion)/GliderUI.dll"
if (!(Test-Path -LiteralPath $clientDll -PathType Leaf)) {
    throw "Missing $clientDll. Run ./Build.ps1 in the repository or reinstall the module."
}
$engineType = 'GliderUI.Engine' -as [type]
if ($engineType -and $engineType.Assembly.Location -ne [IO.Path]::GetFullPath($clientDll)) {
    throw 'Another GliderUI assembly is loaded. Start a fresh PowerShell session.'
}
Import-Module $clientDll -ErrorAction Stop

$script:isMainRunspace = $false
if ($IsForegroundRunspace) {
    $script:isMainRunspace = [GliderUI.Engine]::Get().AcquireMainRunspace()
}

$MyInvocation.MyCommand.ScriptBlock.Module.OnRemove = {
    [GliderUI.Engine]::Get().TermRunspace()
    if ($script:isMainRunspace) {
        [GliderUI.Engine]::Get().ReleaseMainRunspace()
    }
}

$modulePath = $MyInvocation.MyCommand.Path
if ($script:isMainRunspace) {
    try {
        $serverPath = ResolveServerExecutable $ServerModuleRoot
        [GliderUI.Engine]::Get().InitMainRunspace($serverPath, $host, $modulePath, $IsForegroundRunspace)
    } catch {
        [GliderUI.Engine]::Get().ReleaseMainRunspace()
        $script:isMainRunspace = $false
        throw
    }
} else {
    [GliderUI.Engine]::Get().InitSubRunspace($IsForegroundRunspace)
}
