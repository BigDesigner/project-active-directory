<#
.SYNOPSIS
    Configures a 45-day Active Directory password expiration policy (Default Domain Policy or FGPP).

.DESCRIPTION
    Applies standardized Active Directory password expiration and strength settings either:
    - Domain-wide via Set-ADDefaultDomainPasswordPolicy (-Scope Domain), or
    - Targeted to a specific AD security group via Fine-Grained Password Policy (-Scope FGPP).

    Requires the ActiveDirectory PowerShell module (RSAT / Domain Controller) and Domain Admin privileges.

.PARAMETER Scope
    Target scope: 'Domain' (Default Domain Policy) or 'FGPP' (Fine-Grained Password Policy / PSO). Default: Domain.

.PARAMETER MaxPasswordAgeDays
    Maximum password age in days before forced rotation. Default: 45.

.PARAMETER MinPasswordAgeDays
    Minimum password age in days to prevent immediate password cycling. Default: 1.

.PARAMETER PasswordHistoryCount
    Number of previous passwords remembered. Default: 24.

.PARAMETER MinPasswordLength
    Minimum required password length. Default: 14.

.PARAMETER PolicyName
    Name of the Fine-Grained Password Policy (used only when -Scope FGPP). Default: PSO-45Day-Password-Policy.

.PARAMETER Precedence
    Precedence for the Fine-Grained Password Policy (lower number = higher priority). Default: 10.

.PARAMETER TargetGroup
    Optional AD security group or user SamAccountName to assign the FGPP to (used only when -Scope FGPP).

.EXAMPLE
    .\Set-PasswordExpirationPolicy.ps1 -Scope Domain -MaxPasswordAgeDays 45 -WhatIf

.EXAMPLE
    .\Set-PasswordExpirationPolicy.ps1 -Scope Domain -MaxPasswordAgeDays 45

.EXAMPLE
    .\Set-PasswordExpirationPolicy.ps1 -Scope FGPP -PolicyName "PSO-45Day-Password-Policy" -TargetGroup "GRP-45Day-PasswordPolicy"
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Mandatory = $false)]
    [ValidateSet("Domain", "FGPP")]
    [string]$Scope = "Domain",

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 365)]
    [int]$MaxPasswordAgeDays = 45,

    [Parameter(Mandatory = $false)]
    [ValidateRange(0, 90)]
    [int]$MinPasswordAgeDays = 1,

    [Parameter(Mandatory = $false)]
    [ValidateRange(0, 24)]
    [int]$PasswordHistoryCount = 24,

    [Parameter(Mandatory = $false)]
    [ValidateRange(8, 128)]
    [int]$MinPasswordLength = 14,

    [Parameter(Mandatory = $false)]
    [string]$PolicyName = "PSO-45Day-Password-Policy",

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 1000)]
    [int]$Precedence = 10,

    [Parameter(Mandatory = $false)]
    [string]$TargetGroup
)

# Require Administrator privileges
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Error "This script must be run as Administrator (with Domain Admin permissions)."
    exit 1
}

# Require ActiveDirectory module
if (-not (Get-Module -ListAvailable -Name ActiveDirectory)) {
    Write-Error "The ActiveDirectory PowerShell module (RSAT) is required. Run on a Domain Controller or install RSAT-AD-PowerShell."
    exit 1
}
Import-Module ActiveDirectory -ErrorAction Stop

if ($MinPasswordAgeDays -ge $MaxPasswordAgeDays) {
    Write-Error "MinPasswordAgeDays ($MinPasswordAgeDays) must be less than MaxPasswordAgeDays ($MaxPasswordAgeDays)."
    exit 1
}

$maxAge = New-TimeSpan -Days $MaxPasswordAgeDays
$minAge = New-TimeSpan -Days $MinPasswordAgeDays

if ($Scope -eq "Domain") {
    $domain = (Get-ADDomain).DNSRoot
    if ($PSCmdlet.ShouldProcess($domain, "Configure Default Domain Password Policy (MaxPasswordAge = $MaxPasswordAgeDays days)")) {
        Set-ADDefaultDomainPasswordPolicy -Identity $domain `
            -MaxPasswordAge $maxAge `
            -MinPasswordAge $minAge `
            -PasswordHistoryCount $PasswordHistoryCount `
            -MinPasswordLength $MinPasswordLength `
            -ComplexityEnabled $true `
            -ReversibleEncryptionEnabled $false

        Write-Host "[+] Default Domain Password Policy updated successfully for '$domain':" -ForegroundColor Green
        Get-ADDefaultDomainPasswordPolicy -Identity $domain |
            Select-Object MaxPasswordAge, MinPasswordAge, PasswordHistoryCount, MinPasswordLength, ComplexityEnabled, ReversibleEncryptionEnabled |
            Format-List
    }
} else {
    $existing = Get-ADFineGrainedPasswordPolicy -Filter "Name -eq '$PolicyName'" -ErrorAction SilentlyContinue

    if ($null -eq $existing) {
        if ($PSCmdlet.ShouldProcess($PolicyName, "Create Fine-Grained Password Policy (MaxPasswordAge = $MaxPasswordAgeDays days)")) {
            New-ADFineGrainedPasswordPolicy `
                -Name $PolicyName `
                -Precedence $Precedence `
                -MaxPasswordAge $maxAge `
                -MinPasswordAge $minAge `
                -PasswordHistoryCount $PasswordHistoryCount `
                -MinPasswordLength $MinPasswordLength `
                -ComplexityEnabled $true `
                -ReversibleEncryptionEnabled $false `
                -LockoutThreshold 5 `
                -LockoutDuration (New-TimeSpan -Minutes 30) `
                -LockoutObservationWindow (New-TimeSpan -Minutes 30)

            Write-Host "[+] Created Fine-Grained Password Policy '$PolicyName'." -ForegroundColor Green
        }
    } else {
        if ($PSCmdlet.ShouldProcess($PolicyName, "Update existing Fine-Grained Password Policy (MaxPasswordAge = $MaxPasswordAgeDays days)")) {
            Set-ADFineGrainedPasswordPolicy `
                -Identity $PolicyName `
                -Precedence $Precedence `
                -MaxPasswordAge $maxAge `
                -MinPasswordAge $minAge `
                -PasswordHistoryCount $PasswordHistoryCount `
                -MinPasswordLength $MinPasswordLength `
                -ComplexityEnabled $true `
                -ReversibleEncryptionEnabled $false

            Write-Host "[+] Updated Fine-Grained Password Policy '$PolicyName'." -ForegroundColor Green
        }
    }

    if (-not [string]::IsNullOrWhiteSpace($TargetGroup)) {
        if ($PSCmdlet.ShouldProcess($TargetGroup, "Assign FGPP '$PolicyName'")) {
            Add-ADFineGrainedPasswordPolicySubject -Identity $PolicyName -Subjects $TargetGroup
            Write-Host "[+] Assigned '$PolicyName' to '$TargetGroup'." -ForegroundColor Green
        }
    }

    Get-ADFineGrainedPasswordPolicy -Identity $PolicyName -ErrorAction SilentlyContinue |
        Select-Object Name, Precedence, MaxPasswordAge, MinPasswordAge, PasswordHistoryCount, MinPasswordLength, AppliesTo |
        Format-List
}
