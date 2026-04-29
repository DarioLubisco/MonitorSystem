# Script to fix the "Start All Server" Task Scheduler task.
# This script must be run as Administrator.

$taskName = "Start All Server"
Write-Host "Updating task: $taskName" -ForegroundColor Cyan

$action = New-ScheduledTaskAction -Execute "powershell.exe" `
    -Argument "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"C:\source\MonitorSystem\MonitorServicios.ps1`"" `
    -WorkingDirectory "C:\source\MonitorSystem"

$triggerLogon = New-ScheduledTaskTrigger -AtLogOn
$triggerDaily = New-ScheduledTaskTrigger -Daily -At 6:24am

$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable `
    -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 15) `
    -DontStopIfGoingOnBatteries -DontStopOnIdleEnd `
    -ExecutionTimeLimit (New-TimeSpan -Days 3)

$principal = New-ScheduledTaskPrincipal -UserId "$($env:USERDOMAIN)\$($env:USERNAME)" -RunLevel Highest

try {
    Set-ScheduledTask -TaskName $taskName -Action $action -Trigger $triggerLogon, $triggerDaily -Settings $settings -Principal $principal -ErrorAction Stop
    Write-Host "Task updated successfully!" -ForegroundColor Green
} catch {
    Write-Host "Failed to update task. Error: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Make sure you are running this script as Administrator." -ForegroundColor Yellow
}
