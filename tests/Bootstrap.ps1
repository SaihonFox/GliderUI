#Requires -Version 7.7
# Run after Build.ps1 on Windows. The HTTP listener is loopback-only.
$ErrorActionPreference = 'Stop'
$root = [IO.Directory]::CreateTempSubdirectory('GliderUI-Web-').FullName
$oldLocal = $env:LOCALAPPDATA
$oldModules = $env:PSModulePath
$listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
$job = $null
$rid = [Runtime.InteropServices.RuntimeInformation]::RuntimeIdentifier
try {
    $listener.Start()
    $url = "http://127.0.0.1:$($listener.LocalEndpoint.Port)"
    $env:LOCALAPPDATA = $root
    Set-Content "$root/Probe.ps1" @"
#Requires -Version 7.7
`$ErrorActionPreference = 'Stop'
if (!(Test-Path "`$PSScriptRoot/Probe.axaml")) { throw 'Missing view' }
if (!(Test-Path "`$PSScriptRoot/../module/GliderUI/bin/net11.0/GliderUI.dll")) { throw 'Missing client' }
'Probe passed'
"@
    Set-Content "$root/Probe.axaml" '<UserControl />'
    & "$PSScriptRoot/../tools/Export-GLIApplication.ps1" "$root/Probe.ps1" -BaseUrl $url -Runtime $rid -Output "$root/out"
    $zip = "$root/out/Probe-$rid.zip"
    $launcher = "$root/out/Probe.ps1"
    $job = Start-ThreadJob -ArgumentList $listener, $zip -ScriptBlock {
        param($listener, $zip)
        $ErrorActionPreference = 'Stop'
        foreach ($file in @($null, $zip)) {
            $client = $listener.AcceptTcpClient()
            try {
                $stream = $client.GetStream()
                $reader = [IO.StreamReader]::new($stream)
                while ($reader.ReadLine()) {}
                $bytes = if ($file) { [IO.File]::OpenRead($file) } else { [IO.MemoryStream]::new([byte[]](1,2,3)) }
                try {
                    $stream.Write([Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nConnection: close`r`nContent-Length: $($bytes.Length)`r`n`r`n"))
                    $bytes.CopyTo($stream)
                } finally { $bytes.Dispose() }
            } finally { $client.Dispose() }
        }
    }
    try {
        & $launcher
        throw 'Corrupt package accepted.'
    } catch {
        if ($_.Exception.Message -notlike 'SHA-256 mismatch*') { throw }
    }
    if ((& $launcher) -ne 'Probe passed') { throw 'Cold start failed.' }
    $listener.Stop()
    if ((& $launcher) -ne 'Probe passed') { throw 'Offline cache failed.' }
    if ($env:PSModulePath -ne $oldModules) { throw 'PSModulePath was not restored.' }
    'Bootstrap passed'
} finally {
    $listener.Stop()
    if ($job) { Remove-Job $job -Force }
    $env:LOCALAPPDATA = $oldLocal
    if ([IO.Path]::GetDirectoryName($root) -eq [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetTempPath()) -and
        [IO.Path]::GetFileName($root).StartsWith('GliderUI-Web-')) {
        Remove-Item -LiteralPath $root -Recurse -Force
    }
}
