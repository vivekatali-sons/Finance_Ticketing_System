# Installs Finance.GraphPoller as a Windows Service with auto-restart recovery.
# Run from an ELEVATED PowerShell on the UAT/prod server.
#
#   .\install-service.ps1 -BinPath "E:\Services\FinanceGraphPoller\Finance.GraphPoller.exe"
#
# Before running, set the Graph client secret for the machine (the service
# reads it from the Graph__ClientSecret environment variable):
#   setx Graph__ClientSecret "<client-secret>" /M
# (Restart the service after changing the env var so it picks up the new value.)

param(
    [Parameter(Mandatory = $true)] [string] $BinPath,
    [string] $ServiceName = "FinanceGraphPoller",
    [string] $DisplayName = "Finance Graph Poller"
)

if (-not (Test-Path $BinPath)) { throw "BinPath not found: $BinPath" }

Write-Host "Creating service '$ServiceName' -> $BinPath"
sc.exe create $ServiceName binPath= "`"$BinPath`"" start= auto displayName= "$DisplayName"

# Auto-restart on crash: wait 60s then restart, ×3; failure counter resets every 24h.
Write-Host "Configuring recovery (auto-restart on failure)"
sc.exe failure $ServiceName reset= 86400 actions= restart/60000/restart/60000/restart/60000

Write-Host "Starting service"
sc.exe start $ServiceName

Write-Host "Done. Verify:"
Write-Host "  sc.exe query $ServiceName"
Write-Host "  sc.exe qfailure $ServiceName"
Write-Host "  Invoke-RestMethod http://localhost:5005/api/v2/health"
Write-Host ""
Write-Host "Logs: <publish-folder>\logs\finance-poller-*.log"
