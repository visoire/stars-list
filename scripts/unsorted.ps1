# Lists starred repositories that are in no list yet.
. "$PSScriptRoot\lib.ps1"

$sorted = @(Get-StarLists | ForEach-Object { $_.repos })
$new = @(Get-Stars | Where-Object { $sorted -notcontains $_.full_name })

"$($new.Count) unsorted"
$new | ForEach-Object { "- $($_.full_name) | $($_.language) | $($_.description)" }
