<#
.SYNOPSIS
Diagnose persistent Windows background services, startup entries, scheduled tasks,
installed programs (including hidden SystemComponent=1 entries), and RAM usage.
.DESCRIPTION
Read-only by default. Pass -Apply to switch selected non-essential auto-start services
to Manual and remove orphan uninstall registry entries listed in $OrphanDisplayNames.
#>
[CmdletBinding()]
param(
[switch]$Apply,
[string[]]$ManualServices = @(
    'ALUpdateService',
    'AnySign4PC Launcher',
    'IJPLMSVC',
    'Nexon Launcher',
    'PCManager Service Store'
),
[string[]]$OrphanDisplayNames = @(
    'eISP 2.0'
)
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'

$ProtectedServices = @(
'WinDefend',
'MDCoreSvc',
'SecurityHealthService',
'BTAGService',
'defragsvc',
'diagsvc',
'RtkAudioUniversalService',
'NvContainerLocalSystem'
)

function Get-SystemSnapshotText {
$uninstallPaths = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
)

$autoServices = Get-CimInstance Win32_Service -ErrorAction SilentlyContinue |
    Where-Object { $_.StartMode -eq 'Auto' -and $_.PathName -notlike 'C:\Windows\*' } |
    Select-Object Name, DisplayName, State, StartMode |
    Format-Table -AutoSize |
    Out-String

$startupCmds = Get-CimInstance Win32_StartupCommand -ErrorAction SilentlyContinue |
    Select-Object Name, Location, Command |
    Format-Table -AutoSize -Wrap |
    Out-String

$scheduledTasks = Get-ScheduledTask -ErrorAction SilentlyContinue |
    Where-Object { $_.TaskPath -notlike '\Microsoft*' -and $_.State -ne 'Disabled' } |
    Select-Object TaskName, TaskPath, State |
    Format-Table -AutoSize |
    Out-String

$installedApps = Get-ItemProperty $uninstallPaths -ErrorAction SilentlyContinue |
    Where-Object { -not [string]::IsNullOrWhiteSpace($_.DisplayName) } |
    Select-Object DisplayName, Publisher, SystemComponent, UninstallString |
    Sort-Object DisplayName -Unique |
    Format-Table -AutoSize -Wrap |
    Out-String

$os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
$totalGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
$freeGB  = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
$usedGB  = [math]::Round($totalGB - $freeGB, 1)

@"
=== 1. Auto-Start Non-Windows Services ===
$autoServices
=== 2. Startup Commands ===
$startupCmds
=== 3. Active Non-Microsoft Scheduled Tasks ===
$scheduledTasks
=== 4. Installed Programs (Including Hidden SystemComponents) ===
$installedApps
=== 5. Memory (RAM) Status ===
Total RAM: ${totalGB}GB / Used: ${usedGB}GB / Free: ${freeGB}GB
"@
}

if (-not $Apply) {
$report = Get-SystemSnapshotText
$report | Set-Clipboard -ErrorAction SilentlyContinue
Write-Output $report
Write-Host "점검이 완료되었습니다. 결과가 클립보드에 복사되었습니다." -ForegroundColor Green
return
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
[Security.Principal.WindowsBuiltInRole]::Administrator
)
if (-not $isAdmin) {
Write-Error "정리(-Apply) 실행에는 관리자 권한 PowerShell이 필요합니다."
return
}

foreach ($svcName in $ManualServices) {
if ($ProtectedServices -contains $svcName) {
    Write-Warning "보호 대상 서비스 건너뜀: $svcName"
    continue
}
$svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
if ($null -ne $svc) {
    Set-Service -Name $svcName -StartupType Manual -ErrorAction SilentlyContinue
    Stop-Service -Name $svcName -Force -ErrorAction SilentlyContinue
    Write-Host "[서비스 수동 전환] $svcName" -ForegroundColor Cyan
}
}

$regPaths = @(
'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
foreach ($targetName in $OrphanDisplayNames) {
$matches = Get-ItemProperty $regPaths -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -eq $targetName -and [string]::IsNullOrWhiteSpace($_.UninstallString) }
foreach ($item in $matches) {
    Remove-Item -Path $item.PSPath -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "[고아 레지스트리 제거] $targetName ($($item.PSChildName))" -ForegroundColor Yellow
}
}

$postReport = Get-SystemSnapshotText
$postReport | Set-Clipboard -ErrorAction SilentlyContinue
Write-Host "정리 및 재점검 완료! 결과가 클립보드에 복사되었습니다." -ForegroundColor Green
