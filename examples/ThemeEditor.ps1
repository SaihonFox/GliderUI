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
    Title="Theme Editor"
    Width="840" Height="560" MinWidth="770" MinHeight="530">
    <Grid Margin="16" ColumnDefinitions="264,*" ColumnSpacing="16">
        <GroupBox Header="Appearance" Padding="16">
            <StackPanel Spacing="16">
                <TextBlock Text="Theme" />
                <ComboBox x:Name="theme" SelectedIndex="0" HorizontalAlignment="Stretch">
                    <ComboBoxItem>System</ComboBoxItem>
                    <ComboBoxItem>Light</ComboBoxItem>
                    <ComboBoxItem>Dark</ComboBoxItem>
                </ComboBox>
                <TextBlock Text="Accent color" />
                <StackPanel x:Name="palette" Orientation="Horizontal" Spacing="8">
                    <Button Tag="#5454C9" Background="#5454C9" Width="36" Height="36" CornerRadius="18" ToolTip.Tip="#5454C9" />
                    <Button Tag="#087F76" Background="#087F76" Width="36" Height="36" CornerRadius="18" ToolTip.Tip="#087F76" />
                    <Button Tag="#BE3455" Background="#BE3455" Width="36" Height="36" CornerRadius="18" ToolTip.Tip="#BE3455" />
                    <Button Tag="#9B4D14" Background="#9B4D14" Width="36" Height="36" CornerRadius="18" ToolTip.Tip="#9B4D14" />
                    <Button Tag="#3163A7" Background="#3163A7" Width="36" Height="36" CornerRadius="18" ToolTip.Tip="#3163A7" />
                </StackPanel>
                <TextBox x:Name="hex" Text="#5454C9" MaxLength="7" />
                <TextBlock x:Name="hint" Text="Use a six-digit hex color" />
                <TextBlock x:Name="radiusLabel" Text="Corner radius" />
                <Slider x:Name="radius" Minimum="0" Maximum="24" Value="14" TickFrequency="1" IsSnapToTickEnabled="True" />
                <Button x:Name="reset" Content="Reset defaults" HorizontalAlignment="Stretch" HorizontalContentAlignment="Center" />
            </StackPanel>
        </GroupBox>
        <Grid Grid.Column="1" RowDefinitions="Auto,*,Auto,Auto" RowSpacing="16">
            <TextBlock Text="Live preview" FontSize="20" FontWeight="SemiBold" />
            <Border x:Name="card" Grid.Row="1" BorderThickness="1" Padding="16" VerticalAlignment="Center">
                <StackPanel Spacing="16">
                    <TextBlock Text="Project settings" FontSize="16" FontWeight="SemiBold" />
                    <TextBox x:Name="project" Text="Summer collection" />
                    <CheckBox Content="Enable notifications" IsChecked="True" />
                    <StackPanel Orientation="Horizontal" Spacing="12">
                        <Button x:Name="save" Content="Save changes" Padding="16,8" />
                        <TextBlock x:Name="saved" VerticalAlignment="Center" />
                    </StackPanel>
                </StackPanel>
            </Border>
            <TextBlock Grid.Row="2" Text="Button XAML" FontWeight="SemiBold" />
            <TextBox x:Name="code" Grid.Row="3" IsReadOnly="True" AcceptsReturn="True" TextWrapping="Wrap" Height="104" FontFamily="Consolas" />
        </Grid>
    </Grid>
</Window>
'@

$win = [AvaloniaRuntimeXamlLoader]::Parse($xamlString, $null)
$ui = @{}
foreach ($name in 'palette', 'theme', 'hex', 'hint', 'radiusLabel', 'radius', 'reset', 'card', 'project', 'save', 'saved', 'code') {
    $ui[$name] = $win.FindControl($name)
}

function Update-Preview {
    $hex = $ui.hex.Text
    if ($hex -notmatch '^#[a-fA-F0-9]{6}$') {
        $ui.hint.Text = 'Expected #RRGGBB'
        return
    }
    $ui.hint.Text = 'Use a six-digit hex color'
    $radius = [int]$ui.radius.Value
    $ui.radiusLabel.Text = "Corner radius   $radius px"
    $accent = [SolidColorBrush]::new([Color]::Parse($hex), 1)
    $ui.card.BorderBrush = $accent
    $ui.save.Background = $accent
    $ui.card.CornerRadius = [CornerRadius]::new($radius)
    $ui.save.CornerRadius = [CornerRadius]::new($radius)
    $ui.project.CornerRadius = [CornerRadius]::new($radius)

    # Choose the higher contrast text color using relative luminance.
    $rgb = foreach ($offset in 1, 3, 5) {
        $v = [Convert]::ToInt32($hex.Substring($offset, 2), 16) / 255
        if ($v -le 0.04045) { $v / 12.92 } else { [Math]::Pow(($v + 0.055) / 1.055, 2.4) }
    }
    $ink = if (0.2126*$rgb[0] + 0.7152*$rgb[1] + 0.0722*$rgb[2] -gt 0.179) { 'Black' } else { 'White' }
    $ui.save.Foreground = [SolidColorBrush]::new([Color]::Parse($ink), 1)
    $ui.code.Text = @"
<Button Content="Save changes"
        Background="$hex" Foreground="$ink"
        CornerRadius="$radius" Padding="16,8" />
"@
}

foreach ($swatch in $ui.palette.Children) {
    $swatch.AddClick({ param($arg, $sender) $ui.hex.Text = $sender.Tag })
}
$ui.hex.AddTextChanged({ Update-Preview })
$ui.radius.AddValueChanged({ Update-Preview })
$ui.theme.AddSelectionChanged({
    $win.RequestedThemeVariant = switch ($ui.theme.SelectedIndex) {
        1 { [ThemeVariant]::Light }
        2 { [ThemeVariant]::Dark }
        default { [ThemeVariant]::Default }
    }
})
$ui.save.AddClick({ $ui.saved.Text = 'Preview only' })
$ui.reset.AddClick({
    $ui.hex.Text = '#5454C9'
    $ui.radius.Value = 14
    $ui.theme.SelectedIndex = 0
    $ui.saved.Text = ''
    $ui.project.Text = 'Summer collection'
})
Update-Preview
$win.Show()
$win.WaitForClosed()
