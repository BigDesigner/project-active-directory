<#
.SYNOPSIS
    Audits applied RDP session timeout GPO registry values and lists current user sessions.

.DESCRIPTION
    Read-only verification script that inspects HKLM Terminal Services policy settings
    and outputs active/disconnected sessions via `query user`.

.EXAMPLE
    .\Verify-RdpSessionPolicy.ps1
#>

[CmdletBinding()]
param()

$regPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services"

Write-Host "=== 1. RDP Session Policy Registry Check ===" -ForegroundColor Cyan
if (Test-Path $regPath) {
    $props = Get-ItemProperty -Path $regPath -ErrorAction SilentlyContinue
    $discMs = $props.MaxDisconnectionTime
    $idleMs = $props.MaxIdleTime
    $reset  = $props.fResetBroken

    [PSCustomObject]@{
        MaxDisconnectionTime_ms  = $discMs
        MaxDisconnectionTime_min = if ($null -ne $discMs) { [math]::Round($discMs / 60000, 1) } else { "Not Set" }
        MaxIdleTime_ms           = $idleMs
        MaxIdleTime_min          = if ($null -ne $idleMs) { [math]::Round($idleMs / 60000, 1) } else { "Not Set" }
        EndSessionOnLimit        = if ($reset -eq 1) { "Enabled (1)" } else { "Not Enabled ($reset)" }
    } | Format-List
} else {
    Write-Warning "Policy registry path does not exist: $regPath (No GPO or local policy applied)."
}

Write-Host "=== 2. Current Logged-On & Disconnected Sessions ===" -ForegroundColor Cyan
if (Get-Command query.exe -ErrorAction SilentlyContinue) {
    query user 2>&1
} else {
    Write-Warning "query.exe not found on this system."
}
