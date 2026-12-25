param(
 [Parameter(Mandatory)][ValidateRange(1,65535)][int]$Port,
 [Parameter(Mandatory)][string]$ExpectedId,
 [switch]$Agent
)
$ErrorActionPreference='Stop'
$url="http://127.0.0.1:$Port"
$info=Invoke-RestMethod "$url/.well-known/t3/environment" -NoProxy -TimeoutSec 8
if ($info.environmentId -ne $ExpectedId) { throw 'Wrong environment; stop before pairing' }
$result=[ordered]@{Label=$info.label; EnvironmentId=$info.environmentId; Url=$url}
if ($Agent) {
    $raw=t3 environment list --json
    if ($LASTEXITCODE) { throw 'T3 CLI failed' }
    $link=@(($raw | ConvertFrom-Json) | Where-Object environmentId -eq $ExpectedId)
    if ($link.Count -ne 1 -or $link[0].urls.Count -ne 1 -or
        $link[0].urls[0].TrimEnd('/') -ne $url -or $link[0].status -ne 'reachable') {
        throw 'Missing, offline, mixed or incorrect agent route'
    }
    foreach ($field in "status","access","expiresAt") { $result[$field]=$link[0].$field }
}
[pscustomobject]$result
