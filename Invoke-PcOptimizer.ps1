[CmdletBinding()]
param(
[switch]$Apply,
[string[]]$ManualServices = @('ALUpdateService','AnySign4PC Launcher','IJPLMSVC','Nexon Launcher','PCManager Service Store'),
[string[]]$OrphanDisplayNames = @('eISP 2.0')
)
$ProtectedServices = @('WinDefend','MDCoreSvc','SecurityHealthService','BTAGService','defragsvc','diagsvc','RtkAudioUniversalService','NvContainerLocalSystem')
function Get-SystemSnapshotText {
$paths = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*')
$svc = Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.StartMode -eq 'Auto' -and $_.PathName -notlike 'C:\Windows\*' } | Select-Object Name,DisplayName,State,StartMode | Format-Table -AutoSize | Out-String
$st  = Get-CimInstance Win32_StartupCommand -ErrorAction SilentlyContinue | Select-Object Name,Location,Command | Format-Table -AutoSize -Wrap | Out-String
$tk  = Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskPath -notlike '\Microsoft*' -and $_.State -ne 'Disabled' } | Select-Object TaskName,TaskPath,State | Format-Table -AutoSize | Out-String
$app = Get-ItemProperty $paths -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName } | Select-Object DisplayName,Publisher,SystemComponent,UninstallString | Sort-Object DisplayName -Unique | Format-Table -AutoSize -Wrap | Out-String
$os  = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
$tot = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1); $fre = [math]::Round($os.FreePhysicalMemory / 1MB, 1); $usd = [math]::Round($tot - $fre, 1)
"=== 1. Auto-Start Services ===`n$svc=== 2. Startup Commands ===`n$st=== 3. Scheduled Tasks ===`n$tk=== 4. Installed Programs ===`n$app=== 5. Memory ===`nTotal: ${tot}GB / Used: ${usd}GB / Free: ${fre}GB"
}
if (-not $Apply) { $r = Get-SystemSnapshotText; $r | Set-Clipboard -ErrorAction SilentlyContinue; Write-Output $r; return }
foreach ($s in $ManualServices) { if ($ProtectedServices -notcontains $s) { Set-Service -Name $s -StartupType Manual -ErrorAction SilentlyContinue; Stop-Service -Name $s -Force -ErrorAction SilentlyContinue } }
$reg = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*')
foreach ($o in $OrphanDisplayNames) { Get-ItemProperty $reg -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -eq $o -and [string]::IsNullOrWhiteSpace($_.UninstallString) } | ForEach-Object { Remove-Item -Path $_.PSPath -Recurse -Force -ErrorAction SilentlyContinue } }
$r = Get-SystemSnapshotText; $r | Set-Clipboard -ErrorAction SilentlyContinue; Write-Output $r
