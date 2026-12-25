# PowerShell 7. Install only after a successful foreground test.
[CmdletBinding()]
param(
 [ValidateSet('Check','Run','Install','Status','Remove')] [string]$Action='Check',
 [ValidateSet('A','B','C')] [string]$Device='A',
 [ValidateSet('Both','Publish','Access')] [string]$Mode='Both',
 [string]$Directory="$HOME\.ssh\t3-guide"
)
$ErrorActionPreference='Stop'
$task="T3Guide-$Device"
$cfg=Join-Path $Directory "$Device.conf"
$ssh=(Get-Command ssh.exe).Source
$aliasName="t3-$Device"
function Get-GuideTask {
    Get-ScheduledTask -TaskName $task -TaskPath '\' -ErrorAction SilentlyContinue
}
if ($Action -in 'Status','Remove') {
    $item=Get-GuideTask
    if (!$item) { Write-Output 'Not installed'; return }
    if ($Action -eq 'Status') { $item | Select-Object TaskName,State,Description; return }
    if ($item.Description -notlike 'T3Guide managed *') { throw 'Unmanaged task' }
    Stop-ScheduledTask -InputObject $item
    Unregister-ScheduledTask -InputObject $item -Confirm:$false
    return
}
if (!(Test-Path -LiteralPath $cfg)) { throw "Missing $cfg" }
$resolved=& $ssh -G -F $cfg $aliasName
if ($LASTEXITCODE) { throw 'Invalid SSH configuration' }
$mapping=@($resolved | Where-Object { $_ -match '^(localforward|remoteforward) ' })
if (!$mapping.Count) { throw 'No forwards' }
$wantLocal=$Mode -ne 'Publish'
$wantRemote=$Mode -ne 'Access'
if ($wantLocal -ne [bool]($mapping -match '^localforward ') -or
    $wantRemote -ne [bool]($mapping -match '^remoteforward ')) { throw 'Mode differs from .conf; edit the forward lines first' }
if ($Action -eq 'Check') { $mapping; return }
if ($Action -eq 'Install') {
    if (Get-GuideTask) { throw 'Task exists. Review Status before Remove and Install.' }
    $user=[Security.Principal.WindowsIdentity]::GetCurrent().Name
    $exe=(Get-Process -Id $PID).Path
    if ($exe -notlike '*pwsh.exe') { throw 'Use PowerShell 7' }
    $a=New-ScheduledTaskAction -Execute $exe -Argument ('-NoProfile -NonInteractive -WindowStyle Hidden -File "{0}" -Action Run -Device {1} -Mode {2} -Directory "{3}"' -f $PSCommandPath,$Device,$Mode,$Directory)
    $tr=New-ScheduledTaskTrigger -AtLogOn -User $user
    $settings=New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -RestartCount 5 -RestartInterval (New-TimeSpan -Minutes 1)
    $principal=New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
    Register-ScheduledTask -TaskName $task -Action $a -Trigger $tr -Settings $settings -Principal $principal -Description "T3Guide managed $Mode" | Out-Null
    Start-ScheduledTask -TaskName $task
    return
}
$log=Join-Path $Directory "$Device.log"
$delay=2
while ($true) {
    if ((Test-Path $log) -and (Get-Item $log).Length -gt 1MB) {
        Move-Item -LiteralPath $log -Destination "$log.1" -Force
    }
    $start=Get-Date
    & $ssh -NT -E $log -F $cfg $aliasName
    $rc=$LASTEXITCODE
    if (((Get-Date)-$start).TotalSeconds -gt 90) { $delay=2 }
    Add-Content -Path $log -Value "$(Get-Date -Format o) exit=$rc retry=$delay"
    Start-Sleep -Seconds $delay
    $delay=[Math]::Min(60,$delay*2)
}