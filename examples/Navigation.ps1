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

# The same destinations are presented using three different navigation patterns.
$places = @(
    @{ City = 'Lisbon'; Country = 'Portugal'; Walk = 'Follow the waterfront from Cais do Sodre to the main square.' }
    @{ City = 'Kyoto'; Country = 'Japan'; Walk = 'Take the canal path from Ginkaku-ji towards Nanzen-ji.' }
    @{ City = 'Vancouver'; Country = 'Canada'; Walk = 'Start at Coal Harbour and follow the seawall to Stanley Park.' }
)

$xamlString = @'
<Window
    xmlns="https://github.com/avaloniaui"
    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
    Title="Page Navigation"
    Width="760" Height="500" MinWidth="560" MinHeight="400">
    <Window.Styles>
        <Style Selector="ContentPage.notes">
            <Setter Property="Background" Value="{DynamicResource SolidBackgroundFillColorBaseBrush}" />
        </Style>
    </Window.Styles>
    <TabbedPage x:Name="tabs" TabPlacement="Top" SelectedIndex="0">
        <NavigationPage x:Name="stack" Header="Stack">
            <ContentPage Header="Destinations">
                <StackPanel Margin="24" Spacing="16">
                    <TextBlock Text="Choose a city" FontSize="20" FontWeight="SemiBold" />
                    <TextBlock Text="Open a page, then use Back to return here. Your note stays on this page."
                               TextWrapping="Wrap" />
                    <TextBox x:Name="note" PlaceholderText="Trip notes" />
                    <StackPanel x:Name="cities" Orientation="Horizontal" Spacing="8" />
                </StackPanel>
            </ContentPage>
        </NavigationPage>
        <ContentPage Header="Carousel">
            <Grid Margin="16" RowDefinitions="*,Auto" RowSpacing="16">
                <CarouselPage x:Name="carousel" SelectedIndex="0" IsGestureEnabled="True">
                    <ContentPage x:Name="first" />
                    <ContentPage x:Name="second" />
                    <ContentPage x:Name="third" />
                </CarouselPage>
                <Grid Grid.Row="1" ColumnDefinitions="Auto,*,Auto">
                    <Button x:Name="previous" Content="Previous" />
                    <TextBlock x:Name="position" Grid.Column="1" HorizontalAlignment="Center" VerticalAlignment="Center" />
                    <Button x:Name="next" Grid.Column="2" Content="Next" Classes="accent" />
                </Grid>
            </Grid>
        </ContentPage>
        <DrawerPage x:Name="drawer" Header="Drawer" DrawerBehavior="Flyout" DrawerLength="220">
            <DrawerPage.Drawer>
                <ContentPage>
                    <StackPanel x:Name="menu" Margin="16" Spacing="8">
                        <TextBlock Text="Destinations" FontWeight="SemiBold" Margin="0,0,0,8" />
                    </StackPanel>
                </ContentPage>
            </DrawerPage.Drawer>
            <NavigationPage x:Name="drawerHost">
                <ContentPage Header="Travel guide">
                    <StackPanel Margin="24" Spacing="16">
                        <TextBlock Text="Side menu" FontSize="20" FontWeight="SemiBold" />
                        <TextBlock Text="Select a city to replace this page without adding a back entry." TextWrapping="Wrap" />
                        <Button x:Name="openMenu" Content="Choose a city" Classes="accent" />
                    </StackPanel>
                </ContentPage>
            </NavigationPage>
        </DrawerPage>
    </TabbedPage>
</Window>
'@

$win = [AvaloniaRuntimeXamlLoader]::Parse($xamlString, $null)
$ui = @{}
foreach ($name in 'tabs','stack','cities','note','carousel','first','second','third',
                  'previous','position','next','drawer','menu','drawerHost','openMenu') {
    $ui[$name] = $win.FindControl($name)
}

function New-PlacePanel($place) {
    $panel = [StackPanel]@{ Margin = 24; Spacing = 16 }
    $panel.Children.Add([TextBlock]@{ Text = $place.City; FontSize = 24; FontWeight = 'SemiBold' })
    $panel.Children.Add([TextBlock]@{ Text = $place.Country })
    $panel.Children.Add([TextBlock]@{ Text = $place.Walk; TextWrapping = 'Wrap' })
    return $panel
}

# A modal page has a separate stack. Closing it leaves the detail page in place.
function Show-Notes {
    if ($ui.stack.IsNavigating) { return }
    $page = [ContentPage]@{ Header = 'Trip notes' }
    $page.Classes.Add('notes')
    $panel = [StackPanel]@{ Margin = 24; Spacing = 16 }
    $panel.Children.Add([TextBlock]@{ Text = 'Trip notes'; FontSize = 20; FontWeight = 'SemiBold' })
    $text = if ($ui.note.Text) { $ui.note.Text } else { 'No notes yet. Add one on the first page.' }
    $panel.Children.Add([TextBlock]@{ Text = $text; TextWrapping = 'Wrap' })
    $close = [Button]@{ Content = 'Close' }
    $close.AddClick({ $null = $ui.stack.PopModalAsync() })
    $panel.Children.Add($close)
    $page.Content = $panel
    $null = $ui.stack.PushModalAsync($page)
}

function Show-Destination($place) {
    if ($ui.stack.IsNavigating) { return }
    $page = [ContentPage]@{ Header = $place.City }
    $panel = New-PlacePanel $place
    $notes = [Button]@{ Content = 'View trip notes' }
    $notes.AddClick({ Show-Notes })
    $panel.Children.Add($notes)
    $back = [Button]@{ Content = 'Back to destinations' }
    $back.AddClick({ $null = $ui.stack.PopAsync() })
    $panel.Children.Add($back)
    $page.Content = $panel
    $null = $ui.stack.PushAsync($page)
}

function Show-DrawerDestination($place) {
    if ($ui.drawerHost.IsNavigating) { return }
    $page = [ContentPage]@{ Header = $place.City }
    $panel = New-PlacePanel $place
    $choose = [Button]@{ Content = 'Choose another city' }
    $choose.AddClick({ $ui.drawer.IsOpen = $true })
    $panel.Children.Add($choose)
    $page.Content = $panel
    $ui.drawer.IsOpen = $false
    $null = $ui.drawerHost.ReplaceAsync($page)
}

# Each container owns separate controls, while the data is shared.
$slides = $ui.first, $ui.second, $ui.third
for ($i = 0; $i -lt $places.Count; $i++) {
    $place = $places[$i]
    $link = [Button]@{ Content = $place.City }
    $link.AddClick({ param($destination) Show-Destination $destination }, $place)
    $ui.cities.Children.Add($link)

    $slides[$i].Content = New-PlacePanel $place
    $entry = [Button]@{ Content = $place.City; HorizontalAlignment = 'Stretch' }
    $entry.AddClick({ param($destination) Show-DrawerDestination $destination }, $place)
    $ui.menu.Children.Add($entry)
}

function Update-Carousel {
    $index = $ui.carousel.SelectedIndex
    $ui.previous.IsEnabled = $index -gt 0
    $ui.next.IsEnabled = $index -lt ($places.Count - 1)
    $ui.position.Text = "$($index + 1) of $($places.Count)"
}

$ui.openMenu.AddClick({ $ui.drawer.IsOpen = $true })
$ui.previous.AddClick({ $ui.carousel.SelectedIndex = [Math]::Max(0, $ui.carousel.SelectedIndex - 1) })
$ui.next.AddClick({ $ui.carousel.SelectedIndex = [Math]::Min($places.Count - 1, $ui.carousel.SelectedIndex + 1) })
$ui.carousel.AddSelectionChanged({ Update-Carousel })
Update-Carousel

$win.Show()
$win.WaitForClosed()
