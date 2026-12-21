<#
.SYNOPSIS
Shows a trusted Avalonia XAML view, optionally reloading it when saved.

.DESCRIPTION
Hosts a UserControl or other non-window control in a stable window. Hot reload
replaces the control tree, keeping the window and its DataContext. A failed
edit leaves the previous view visible. Close the window to stop watching.

.PARAMETER Path
Literal path of a trusted .axaml or .xaml file.

.PARAMETER OnLoaded
Called with the new view and the host window before each successful swap.
Use it to attach event handlers to the new controls.

.EXAMPLE
Show-GLIXaml ./View.axaml -HotReload -Title 'Preview'
#>
function Show-GLIXaml {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Path,
        [switch]$HotReload,
        [object]$DataContext,
        [scriptblock]$OnLoaded,
        [string]$Title,
        [ValidateRange(1, 16384)][int]$Width = 680,
        [ValidateRange(1, 16384)][int]$Height = 440
    )

    $ErrorActionPreference = 'Stop'
    $file = Get-Item -LiteralPath $Path
    if ($file -isnot [IO.FileInfo]) { throw "Expected a XAML file: $Path" }
    if (!$Title) { $Title = $file.Name }
    $window = [GliderUI.Avalonia.Controls.Window]::new()
    $window.Title = $Title
    $window.Width = $Width
    $window.Height = $Height
    if ($null -ne $DataContext) { $window.DataContext = $DataContext }

    $state = @{ Closed = $false }
    $window.AddClosed({ param($state) $state.Closed = $true }, $state)
    $current = $null
    $lastSource = $null
    $lastError = $null
    $shown = $false
    try {
        do {
            try {
                # Read by path so atomic file replacements and rapid saves work too.
                $source = [IO.File]::ReadAllText($file.FullName)
                if ($source -cne $lastSource) {
                    $lastSource = $source
                    $candidate = $null
                    try {
                        $document = [xml]$source
                        if (!$document.DocumentElement -or $document.DocumentElement.LocalName -eq 'Window') {
                            throw 'Use a UserControl or another child control as the XAML root.'
                        }
                        $candidate = [GliderUI.Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse($source, $null)
                        if ($candidate -isnot [GliderUI.Avalonia.Controls.Control] -or
                            $candidate -is [GliderUI.Avalonia.Controls.TopLevel]) {
                            throw 'The XAML root must be a child control.'
                        }
                        if ($OnLoaded) { $null = & $OnLoaded $candidate $window }
                        $window.Content = $candidate
                    } catch {
                        if ($candidate -is [GliderUI.IGliderUIObject]) { Remove-GLIObject $candidate }
                        throw
                    }
                    $old = $current
                    $current = $candidate
                    if ($old) { Remove-GLIObject $old }
                    $window.Title = $Title
                    $lastError = $null
                }
            } catch {
                if (!$HotReload) { throw }
                $message = $_.Exception.Message
                if ($message -ne $lastError) {
                    Write-Warning "$($file.Name) — $message"
                    $window.Title = "$Title (XAML error)"
                    $lastError = $message
                }
                if ($_.Exception.GetBaseException() -is [IO.IOException]) { $lastSource = $null }
            }
            if (!$shown) {
                $window.Show()
                $shown = $true
            }
            if (!$HotReload) { break }

            # Keep RPC events on the calling runspace. No background job outlives the window.
            $clock = [Diagnostics.Stopwatch]::StartNew()
            while (!$state.Closed -and $clock.ElapsedMilliseconds -lt 250) {
                [GliderUI.Engine]::Get().IdleUpdateRunspace()
                Start-Sleep -Milliseconds 20
            }
        } until ($state.Closed)
        $window.WaitForClosed()
    } finally {
        if ($shown -and !$state.Closed) { $window.Close() }
        if ($current) { Remove-GLIObject $current }
        Remove-GLIObject $window
    }
}
