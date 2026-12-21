using namespace GliderUI
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/../module/GliderUI"
$path = [IO.Path]::GetTempFileName()
$original = Get-Content "$PSScriptRoot/../examples/HotReload.axaml" -Raw
$check = @{ Loads = 0; Recovered = $false; Error = $null }
$model = [DataSource]@{ Name = 'Initial'; Clicks = 0 }
try {
    [IO.File]::WriteAllText($path, $original)
    Show-GLIXaml $path -HotReload -DataContext $model -OnLoaded {
        param($view, $hostWindow)
        $check.Loads++
        $check.Window = $hostWindow
        $check.View = $view
        $view.AddLoaded({
            param($check)
            try {
                $window = $check.Window
                $box = $check.View.FindControl('nameBox')
                if ($check.Loads -eq 1) {
                    $check.FirstWindow = $window
                    $box.Text = 'Retained'
                    $window.DataContext.Clicks++
                    [IO.File]::WriteAllText($path, '<UserControl')
                    return
                }
                if ($window -ne $check.FirstWindow -or $box.Text -ne 'Retained' -or
                    $model.Clicks -ne 1 -or $check.View.Content.Spacing -ne 28) {
                    throw 'The window, updated spacing or bound state was lost.'
                }
                $check.Recovered = $true
            } catch {
                $check.Error = $_
            }
            $check.Window.Close()
        }, $check)
    } 3>&1 | ForEach-Object {
        if ($_ -is [Management.Automation.WarningRecord]) {
            if ($check.Loads -ne 1 -or $check.Window.Content -ne $check.View -or $check.Warning) {
                throw "Unexpected reload failure: $_"
            }
            $check.Warning = $_
            [IO.File]::WriteAllText("$path.next", $original.Replace('Spacing="16"', 'Spacing="28"'))
            [IO.File]::Move("$path.next", $path, $true)
        }
    }
    if ($check.Error) { throw $check.Error }
    if (!$check.Warning -or !$check.Recovered -or $check.Loads -ne 2) { throw 'Reload test failed.' }
    'Hot reload passed'
} finally {
    [IO.File]::Delete($path)
    [IO.File]::Delete("$path.next")
}
