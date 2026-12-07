<#
.SYNOPSIS
    Configures local Windows Terminal Services (RDP) session timeout policy keys.

.DESCRIPTION
    Applies the same policy registry keys managed by Active Directory GPO under:
    HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services

    Use this script for standalone/workgroup servers or testing prior to domain-wide GPO rollout.
    Note: Domain GPOs will overwrite these local policy keys upon gpupdate.

.PARAMETER DisconnectedMinutes
    Time limit in minutes before a disconnected RDP session is automatically logged off. Default: 60.

.PARAMETER IdleMinutes
    Optional time limit in minutes before an active but idle RDP session is disconnected. Default: 0 (not configured).

.EXAMPLE
    .\Set-RdpSessionTimeout.ps1 -DisconnectedMinutes 60

.EXAMPLE
    .\Set-RdpSessionTimeout.ps1 -DisconnectedMinutes 60 -IdleMinutes 120
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 1440)]
    [int]$DisconnectedMinutes = 60,

    [Parameter(Mandatory = $false)]
    [ValidateRange(0, 1440)]
    [int]$IdleMinutes = 0
)

# Require Administrator privileges
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Error "This script must be run as Administrator."
    exit 1
}

$regPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services"
$discMs  = $DisconnectedMinutes * 60 * 1000

if ($PSCmdlet.ShouldProcess($regPath, "Configure RDP session timeout policies")) {
    if (-not (Test-Path $regPath)) {
        New-Item -Path $regPath -Force | Out-Null
    }

    Set-ItemProperty -Path $regPath -Name "MaxDisconnectionTime" -Type DWord -Value $discMs
    Set-ItemProperty -Path $regPath -Name "fResetBroken" -Type DWord -Value 1

    if ($IdleMinutes -gt 0) {
        $idleMs = $IdleMinutes * 60 * 1000
        Set-ItemProperty -Path $regPath -Name "MaxIdleTime" -Type DWord -Value $idleMs
    }

    Write-Host "[+] RDP Session Timeout policy applied successfully:" -ForegroundColor Green
    Get-ItemProperty -Path $regPath | Select-Object MaxDisconnectionTime, MaxIdleTime, fResetBroken | Format-Table -AutoSize
}
