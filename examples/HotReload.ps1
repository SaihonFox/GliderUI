using namespace GliderUI

$ErrorActionPreference = 'Stop'
#Requires -Version 7.7

$localModule = if ($PSScriptRoot) {
    $manifest = Join-Path $PSScriptRoot '../module/GliderUI/GliderUI.psd1'
    if (Test-Path -LiteralPath $manifest) { $manifest } else { 'GliderUI' }
} else {
    $init = Invoke-RestMethod 'https://raw.githubusercontent.com/SaihonFox/GliderUI/main/bootstrap/Initialize.ps1' -ErrorAction Stop
    & ([scriptblock]::Create($init))
}
Import-Module $localModule -ErrorAction Stop

$viewPath = if ($PSScriptRoot) { Join-Path $PSScriptRoot 'HotReload.axaml' } else { [IO.Path]::GetTempFileName() }
try {
    if (!$PSScriptRoot) {
        Invoke-WebRequest 'https://raw.githubusercontent.com/SaihonFox/GliderUI/main/examples/HotReload.axaml' -OutFile $viewPath
        Write-Host "Edit $viewPath to preview changes."
    }
    $model = [DataSource]@{ Name = 'GliderUI'; Clicks = 0 }
    Show-GLIXaml $viewPath -Title 'Hot Reload' -Width 560 -Height 360 -HotReload -DataContext $model -OnLoaded {
        param($view, $window)
        $button = $view.FindControl('increment')
        if ($button) {
            $button.AddClick({ param($data) $data.Clicks++ }, $window.DataContext)
        }
    }
} finally {
    if (!$PSScriptRoot) { Remove-Item -LiteralPath $viewPath -Force }
}
