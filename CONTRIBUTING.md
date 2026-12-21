<div align="center">

# Contribution Guidelines

Thank you for taking the time to contribute to this project👏

</div>

The followings are the types of contributions we expect and the guidelines to follow.

## Reporting Bugs

- Make sure that you are using the latest version
- Go to [issues](https://github.com/mdgrs-mei/GliderUI/issues) page and confirm that there is not already an existing bug report.
- File an issue and follow the `Bug Report` issue form.

## Suggesting Enhancements

If you are thinking about requesting new features or minor improvements to existing functionality, please follow the steps below:

- Read the [documentation](https://github.com/mdgrs-mei/GliderUI/blob/main/README.md) carefully and confirm that the functionality is not covered already.
- Go to [issues](https://github.com/mdgrs-mei/GliderUI/issues) page and confirm that there is not already an existing enhancement request.
- File an issue and follow the `Feature Request` issue form.

## Making Pull Requests

When you make a code contribution, you must agree that the content you submit is provided under the project [license](https://github.com/mdgrs-mei/GliderUI/blob/main/LICENSE). To make a PR, please follow the steps below:

- File an issue by following the above guidelines before making a PR
- In the issue, suggest that you are willing to make a PR
- Fork this repository
- Create a branch in your forked repository with a meaningful name (e.g. add-file-manager-entry)
- Make the changes in the branch and push the commits
- Create a PR in the original repository

### Build and Test

Use PowerShell 7.7 or later and the [.NET 11 SDK](https://learn.microsoft.com/en-us/dotnet/core/install/) specified in [global.json](src/global.json). All projects target `net11.0`, including the internal Roslyn generator. Build with the .NET 11 SDK compiler. The first build exports the API automatically. Run `./Build.ps1 -ExportApi` to refresh it.

```powershell
& .\Build.ps1
```

Check server selection and XAML hot reload after building. The second test opens and closes a window.

```powershell
.\tests\ServerManagement.ps1
.\tests\HotReload.ps1
```

For interactive testing on the console, we recommend that you install [RestartableSession](https://github.com/mdgrs-mei/RestartableSession) module. Once installed, you can set up a testing console by running this script:

```powershell
& .\tests\RestartableSession.ps1
```

This script builds the project and imports the built module. When you make a code modification, you can just call `restart` command to do the same process (build and import). The Pester test can be run by `pester` command.

### Coding

When you make a code modification, please follow the style of the existing code.
