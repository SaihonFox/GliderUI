<div align="center">

<img width="400" alt="gliderui_banner" src="https://github.com/user-attachments/assets/3e3dbc61-7f0c-43be-a04a-1481ab35ea90" />

[![GitHub license](https://img.shields.io/github/license/mdgrs-mei/GliderUI)](https://github.com/mdgrs-mei/GliderUI/blob/main/LICENSE)
[![PowerShell Gallery](https://img.shields.io/powershellgallery/p/GliderUI)](https://www.powershellgallery.com/packages/GliderUI)
[![PowerShell Gallery](https://img.shields.io/powershellgallery/dt/GliderUI)](https://www.powershellgallery.com/packages/GliderUI)

Cross-platform Desktop GUI framework for PowerShell powered by Avalonia.

https://github.com/user-attachments/assets/aa53a0b8-d478-4897-bc82-d10c804c98b1

</div>

## Requirements

- PowerShell 7.7 or newer
- Windows (win-x64/win-arm64), macOS (osx-arm64) or Linux (linux-x64/linux-arm64)

## Run an example directly from GitHub

Open PowerShell 7.7 or later and run the following command.

```powershell
irm https://raw.githubusercontent.com/SaihonFox/GliderUI/main/examples/Animations.ps1 | iex
```

From Terminal on Apple Silicon macOS or a Linux desktop, use native PowerShell.

```sh
pwsh -NoProfile -Command 'irm https://raw.githubusercontent.com/SaihonFox/GliderUI/main/examples/Animations.ps1 | iex'
```

Replace `Animations.ps1` with [another example](examples/Examples.md). A desktop session is required. Linux builds target glibc on x64 and ARM64. On macOS use native ARM64 PowerShell. No SDK or local checkout is needed.

This command executes the current script and [initializer](bootstrap/Initialize.ps1) from `main`. Run it only if you trust this repository. The initializer reads the [package manifest](https://raw.githubusercontent.com/SaihonFox/GliderUI/packages/manifest.json), downloads the matching client and server once per SHA-256 digest and checks the ZIP before extracting it. The manifest and code share the same trust boundary. The cache is under `GliderUI/Packages` in Windows local app data, macOS `~/Library/Caches` or Linux `$XDG_CACHE_HOME` (default `~/.cache`).

Example edits only require pushing to `main`. GitHub Raw may briefly cache earlier files. The [package workflow](.github/workflows/packages.yml) updates the separate `packages` branch when runtime sources change. To generate the same ZIPs locally run `./Build.ps1 -Configuration Release -BuildAllRuntimes -ExportApi` followed by `./tools/Build-Packages.ps1`.


## Running the .NET 11 checkout

Use the .NET 11 SDK specified in [global.json](src/global.json). From the repository root in PowerShell 7.7 or later, run the following commands.

```powershell
./Build.ps1
./examples/QuickStart.ps1
```

The first build creates `Api.xml` automatically. Use `./Build.ps1 -ExportApi` to regenerate it after changing the exported API. Examples load the local module. Start a fresh session if another build is already loaded. For your own scripts, use `Import-Module ./module/GliderUI`.

## Optional standalone Windows and macOS release packages

Build with `./Build.ps1 -BuildAllRuntimes` in PowerShell 7.7 for both targets. Pick a **new public release tag** for each version, then export your script. Substitute your own repository URL.

```powershell
$base = 'https://github.com/OWNER/REPO/releases/download/animations-1'
./tools/Export-GLIApplication.ps1 ./examples/Animations.ps1 -BaseUrl $base -Runtime win-x64,osx-arm64 -Output ./dist/animations-1
```

Create the GitHub release `animations-1` and attach `Animations.ps1`, `Animations-osx-arm64.zip` and `Animations-win-x64.zip` from `dist/animations-1`. The exporter only writes local files. Any HTTPS host serving the files directly works. Use the generated launcher, not the original script in `examples`. In PowerShell, run the following command after publishing.

```powershell
irm https://github.com/OWNER/REPO/releases/download/animations-1/Animations.ps1 | iex
```

On an Apple Silicon Mac with native ARM64 PowerShell 7.7 or later, run this in Terminal. Intel Macs and PowerShell running under Rosetta are unsupported.

```sh
pwsh -NoProfile -Command 'irm https://github.com/OWNER/REPO/releases/download/animations-1/Animations.ps1 | iex'
```

Only run a launcher you trust. This command immediately executes the response. To inspect it first, download and review the launcher before running it. The launcher checks each ZIP against its embedded SHA-256 digest. The digest cannot protect against someone replacing the launcher itself.

- On Windows the recipient needs Windows PowerShell 5.1 or PowerShell 7 and permission to run scripts. The launcher uses a compatible PowerShell 7.7+ if present, or downloads the official portable PowerShell 7.7.1 ZIP from GitHub. No SDK, system installation or administrator access is required.
- The application ZIP includes the script, the matching GliderUI modules and the self-contained .NET 11 server. A same-name `.axaml` file is included automatically. Use `-Include ./icon.png,./data.json` for additional files placed next to the script. Review resources for secrets before publishing.
- The default target is Windows x64. After `./Build.ps1 -BuildAllRuntimes` use `-Runtime win-x64,win-arm64` and upload both ZIPs to support Windows ARM64 as well.
- Downloads are cached under `%LOCALAPPDATA%\GliderUI\Cache` on Windows and `~/Library/Caches/GliderUI` on macOS by SHA-256. A saved launcher can run offline after the first launch. The URL command still fetches the launcher. Close the application before clearing its cache. A new archive needs the matching new launcher.
- Run `./tests/Bootstrap.ps1` on Windows after building to check rejection of corrupt downloads, local HTTP installation and offline reuse.

## Installing a published release

Gallery releases can target an earlier runtime. Use the source build above to test this branch.

```powershell
Install-PSResource -Name GliderUI
```

### Server management

On the first foreground import, GliderUI looks for the exact server version for your platform. If the executable is missing, it installs or repairs the package from PSGallery for the current user. PowerShell may ask you to confirm the repository. Older versions stay installed. After updating the module, open a fresh PowerShell session.

Set `$env:GLIDERUI_AUTO_INSTALL = '0'` before importing to disable downloads. For offline use, install the matching server package ahead of time. To repair an installation manually, use `Install-GLIServer -Reinstall` in a working session.

The client looks for its sibling server under `module`. An explicit server root or a source checkout with a sibling server manifest requires a matching local build and never downloads a replacement.

### XAML hot reload

```powershell
Import-Module ./module/GliderUI
Show-GLIXaml ./examples/HotReload.axaml -HotReload
```

For the interactive example with bindings and a click handler, run `./examples/HotReload.ps1`. Change the heading or spacing in [HotReload.axaml](./examples/HotReload.axaml) and save. Close the window to stop watching.

Use a trusted XAML file with a `UserControl` or another child control as its root. The command creates the window. It checks the file about four times per second and replaces the view after successful parsing. Invalid edits keep the previous view visible and produce a warning. Without `-HotReload`, the file loads once.

Keep state in a `DataSource` passed to `-DataContext`. Use `-OnLoaded { param($view, $window) ... }` to wire handlers on each new view. Unbound control state resets. Changes to PowerShell code or other files require restarting the example.

## Quick Start

This code creates a Window that has a clickable button:

```powershell
using namespace GliderUI.Avalonia.Controls
Import-Module GliderUI -Force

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
```

![QuickStart](https://github.com/user-attachments/assets/82347fe3-c324-42ee-a8a0-e365e4783a36)

If you dot-source the script and comment out `$win.WaitForClosed()`, you can inspect UI objects or even modify them on the terminal:

```powershell
PS> $button

ClickMode                  : Release
HotKey                     :
CommandParameter           :
IsDefault                  : False
IsCancel                   : False
IsPressed                  : False
Flyout                     :
Content                    : Click Me
ContentTemplate            :
Presenter                  : GliderUI.Avalonia.Controls.Presenters.ContentPresenter
:
```

Since the API of GliderUI follows the Avalonia's API, you can read the Avalonia documentation to see what should be available. The documentation of the `Button` class is [here](https://docs.avaloniaui.net/docs/reference/controls/buttons/button) for example.

You can also refer to the [examples](./examples/Examples.md) folder for script samples.

## How It Works

*GliderUI* launches a server process `GliderUI.Server` that provides all the UI functionalities. The GliderUI module communicates with the server through IPC (Inter-Process Communication) to create UI elements and handle events. No Avalonia's dlls are loaded in PowerShell.

<img width="1269" height="779" alt="image" src="https://github.com/user-attachments/assets/2324899a-6331-4fb7-93e9-6716079b04a5" />

This model simplifies the script structure. You can write long-running code in event handlers without blocking GUI. It's also allowed to access properties of UI elements directly on any thread without using Dispatchers.

This works:

```powershell
$status = [TextBlock]::new()
$progressBar = [ProgressBar]::new()
$button.AddClick({
    $button.IsEnabled = $false
    $status.Text = 'Downloading...'
    1..50 | ForEach-Object {
        $progressBar.Value = $_
        Start-Sleep -Milliseconds 50
    }

    $status.Text = 'Installing...'
    51..100 | ForEach-Object {
        $progressBar.Value = $_
        Start-Sleep -Milliseconds 50
    }

    $status.Text = '🎉Done!'
    $button.IsEnabled = $true
})
```

![HowItWorks](https://github.com/user-attachments/assets/145a2518-151f-42b2-8b3b-7870dcd7041f)

## Supported APIs

All Avalonia controls and types become accessible by adding "GliderUI" as a prefix to their namespaces.

```powershell
$button = [GliderUI.Avalonia.Controls.Button]::new()
```

Most methods and properties are automatically generated by the source generator, but those that use the following types are not supported:

- Arrays
- Delegates
- Pointers
- Types with `ref` or `out` modifiers

### Supported versions

The current supported versions are:

- Avalonia 12.2.0
- LiveCharts2 2.2.0

## Event Callback

Event callbacks are script blocks that are invoked when UI events are fired. You can register them with `Add{EventName}` methods of UI elements. The typical example is the `Click` event of a button:

```powershell
$button = [Button]::new()
$argumentList = 1, 2
$button.AddClick({
    param ($argumentList, $s, $e)
    Write-Host "ArgumentList: $argumentList"
    Write-Host "Sender: $s"
    Write-Host "EventArgs: $e"
}, $argumentList)
```

The same code can also be written using the `EventCallback` class. It allows you to customize the callback behavior:

```powershell
$button = [Button]::new()
$clickCallback = [EventCallback]::new()
$clickCallback.RunspaceMode = 'RunspacePoolAsyncUI'
$clickCallback.DisabledControlsWhileProcessing = $button
$clickCallback.ArgumentList = 1, 2
$clickCallback.ScriptBlock = {
    param ($argumentList, $s, $e)
    Write-Host "ArgumentList: $argumentList"
    Write-Host "Sender: $s"
    Write-Host "EventArgs: $e"
}
$button.AddClick($clickCallback)
```

The `RunspaceMode` property controls where and how the script block runs.

```powershell
$clickCallback.RunspaceMode = 'RunspacePoolAsyncUI'
```

There are three runspace modes, `MainRunspaceAsyncUI`, `MainRunspaceSyncUI`, and `RunspacePoolAsyncUI`.

### MainRunspaceAsyncUI (Default)

The default value of `RunspaceMode` is `MainRunspaceAsyncUI` which means that the script block runs in the runspace where the script block is created (Main runspace). The script block can be a bound script block and sees the global or script scope variables in the runspace.

`AsyncUI` means that the callbacks do not block the UI thread on the server side. Even if a callback takes long time to finish, the UI stays responsive. If a button is pressed while the previous callback is running, the new callback is queued and processed after the previous one completes. If this behavior is not desirable, you can specify controls that are disabled on the server side while the event callback is running:


```powershell
$clickCallback.DisabledControlsWhileProcessing = $button
```

It is a good practice to set the `DisabledControlsWhileProcessing` for long-running callbacks to avoid unintuitive queuing.

There is one callback queue per runspace where GliderUI module is loaded, and callbacks in the queue are typically processed inside `Window.WaitForClosed` method or [`{AwaitableType}.WaitForCompleted`](#waitforcompleted-method-for-awaitable-types) method. Please see [MultipleRunspaces.ps1](./examples/MultipleRunspaces.ps1) for an example of multi-runspace scenario.

### MainRunspaceSyncUI

Callbacks in `MainRunspaceSyncUI` mode run in the main runspace just like those with `MainRunspaceAsyncUI`, but they block the UI thread on the server side until they complete. Because they block the UI thread, it is guaranteed that no other events are triggered while the callback is running (No need to set `DisabledControlsWhileProcessing`).

### RunspacePoolAsyncUI

Callbacks in `RunspacePoolAsyncUI` mode are handled in parallel by multiple runspaces in the runspace pool. This mode is ideal for long-running callbacks that must keep other callbacks responsive during execution. You can specify the number of runspaces in the pool and the script block that defines the global variables and functions in the runspaces:

```powershell
Set-GLIRunspacePoolOption -RunspaceCount 5 -InitializationScript {
    param ($ScriptRoot)
    $globalVar = 'Global variable in the runspace.'
    function GlobalFunction() {
        'Global function in the runspace.'
    }
} -InitializationScriptArgumentList $PSScriptRoot
```

Note that the GliderUI module is automatically loaded in each runspace.

Since the callbacks are executed in parallel, you should pass variables via `ArgumentList` and handle thread safety just as you would with `Start-ThreadJob`. See [CancelLongRunningEventCallback.ps1](./examples/CancelLongRunningEventCallback.ps1) as a basic example, and [MultipleProgressBars.ps1](./examples/MultipleProgressBars.ps1) as an example of multiple concurrent tasks.

## AvaloniaRuntimeXamlLoader

Instead of creating UI elements by code, you can also create them by loading XAML similar to WPF in PowerShell. You can search for an UI element by the `FindControl` method of `Control` and add event handlers from PowerShell. Note that you can't use `x:Class` attributes or code-behind binding in XAML.

```powershell
using namespace GliderUI.Avalonia.Markup.Xaml

$xamlString = @'
<Window
    xmlns="https://github.com/avaloniaui"
    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
    <Button x:Name="button" Content="Click Me" HorizontalAlignment="Center" />
</Window>
'@

$win = [AvaloniaRuntimeXamlLoader]::Parse($xamlString, $null)
$win.Width = 400
$win.Height = 200
$button = $win.FindControl('button')
$button.AddClick({
    $button.Content = 'Clicked!'
})

$win.Show()
$win.WaitForClosed()
```

## Contributing

### Code of Conduct

Please read our [Code of Conduct](./CODE_OF_CONDUCT.md) to foster a welcoming environment. By participating in this project, you are expected to uphold this code.

### Have a question or want to showcase something?

Please come to our [Discussions](https://github.com/mdgrs-mei/GliderUI/discussions) page and avoid filing an issue to ask a question.

### Want to file an issue or make a PR?

Please see our [Contribution Guidelines](./CONTRIBUTING.md).

## Credits

*GliderUI* uses:

- Avalonia<br>https://github.com/AvaloniaUI/Avalonia
- vs-StreamJsonRpc<br>https://github.com/microsoft/vs-streamjsonrpc
- LiveCharts2<br>https://github.com/Live-Charts/LiveCharts2
