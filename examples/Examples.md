# Examples

[Run any script directly from GitHub](../README.md#run-an-example-directly-from-github) with PowerShell 7.7+. The same URL works on Windows, Linux x64 and ARM64, and Apple Silicon Macs.

In PowerShell 7.7 or later, run `./Build.ps1` once from the repository root with the .NET 11 SDK installed. Then run `./examples/Animations.ps1` or another example directly. Scripts outside the checkout fall back to the installed GliderUI module.

## [Animations.ps1](./Animations.ps1)

Compare translation, opacity and rotation using native Avalonia keyframes. Stop, play or restart the three animations together.

## [ThemeEditor.ps1](./ThemeEditor.ps1)

Switch between light and dark mode, choose a swatch or enter a hex color, and adjust corner radii. Copy the generated button XAML to reuse the style. Changes apply only to the preview.

## [ControlGallery.ps1](./ControlGallery.ps1)

Search 21 interactive controls by name or category. Select a control to try it, inspect its tab-indented XAML or reset its state.

## [HotReload.ps1](./HotReload.ps1)

Run `./examples/HotReload.ps1`. Enter text, click Increment, then change the heading or spacing in [HotReload.axaml](./HotReload.axaml) and save. The window and bound values survive the reload. Correct invalid edits and save again to resume.

## [MVVM.ps1](./MVVM.ps1)

Add a task, mark it complete, reopen it or remove it. The model stores tasks in memory. The view model exposes a GliderUI `DataSource` and an observable collection. Two-way bindings track the draft and selection. Button handlers forward actions to the view model.

## [Navigation.ps1](./Navigation.ps1)

Use the tabs to explore the same three destinations in different ways.

- **Stack** uses `NavigationPage`. Enter a note, open a city, view the note on a modal page and go back.
- **Carousel** uses `CarouselPage`. Move between destinations with Previous and Next or swipe.
- **Drawer** uses `DrawerPage`. Select a city in the side menu to replace the current page without adding a back entry.

The outer `TabbedPage` keeps each tab's navigation state separate.

## [RestClient.ps1](./RestClient.ps1)

Choose an HTTP method, enter a URL, add one header per line and optionally supply a request body. Send runs in a background runspace. Inspect the response status, duration, size, headers and formatted JSON. Cancel stops an active request. The client displays redirects, limits responses to 1 MiB and times out after 30 seconds.

## [BasicInput.ps1](./BasicInput.ps1)

<img width="437" height="445" alt="image" src="https://github.com/user-attachments/assets/48c17349-cbad-43c4-ab74-16e895277152" />

## [CancelLongRunningEventCallback.ps1](./CancelLongRunningEventCallback.ps1)

Basic example that shows how to use `RunspacePoolAsyncUI` for a long running task.

![CancelLongRunningCallback](https://github.com/user-attachments/assets/73ca8a1d-84cb-41bd-ad1a-0b5bc2370f71)

## [DataGrid.ps1](./DataGrid.ps1)

Example of data binding and `DataGrid`.

<img width="916" height="579" alt="DataGrid" src="https://github.com/user-attachments/assets/98aae49b-7bb1-4fbc-a5bd-18f6a6be7d3b" />

## [DrawerPage.ps1](./DrawerPage.ps1)

<img width="981" height="590" alt="DrawerPage" src="https://github.com/user-attachments/assets/e0af2191-10a3-400d-85e0-24fcd1200009" />

## [InstallDialog.ps1](./InstallDialog.ps1)

Sample dialog that is shown at the top of the screen for a single long-running task.

![InstallDialog](https://github.com/user-attachments/assets/2e610c72-17bf-4b64-9fa5-eb9f668a71e0)

## [LiveCharts2.ps1](./LiveCharts2.ps1)

Example that shows how to use [LiveCharts2](https://github.com/Live-Charts/LiveCharts2) APIs.

<img width="1411" height="1076" alt="LiveCharts2" src="https://github.com/user-attachments/assets/3eceb14a-c294-4be7-b6af-c638c2e5ccfa" />

## [MultipleProgressBars.ps1](./MultipleProgressBars.ps1)

Advanced example that uses `RunspacePoolAsyncUI` for multiple long running tasks.

![MultipleProgressBars](https://github.com/user-attachments/assets/2ef55032-76f0-4abe-89be-7e5bf6f4681d)

## [MultipleRunspaces.ps1](./MultipleRunspaces.ps1)

Example to show that event callbacks can be handled independently in multiple user-defined runspaces.

![MultipleRunspaces](https://github.com/user-attachments/assets/7fd403a9-3be1-48bc-a5d1-17cb031dda88)

## [QuickStart.ps1](./QuickStart.ps1)

Minimum example that has a window and a button.

<img width="407" height="231" alt="QuickStart" src="https://github.com/user-attachments/assets/ecac87da-d63f-4f66-bbca-113daf6f1e30" />

## [SignInForm.ps1](./SignInForm.ps1)

Example sign-in form that takes account name and password.

<img width="423" height="452" alt="SignInForm" src="https://github.com/user-attachments/assets/f4cd7f39-64ca-4be0-bbad-902272a90f80" />

## [StorageProvider.ps1](./StorageProvider.ps1)

Examples of OpenFilePicker, SaveFilePicker and OpenFolderPicker.

<img width="952" height="533" alt="StorageProvider" src="https://github.com/user-attachments/assets/8cf5175e-7068-4691-9701-4d5f15cff64b" />

## [WebView.ps1](./WebView.ps1)

<img width="943" height="780" alt="image" src="https://github.com/user-attachments/assets/aad73457-7da9-49bc-9f58-929c5ddaa4f3" />

## [XamlLoader.ps1](./XamlLoader.ps1)

Demonstrates how to construct UI elements from a Xaml string.

![XamlLoader](https://github.com/user-attachments/assets/d127e496-78c8-4fe6-a291-ebede4b1a02f)
