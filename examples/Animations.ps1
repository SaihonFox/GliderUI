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
    Title="Animations"
    Width="820" Height="360" MinWidth="760" MinHeight="320">
    <Window.Styles>
        <Style Selector="Border.travel.running">
            <Style.Animations>
                <Animation Duration="0:0:1.6" IterationCount="Infinite" PlaybackDirection="Alternate" Easing="SineEaseInOut">
                    <KeyFrame Cue="0%">
                        <Setter Property="TranslateTransform.X" Value="-85" />
                    </KeyFrame>
                    <KeyFrame Cue="100%">
                        <Setter Property="TranslateTransform.X" Value="85" />
                    </KeyFrame>
                </Animation>
            </Style.Animations>
        </Style>
        <Style Selector="Border.pulse.running">
            <Style.Animations>
                <Animation Duration="0:0:1.6" IterationCount="Infinite" PlaybackDirection="Alternate" Easing="SineEaseInOut">
                    <KeyFrame Cue="0%">
                        <Setter Property="Opacity" Value="0.18" />
                    </KeyFrame>
                    <KeyFrame Cue="100%">
                        <Setter Property="Opacity" Value="1" />
                    </KeyFrame>
                </Animation>
            </Style.Animations>
        </Style>
        <Style Selector="Border.spin.running">
            <Style.Animations>
                <Animation Duration="0:0:1.6" IterationCount="Infinite">
                    <KeyFrame Cue="0%">
                        <Setter Property="RotateTransform.Angle" Value="0" />
                    </KeyFrame>
                    <KeyFrame Cue="100%">
                        <Setter Property="RotateTransform.Angle" Value="360" />
                    </KeyFrame>
                </Animation>
            </Style.Animations>
        </Style>
    </Window.Styles>
    <Grid Margin="16" RowDefinitions="*,Auto" RowSpacing="16">
        <Grid ColumnDefinitions="*,*,*" ColumnSpacing="16">
            <GroupBox Header="Translation" Padding="12">
                <Panel>
                    <Border Height="2" Background="Gray" Opacity="0.5" />
                    <Border x:Name="travel" Classes="travel running" Width="32" Height="32"
                            Background="DarkCyan" CornerRadius="8" />
                </Panel>
            </GroupBox>
            <GroupBox Grid.Column="1" Header="Opacity" Padding="12">
                <Border x:Name="pulse" Classes="pulse running" Width="80" Height="80"
                        Background="MediumPurple" CornerRadius="40" />
            </GroupBox>
            <GroupBox Grid.Column="2" Header="Rotation" Padding="12">
                <Border x:Name="spin" Classes="spin running" Width="80" Height="80"
                        CornerRadius="16" BorderThickness="4" BorderBrush="DarkOrange">
                    <Border Width="12" Height="12" CornerRadius="6" HorizontalAlignment="Left"
                            VerticalAlignment="Top" Margin="8" Background="DarkOrange" />
                </Border>
            </GroupBox>
        </Grid>
        <Grid Grid.Row="1" ColumnDefinitions="*,Auto,Auto" ColumnSpacing="8">
            <TextBlock x:Name="state" Text="Playing (1.6 s per iteration)" VerticalAlignment="Center" />
            <Button x:Name="toggle" Grid.Column="1" Content="Stop" MinWidth="88" HorizontalContentAlignment="Center" />
            <Button x:Name="restart" Grid.Column="2" Content="Restart" Classes="accent" MinWidth="88" HorizontalContentAlignment="Center" />
        </Grid>
    </Grid>
</Window>
'@

$win = [AvaloniaRuntimeXamlLoader]::Parse($xamlString, $null)
$ui = @{}
foreach ($name in 'travel', 'pulse', 'spin', 'state', 'toggle', 'restart') {
    $ui[$name] = $win.FindControl($name)
}

function Set-Motion([bool]$Playing) {
    foreach ($shape in $ui.travel, $ui.pulse, $ui.spin) {
        if ($Playing) { $shape.Classes.Add('running') }
        else { $null = $shape.Classes.Remove('running') }
    }
    $ui.toggle.Content = if ($Playing) { 'Stop' } else { 'Play' }
    $ui.state.Text = if ($Playing) { 'Playing (1.6 s per iteration)' } else { 'Stopped' }
}

$ui.toggle.AddClick({ Set-Motion ($ui.toggle.Content -eq 'Play') })
$ui.restart.AddClick({
    Set-Motion $false
    Set-Motion $true
})
$win.Show()
$win.WaitForClosed()
