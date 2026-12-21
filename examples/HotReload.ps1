using namespace GliderUI

$ErrorActionPreference = 'Stop'
#Requires -Version 7.7

$localModule = Join-Path $PSScriptRoot '../module/GliderUI/GliderUI.psd1'
if (!(Test-Path -LiteralPath $localModule)) { $localModule = 'GliderUI' }
Import-Module $localModule -ErrorAction Stop

$model = [DataSource]@{ Name = 'GliderUI'; Clicks = 0 }
Show-GLIXaml "$PSScriptRoot/HotReload.axaml" -Title 'Hot Reload' -Width 560 -Height 360 -HotReload -DataContext $model -OnLoaded {
    param($view, $window)
    $button = $view.FindControl('increment')
    if ($button) {
        $button.AddClick({ param($data) $data.Clicks++ }, $window.DataContext)
    }
}
