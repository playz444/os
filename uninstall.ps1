$ErrorActionPreference = 'SilentlyContinue'

# 1. Remove startup entries (Scheduled Task + HKCU Run + StartupApproved)
try { Unregister-ScheduledTask -TaskName 'RuntimeServiceHost' -Confirm:$false -ErrorAction SilentlyContinue } catch { }
try { schtasks /Delete /TN 'RuntimeServiceHost' /F 2>$null | Out-Null } catch { }
Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'RuntimeServiceHost'
Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run' -Name 'RuntimeServiceHost'

# 2. Stop running host process bound to port 5050 or 30232
try {
    $conns = Get-NetTCPConnection -LocalPort 5050,30232 -State Listen -ErrorAction SilentlyContinue
    foreach ($c in $conns) {
        if ($c.OwningProcess -gt 4) {
            Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue
        }
    }
} catch { }

# 3. Remove script host folder
$hostDir = Join-Path $env:LOCALAPPDATA 'RuntimeServiceHost'
if (Test-Path -LiteralPath $hostDir) {
    Remove-Item -LiteralPath $hostDir -Recurse -Force -ErrorAction SilentlyContinue
}

# 4. Remove firewall rule if elevated
try {
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if ($isAdmin) {
        netsh advfirewall firewall delete rule name="CoreSvcWeb" 2>$null | Out-Null
    }
} catch { }

Write-Host "Uninstalled RuntimeServiceHost."
