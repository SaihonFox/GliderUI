using namespace GliderUI
using namespace GliderUI.Avalonia
using namespace GliderUI.Avalonia.Controls
using namespace GliderUI.Avalonia.Markup.Xaml
using namespace GliderUI.Avalonia.Media
using namespace GliderUI.Avalonia.Styling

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

$xamlString = @'
<Window
    xmlns="https://github.com/avaloniaui"
    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
    Title="Control Gallery"
    Width="880" Height="600" MinWidth="760" MinHeight="520">
    <Grid Margin="16" ColumnDefinitions="224,*" ColumnSpacing="16">
        <Grid RowDefinitions="Auto,*,Auto" RowSpacing="8">
            <TextBox x:Name="search" PlaceholderText="Search name or category" />
            <ListBox x:Name="catalog" Grid.Row="1" />
            <TextBlock x:Name="count" Grid.Row="2" />
        </Grid>
        <Grid Grid.Column="1" RowDefinitions="Auto,*,Auto,160" RowSpacing="8">
            <Grid ColumnDefinitions="*,Auto">
                <StackPanel Orientation="Horizontal" Spacing="12" VerticalAlignment="Center">
                    <TextBlock x:Name="title" FontSize="20" FontWeight="SemiBold" />
                    <TextBlock x:Name="category" VerticalAlignment="Center" Opacity="0.75" />
                </StackPanel>
                <Button x:Name="reset" Grid.Column="1" Content="Reset preview" />
            </Grid>
            <GroupBox Grid.Row="1" Header="Preview" Padding="12">
                <ContentControl x:Name="sample" HorizontalAlignment="Center" VerticalAlignment="Center" />
            </GroupBox>
            <Grid Grid.Row="2" ColumnDefinitions="*,Auto">
                <TextBlock Text="XAML" FontWeight="SemiBold" />
                <TextBlock x:Name="activity" Grid.Column="1" />
            </Grid>
            <TextBox x:Name="snippet" Grid.Row="3" IsReadOnly="True" TextWrapping="Wrap"
                     AcceptsReturn="True" FontFamily="Consolas" />
        </Grid>
    </Grid>
</Window>
'@

$win = [AvaloniaRuntimeXamlLoader]::Parse($xamlString, $null)
$ui = @{}
foreach ($name in 'search', 'catalog', 'count', 'category', 'title', 'reset', 'sample', 'activity', 'snippet') {
    $ui[$name] = $win.FindControl($name)
}

# The preview parses only the built-in snippets. Search input is plain text.
$controls = [ordered]@{
    'Button' = @('Actions', '<Button Content="Create project" Classes="accent" />')
    'ToggleButton' = @('Actions', '<ToggleButton Content="Pin this item" IsChecked="True" />')
    'RepeatButton' = @('Actions', '<RepeatButton Content="Press and hold" Interval="160" />')
    'SplitButton' = @('Actions', '<SplitButton Content="Publish"><SplitButton.Flyout><MenuFlyout><MenuItem Header="Publish draft" /><MenuItem Header="Schedule" /></MenuFlyout></SplitButton.Flyout></SplitButton>')
    'TextBox' = @('Input', '<TextBox PlaceholderText="Type a message" Width="260" />')
    'NumericUpDown' = @('Input', '<NumericUpDown Minimum="0" Maximum="100" Value="12" Width="180" />')
    'Slider' = @('Input', '<Slider Minimum="0" Maximum="10" Value="6" Width="270" TickFrequency="1" IsSnapToTickEnabled="True" TickPlacement="BottomRight" />')
    'CheckBox' = @('Selection', '<CheckBox Content="Include attachments" IsThreeState="True" />')
    'RadioButton' = @('Selection', '<RadioButton Content="Monthly plan" />')
    'ToggleSwitch' = @('Selection', '<ToggleSwitch OnContent="Online" OffContent="Offline" IsChecked="True" />')
    'ComboBox' = @('Selection', '<ComboBox SelectedIndex="0" Width="220"><ComboBoxItem>Oslo</ComboBoxItem><ComboBoxItem>Kyoto</ComboBoxItem><ComboBoxItem>Lima</ComboBoxItem></ComboBox>')
    'ListBox' = @('Selection', '<ListBox Width="230" SelectedIndex="1"><ListBoxItem>Morning</ListBoxItem><ListBoxItem>Afternoon</ListBoxItem><ListBoxItem>Evening</ListBoxItem></ListBox>')
    'CalendarDatePicker' = @('Date and time', '<CalendarDatePicker Width="240" />')
    'TimePicker' = @('Date and time', '<TimePicker ClockIdentifier="24HourClock" />')
    'DatePicker' = @('Date and time', '<DatePicker />')
    'ProgressBar' = @('Feedback', '<ProgressBar Value="68" Width="260" Height="18" ShowProgressText="True" />')
    'Expander' = @('Layout', '<Expander Header="Details" Width="240"><TextBlock Margin="12" Text="Expandable content" /></Expander>')
    'TabControl' = @('Layout', '<TabControl Width="280" Height="130"><TabItem Header="Design"><TextBlock Text="Layout tools" /></TabItem><TabItem Header="Code"><TextBlock Text="Editor tools" /></TabItem></TabControl>')
    'Border' = @('Layout', '<Border Background="#C7D9FF" CornerRadius="16" Padding="26"><TextBlock Text="Rounded surface" Foreground="#162C60" /></Border>')
    'TextBlock' = @('Display', '<TextBlock Text="Typography" FontSize="32" FontWeight="SemiBold" />')
    'PathIcon' = @('Display', '<PathIcon Width="44" Height="44" Foreground="#356BD4" Data="M12,0 L24,12 L12,24 L0,12 Z" />')
}

function Format-Snippet([string]$Markup) {
    $settings = [System.Xml.XmlWriterSettings]::new()
    $settings.OmitXmlDeclaration = $true
    $settings.Indent = $true
    $settings.IndentChars = "`t"
    $buffer = [System.Text.StringBuilder]::new()
    $writer = [System.Xml.XmlWriter]::Create($buffer, $settings)
    try {
        ([xml]$Markup).WriteTo($writer)
    } finally {
        $writer.Dispose()
    }
    return $buffer.ToString()
}

function Show-Sample {
    $key = $ui.catalog.SelectedItem
    if (-not $key) { return }
    $category, $markup = $controls[$key]
    $ui.title.Text = $key
    $ui.category.Text = $category
    $ui.snippet.Text = Format-Snippet $markup
    $ui.activity.Text = ''
    $xml = '<UserControl xmlns="https://github.com/avaloniaui">' + $markup + '</UserControl>'
    $preview = [AvaloniaRuntimeXamlLoader]::Parse($xml, $null)
    $ui.sample.Content = $preview
    if ($key -in 'Button','RepeatButton','SplitButton','ToggleButton') {
        $ui.clicks = 0
        $preview.Content.AddClick({
            $ui.clicks++
            $ui.activity.Text = "Clicks: $($ui.clicks)"
        })
    }
}

function Update-Catalog {
    $query = $ui.search.Text
    $ui.catalog.Items.Clear()
    foreach ($key in $controls.Keys) {
        if ("$key $($controls[$key][0])".Contains([string]$query, [StringComparison]::OrdinalIgnoreCase)) {
            $null = $ui.catalog.Items.Add($key)
        }
    }
    $total = $ui.catalog.Items.Count
    $ui.count.Text = "$total of $($controls.Count) controls"
    $ui.reset.IsEnabled = $total -gt 0
    if ($total) {
        $ui.catalog.SelectedIndex = 0
        Show-Sample
    } else {
        $ui.title.Text = 'No matching controls'
        $ui.category.Text = ''
        $ui.sample.Content = $null
        $ui.snippet.Text = ''
        $ui.activity.Text = ''
    }
}

Update-Catalog
$ui.search.AddTextChanged({ Update-Catalog })
$ui.catalog.AddSelectionChanged({ Show-Sample })
$ui.reset.AddClick({ Show-Sample })
$win.Show()
$win.WaitForClosed()
