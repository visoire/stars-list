# Shared helpers. Queries contain no double quotes: Windows PowerShell 5.1 strips them from native arguments.
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$User = 'visoire'
$Ignored = @('future-ideas')

function Invoke-Gql {
    param([string]$Query, [string[]]$Fields)
    $ghArgs = @('api', 'graphql', '-f', "query=$Query")
    foreach ($f in $Fields) { $ghArgs += @('-f', $f) }
    $raw = & gh @ghArgs
    if ($LASTEXITCODE -ne 0) { throw "gh api graphql failed: $raw" }
    ($raw | Out-String | ConvertFrom-Json).data
}

function Get-StarLists {
    $data = Invoke-Gql 'query($u:String!) { user(login:$u) { lists(first:32) { nodes { id slug name } } } }' @("u=$User")
    $itemQuery = 'query($id:ID!,$after:String) { node(id:$id) { ... on UserList { items(first:100, after:$after) { pageInfo { hasNextPage endCursor } nodes { ... on Repository { nameWithOwner } } } } } }'
    foreach ($list in $data.user.lists.nodes) {
        if ($Ignored -contains $list.slug) { continue }
        $repos = @()
        $after = $null
        do {
            $fields = @("id=$($list.id)")
            if ($after) { $fields += "after=$after" }
            $page = (Invoke-Gql $itemQuery $fields).node.items
            $repos += @($page.nodes | ForEach-Object nameWithOwner)
            $after = $page.pageInfo.endCursor
        } while ($page.pageInfo.hasNextPage)
        [pscustomobject]@{ slug = $list.slug; name = $list.name; id = $list.id; repos = @($repos | Sort-Object) }
    }
}

function Get-Stars {
    $raw = & gh api --paginate "users/$User/starred?per_page=100"
    if ($LASTEXITCODE -ne 0) { throw 'Reading stars failed' }
    # --paginate prints one JSON array per page; join them into one.
    $json = ($raw -join '') -replace '\]\s*\[', ','
    $json | ConvertFrom-Json | ForEach-Object { $_ }
}
