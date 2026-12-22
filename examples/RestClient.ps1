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
    Title="REST Client"
    Width="1000" Height="660" MinWidth="850" MinHeight="580">
    <Window.Styles>
        <Style Selector="TextBox.editor">
            <Setter Property="AcceptsReturn" Value="True" />
            <Setter Property="TextWrapping" Value="Wrap" />
            <Setter Property="FontFamily" Value="Consolas" />
            <Setter Property="Padding" Value="12" />
            <Setter Property="ScrollViewer.VerticalScrollBarVisibility" Value="Auto" />
        </Style>
    </Window.Styles>
    <Grid RowDefinitions="Auto,*,Auto" Margin="16" RowSpacing="16">
        <Grid ColumnDefinitions="115,*,94,86" ColumnSpacing="8">
            <ComboBox x:Name="method" SelectedIndex="0" HorizontalAlignment="Stretch">
                <ComboBoxItem>GET</ComboBoxItem>
                <ComboBoxItem>POST</ComboBoxItem>
                <ComboBoxItem>PUT</ComboBoxItem>
                <ComboBoxItem>PATCH</ComboBoxItem>
                <ComboBoxItem>DELETE</ComboBoxItem>
                <ComboBoxItem>HEAD</ComboBoxItem>
                <ComboBoxItem>OPTIONS</ComboBoxItem>
            </ComboBox>
            <TextBox x:Name="url" Grid.Column="1" Text="https://example.com/" PlaceholderText="https://host/path?key=value" />
            <Button x:Name="send" Grid.Column="2" Classes="accent" Content="Send" HorizontalAlignment="Stretch" HorizontalContentAlignment="Center" />
            <Button x:Name="cancel" Grid.Column="3" Content="Cancel" IsEnabled="False" HorizontalAlignment="Stretch" HorizontalContentAlignment="Center" />
        </Grid>
        <Grid Grid.Row="1" ColumnDefinitions="4*,5*" ColumnSpacing="16">
            <Grid RowDefinitions="Auto,2*,Auto,3*" RowSpacing="8">
                <TextBlock Text="Request headers" FontWeight="SemiBold" MinHeight="32" VerticalAlignment="Center" />
                <TextBox x:Name="headers" Grid.Row="1" Classes="editor" PlaceholderText="One header per line" Text="Accept: application/json" />
                <Grid Grid.Row="2" ColumnDefinitions="*,Auto">
                    <TextBlock Text="Body" FontWeight="SemiBold" VerticalAlignment="Center" />
                    <ComboBox x:Name="mime" Grid.Column="1" SelectedIndex="0">
                        <ComboBoxItem>application/json</ComboBoxItem>
                        <ComboBoxItem>text/plain</ComboBoxItem>
                        <ComboBoxItem>application/x-www-form-urlencoded</ComboBoxItem>
                        <ComboBoxItem>application/xml</ComboBoxItem>
                    </ComboBox>
                </Grid>
                <TextBox x:Name="body" Grid.Row="3" Classes="editor" PlaceholderText="Optional request body" />
            </Grid>
            <Grid Grid.Column="1" RowDefinitions="Auto,*,Auto,140" RowSpacing="8">
                <Grid ColumnDefinitions="*,Auto">
                    <TextBlock Text="Response" FontWeight="SemiBold" VerticalAlignment="Center" />
                    <CheckBox x:Name="pretty" Grid.Column="1" Content="Format JSON" IsChecked="True" />
                </Grid>
                <TextBox x:Name="response" Grid.Row="1" Classes="editor" IsReadOnly="True" PlaceholderText="Send a request to see the response." />
                <TextBlock Grid.Row="2" Text="Response headers" FontWeight="SemiBold" />
                <TextBox x:Name="returned" Grid.Row="3" Classes="editor" IsReadOnly="True" />
            </Grid>
        </Grid>
        <TextBlock x:Name="status" Grid.Row="2" Text="Ready (30 s timeout, 1 MiB response limit)" TextWrapping="Wrap" />
    </Grid>
</Window>
'@

$win = [AvaloniaRuntimeXamlLoader]::Parse($xamlString, $null)
$ui = @{}
foreach ($name in 'pretty', 'method', 'url', 'send', 'cancel', 'headers', 'mime', 'body', 'response', 'returned', 'status') {
    $ui[$name] = $win.FindControl($name)
}

# Share only the current operation with the foreground cancellation handler.
$state = [hashtable]::Synchronized(@{ UI = $ui; TokenSource = $null })
$sendRequest = [EventCallback]::new()
$sendRequest.RunspaceMode = 'RunspacePoolAsyncUI'
$sendRequest.DisabledControlsWhileProcessing = $ui.send
$sendRequest.ArgumentList = $state
$sendRequest.ScriptBlock = {
    param($state)
    $ErrorActionPreference = 'Stop'
    $view = $state.UI
    $cts = [Threading.CancellationTokenSource]::new()
    $state.TokenSource = $cts
    $client = $request = $reply = $null
    try {
        $view.status.Text = 'Sending...'
        $view.response.Text = ''
        $view.returned.Text = ''
        $view.cancel.IsEnabled = $true
        $uri = [uri]$view.url.Text
        if (!$uri.IsAbsoluteUri -or $uri.Scheme -notin 'http','https') {
            throw 'Enter an absolute HTTP or HTTPS URL.'
        }
        $method = [string]$view.method.SelectedItem.Content
        $body = $view.body.Text
        $pretty = $view.pretty.IsChecked
        $request = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::new($method), $uri)
        if ($body) {
            if ($method -in 'GET','HEAD') { throw "Clear the body before sending $method." }
            $request.Content = [Net.Http.StringContent]::new($body, [Text.Encoding]::UTF8, [string]$view.mime.SelectedItem.Content)
        }
        foreach ($line in ($view.headers.Text -split '\r?\n')) {
            if ([string]::IsNullOrWhiteSpace($line)) { continue }
            $key, $value = $line -split ':', 2
            if (!$key.Trim() -or $null -eq $value) { throw 'Expected one Name: value pair per line.' }
            $key = $key.Trim()
            if ($key -in 'Content-Length','Transfer-Encoding') { throw 'The client manages message length.' }
            if ($key -like 'Content-*') {
                if (!$request.Content) { throw 'Content headers require a body.' }
                $null = $request.Content.Headers.Remove($key)
                $request.Content.Headers.Add($key, $value.Trim())
            } else {
                $request.Headers.Add($key, $value.Trim())
            }
        }

        # Show redirects directly and keep credentials confined to the selected endpoint.
        $handler = [Net.Http.HttpClientHandler]::new()
        $handler.AllowAutoRedirect = $false
        $handler.UseCookies = $false
        $handler.AutomaticDecompression = [Net.DecompressionMethods]::All
        $client = [Net.Http.HttpClient]::new($handler)
        $client.MaxResponseContentBufferSize = 1MB
        $cts.CancelAfter(30000)
        $clock = [Diagnostics.Stopwatch]::StartNew()
        $reply = $client.SendAsync($request, $cts.Token).GetAwaiter().GetResult()
        $bytes = $reply.Content.ReadAsByteArrayAsync($cts.Token).GetAwaiter().GetResult()
        $clock.Stop()
        $view.returned.Text = $reply.Headers.ToString() + $reply.Content.Headers.ToString()
        $text = $reply.Content.ReadAsStringAsync($cts.Token).GetAwaiter().GetResult()
        if ($pretty -and $text.TrimStart() -match '^[\[\{]') {
            try {
                $json = [Text.Json.JsonDocument]::Parse([string]$text, [Text.Json.JsonDocumentOptions]::new())
                try {
                    $options = [Text.Json.JsonSerializerOptions]::new()
                    $options.WriteIndented = $true
                    $text = [Text.Json.JsonSerializer]::Serialize($json.RootElement, [Text.Json.JsonElement], $options)
                } finally { $json.Dispose() }
            } catch [Text.Json.JsonException] {
                # Keep the original text if it isn't JSON.
            }
        }
        $view.response.Text = $text
        $view.status.Text = "HTTP $([int]$reply.StatusCode) $($reply.ReasonPhrase)  ·  $($clock.ElapsedMilliseconds) ms  ·  $($bytes.Length) bytes"
    } catch {
        $view.status.Text = if ($cts.IsCancellationRequested) { 'Cancelled or timed out' } else { $_.Exception.GetBaseException().Message }
    } finally {
        $state.TokenSource = $null
        if ($reply) { $reply.Dispose() }
        if ($request) { $request.Dispose() }
        if ($client) { $client.Dispose() }
        $cts.Dispose()
        $view.cancel.IsEnabled = $false
    }
}
$ui.send.AddClick($sendRequest)
$ui.cancel.AddClick({
    try { $token = $state.TokenSource; ${token}?.Cancel() } catch [ObjectDisposedException] { }
})
$win.Show()
$win.WaitForClosed()
