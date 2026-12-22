if (!$PSScriptRoot) {
    $examples = Invoke-RestMethod 'https://api.github.com/repos/SaihonFox/GliderUI/contents/examples?ref=main' -ErrorAction Stop
    foreach ($example in $examples) {
        if ($example.name -match '^[a-zA-Z0-9_-]+\.ps1$' -and $example.name -ne 'PlayAllExamples.ps1') {
            $code = Invoke-RestMethod "https://raw.githubusercontent.com/SaihonFox/GliderUI/main/examples/$($example.name)" -ErrorAction Stop
            & ([scriptblock]::Create($code))
        }
    }
    return
}

$examples = Get-ChildItem $PSScriptRoot/*.ps1 -Exclude $MyInvocation.MyCommand.Name
foreach ($example in $examples) {
    & $example.FullName
}
