using namespace GliderUI
using namespace GliderUI.Avalonia.Controls
using namespace GliderUI.Avalonia.Markup.Xaml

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

# Model. The task list has no dependency on Avalonia.
class TodoItem {
    [string] $Title
    [bool] $Completed

    TodoItem([string] $title) {
        $this.Title = $title
    }
}

# ViewModel. DataSource forwards changes to bindings in the UI process.
function New-TaskViewModel {
    $items = [System.Collections.Generic.List[TodoItem]]::new()
    $rows = [GliderUI.System.Collections.ObjectModel.ObservableCollection[DataSource]]::new()
    $data = [DataSource]@{
        Draft = ''
        Rows = $rows
        Index = -1
        Summary = 'No tasks'
        Feedback = ''
        CanEdit = $false
        ToggleLabel = 'Complete'
    }
    return @{ Items = $items; Rows = $rows; Data = $data }
}

function Update-TaskState($vm) {
    $index = $vm.Data.Index
    $valid = $index -ge 0 -and $index -lt $vm.Items.Count
    $vm.Data.CanEdit = $valid
    $vm.Data.ToggleLabel = $valid -and $vm.Items[$index].Completed ? 'Reopen' : 'Complete'
    $done = @($vm.Items | Where-Object Completed).Count
    $vm.Data.Summary = "$done of $($vm.Items.Count) completed"
}

function Add-Task($vm) {
    $title = ([string]$vm.Data.Draft).Trim()
    if (!$title) {
        $vm.Data.Feedback = 'Enter a task name.'
        return
    }

    $item = [TodoItem]::new($title)
    $vm.Items.Add($item)
    $vm.Rows.Add([DataSource]@{ Title = $item.Title; Status = 'Open' })
    $vm.Data.Draft = ''
    $vm.Data.Feedback = ''
    $vm.Data.Index = $vm.Items.Count - 1
    Update-TaskState $vm
}

function Switch-TaskState($vm) {
    $index = $vm.Data.Index
    if ($index -lt 0 -or $index -ge $vm.Items.Count) { return }
    $item = $vm.Items[$index]
    $item.Completed = !$item.Completed
    $vm.Rows[$index].Status = $item.Completed ? 'Done' : 'Open'
    Update-TaskState $vm
}

function Remove-Task($vm) {
    $index = $vm.Data.Index
    if ($index -lt 0 -or $index -ge $vm.Items.Count) { return }
    $vm.Items.RemoveAt($index)
    $vm.Rows.RemoveAt($index)
    $vm.Data.Index = [Math]::Min($index, $vm.Items.Count - 1)
    Update-TaskState $vm
}

# View. Input, selection, labels and button availability are bound to the ViewModel.
$xamlString = @'
<Window
    xmlns="https://github.com/avaloniaui"
    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
    Title="MVVM Task List"
    Width="600" Height="460"
	WindowStartupLocation="CenterScreen">
    <Grid Margin="16" RowDefinitions="Auto,Auto,*,Auto" RowSpacing="12">
        <Grid ColumnDefinitions="*,Auto" ColumnSpacing="8">
            <TextBox x:Name="draft" Text="{Binding Draft, Mode=TwoWay, UpdateSourceTrigger=PropertyChanged}"
                     PlaceholderText="New task" MaxLength="120" />
            <Button x:Name="add" Grid.Column="1" Content="Add task" Classes="accent" IsDefault="True" />
        </Grid>
        <TextBlock Grid.Row="1" Text="{Binding Feedback}" />
        <ListBox x:Name="tasks" Grid.Row="2" ItemsSource="{Binding Rows}"
                 SelectedIndex="{Binding Index, Mode=TwoWay}">
            <ListBox.ItemTemplate>
                <DataTemplate>
                    <Grid ColumnDefinitions="64,*" Margin="4">
                        <TextBlock Text="{Binding Status}" FontWeight="SemiBold" />
                        <TextBlock Grid.Column="1" Text="{Binding Title}" TextWrapping="Wrap" />
                    </Grid>
                </DataTemplate>
            </ListBox.ItemTemplate>
        </ListBox>
        <Grid Grid.Row="3" ColumnDefinitions="*,Auto,Auto" ColumnSpacing="8">
            <TextBlock x:Name="summary" VerticalAlignment="Center" Text="{Binding Summary}" />
            <Button x:Name="toggle" Grid.Column="1" Content="{Binding ToggleLabel}" IsEnabled="{Binding CanEdit}" />
            <Button x:Name="remove" Grid.Column="2" Content="Remove" IsEnabled="{Binding CanEdit}" />
        </Grid>
    </Grid>
</Window>
'@

$vm = New-TaskViewModel
foreach ($title in 'Create a view model', 'Bind the task list', 'Try adding a task') {
    $vm.Data.Draft = $title
    Add-Task $vm
}
$vm.Data.Index = 0
Switch-TaskState $vm
$vm.Data.Index = 1
Update-TaskState $vm

$win = [AvaloniaRuntimeXamlLoader]::Parse($xamlString, $null)
$win.DataContext = $vm.Data
# Event adapters only dispatch actions. No controls are passed to the ViewModel.
$win.FindControl('add').AddClick({ Add-Task $vm })
$win.FindControl('toggle').AddClick({ Switch-TaskState $vm })
$win.FindControl('remove').AddClick({ Remove-Task $vm })
$win.FindControl('tasks').AddSelectionChanged({ Update-TaskState $vm })

$win.Show()
$win.WaitForClosed()