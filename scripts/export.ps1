# Regenerates LISTS.md and lists.json from the lists on GitHub.
. "$PSScriptRoot\lib.ps1"

$root = Split-Path $PSScriptRoot -Parent
$lists = @(Get-StarLists | Sort-Object slug)
# This repository is public: only public repositories may be written to the files.
$info = @{}
Get-Stars | Where-Object { -not $_.private } | ForEach-Object { $info[$_.full_name] = $_ }
$sorted = @($lists | ForEach-Object { $_.repos })
$open = @($info.Keys | Where-Object { $sorted -notcontains $_ } | Sort-Object)
foreach ($l in $lists) { $l.repos = @($l.repos | Where-Object { $info.ContainsKey($_) }) }

$md = New-Object System.Collections.Generic.List[string]
$md.Add('# Listen und Repos')
$md.Add('')
$md.Add("Erzeugt mit ``scripts/export.ps1`` am $(Get-Date -Format yyyy-MM-dd). Nicht von Hand bearbeiten.")

function Add-Repo($name) {
    $text = "$($info[$name].description)" -replace '[\r\n]+', ' '
    $line = "- [$name](https://github.com/$name)"
    if ($text) { $line += ": $($text -replace '([\\`*_<>\[\]|])', '\$1')" }
    $md.Add($line)
}

foreach ($l in $lists) {
    $md.Add('')
    $md.Add("## $($l.name) ($($l.repos.Count))")
    $md.Add('')
    $md.Add("Slug ``$($l.slug)``, [auf GitHub](https://github.com/stars/$User/lists/$($l.slug))")
    $md.Add('')
    foreach ($r in $l.repos) { Add-Repo $r }
}
if ($open) {
    $md.Add('')
    $md.Add("## Noch nicht einsortiert ($($open.Count))")
    $md.Add('')
    foreach ($r in $open) { Add-Repo $r }
}

$data = [ordered]@{
    user     = $User
    lists    = @($lists | ForEach-Object { [ordered]@{ slug = $_.slug; name = $_.name; repos = $_.repos } })
    unsorted = $open
}

$utf8 = New-Object System.Text.UTF8Encoding $false
[IO.File]::WriteAllText("$root\LISTS.md", (($md -join "`n") + "`n"), $utf8)
[IO.File]::WriteAllText("$root\lists.json", (($data | ConvertTo-Json -Depth 5) + "`n"), $utf8)
"Exported $($lists.Count) lists, $($open.Count) unsorted"
