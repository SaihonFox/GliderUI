using namespace GliderUI.Avalonia.Controls

#Requires -Version 7.7

$localModule = if ($PSScriptRoot) {
    $manifest = Join-Path $PSScriptRoot '../module/GliderUI/GliderUI.psd1'
    if (Test-Path -LiteralPath $manifest) { $manifest } else { 'GliderUI' }
} else {
    $init = Invoke-RestMethod 'https://raw.githubusercontent.com/SaihonFox/GliderUI/main/bootstrap/Initialize.ps1' -ErrorAction Stop
    & ([scriptblock]::Create($init))
}
Import-Module $localModule -ErrorAction Stop

$win = [Window]::new()
$win.Title = 'Hello from PowerShell!'
$win.Width = 400
$win.Height = 200

$button = [Button]::new()
$button.Content = 'Click Me'
$button.HorizontalAlignment = 'Center'
$button.VerticalAlignment = 'Center'
$button.AddClick({
        $button.Content = 'Clicked!'
    })

$win.Content = $button
# Show() shows the window but does not block the script.
$win.Show()
$win.WaitForClosed()
