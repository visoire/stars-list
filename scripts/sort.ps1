# Adds a repository to one or more lists and keeps the lists it is already in.
# Usage: ./scripts/sort.ps1 owner/name ai-agents [my-projects]
# Needs the 'user' token scope: gh auth refresh -h github.com -s user
param(
    [Parameter(Mandatory)][string]$Repo,
    [Parameter(Mandatory, ValueFromRemainingArguments)][string[]]$Slugs
)
. "$PSScriptRoot\lib.ps1"

$lists = @(Get-StarLists)
$unknown = @($Slugs | Where-Object { $lists.slug -notcontains $_ })
if ($unknown) { throw "Unknown list: $($unknown -join ', '). Known: $($lists.slug -join ', ')" }

$info = & gh api "repos/$Repo" | Out-String | ConvertFrom-Json
if ($LASTEXITCODE -ne 0) { throw "Repository not found: $Repo" }

# The mutation replaces all lists of the item, so send the existing ones too.
# Ignored lists are not read by Get-StarLists, so look them up separately to keep them.
$all = (Invoke-Gql 'query($u:String!) { user(login:$u) { lists(first:32) { nodes { id slug items(first:100) { nodes { ... on Repository { nameWithOwner } } } } } } }' @("u=$User")).user.lists.nodes
$ids = @($all | Where-Object { ($Slugs -contains $_.slug) -or (@($_.items.nodes.nameWithOwner) -contains $info.full_name) } | ForEach-Object id)

$mutation = 'mutation($item:ID!' + (-join (0..($ids.Count - 1) | ForEach-Object { ",`$l$($_):ID!" })) + ') { updateUserListsForItem(input:{itemId:$item, listIds:[' + ((0..($ids.Count - 1) | ForEach-Object { "`$l$_" }) -join ',') + ']}) { lists { slug } } }'
$fields = @("item=$($info.node_id)")
for ($i = 0; $i -lt $ids.Count; $i++) { $fields += "l$i=$($ids[$i])" }

$result = Invoke-Gql $mutation $fields
"$($info.full_name) is now in: $(@($result.updateUserListsForItem.lists.slug) -join ', ')"
