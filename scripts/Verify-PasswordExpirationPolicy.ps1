<#
.SYNOPSIS
    Audits Active Directory password expiration policies and reports expiring or non-expiring accounts.

.DESCRIPTION
    Read-only audit script that inspects:
    1. Default Domain Password Policy (via ActiveDirectory module, or fallback to `net accounts /domain`).
    2. Fine-Grained Password Policies (FGPP / PSO), if any exist.
    3. Enabled user accounts with PasswordNeverExpires enabled, and accounts expiring within the specified window.

.PARAMETER ExpiringWithinDays
    Highlight enabled accounts whose password expires within this many days. Default: 7.

.EXAMPLE
    .\Verify-PasswordExpirationPolicy.ps1

.EXAMPLE
    .\Verify-PasswordExpirationPolicy.ps1 -ExpiringWithinDays 14
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 90)]
    [int]$ExpiringWithinDays = 7
)

$hasADModule = $null -ne (Get-Module -ListAvailable -Name ActiveDirectory)

Write-Host "=== 1. Default Domain Password Policy ===" -ForegroundColor Cyan
if ($hasADModule) {
    Import-Module ActiveDirectory -ErrorAction Stop
    $policy = Get-ADDefaultDomainPasswordPolicy
    [PSCustomObject]@{
        MaxPasswordAge_days         = $policy.MaxPasswordAge.Days
        MinPasswordAge_days         = $policy.MinPasswordAge.Days
        PasswordHistoryCount        = $policy.PasswordHistoryCount
        MinPasswordLength           = $policy.MinPasswordLength
        ComplexityEnabled           = $policy.ComplexityEnabled
        ReversibleEncryptionEnabled = $policy.ReversibleEncryptionEnabled
    } | Format-List

    Write-Host "=== 2. Fine-Grained Password Policies (FGPP / PSO) ===" -ForegroundColor Cyan
    $fgpps = Get-ADFineGrainedPasswordPolicy -Filter * -ErrorAction SilentlyContinue
    if ($fgpps) {
        $fgpps | Select-Object Name, Precedence, MaxPasswordAge, MinPasswordLength, PasswordHistoryCount |
            Sort-Object Precedence | Format-Table -AutoSize
    } else {
        Write-Host "No Fine-Grained Password Policies configured." -ForegroundColor DarkGray
    }

    Write-Host "=== 3. Enabled Accounts with PasswordNeverExpires ===" -ForegroundColor Cyan
    $neverExpires = Get-ADUser -Filter { Enabled -eq $true -and PasswordNeverExpires -eq $true } -Properties PasswordLastSet
    if ($neverExpires) {
        Write-Warning "Found $($neverExpires.Count) enabled account(s) exempt from password expiration:"
        $neverExpires | Select-Object SamAccountName, Name, PasswordLastSet | Format-Table -AutoSize
    } else {
        Write-Host "[+] No enabled accounts have PasswordNeverExpires set." -ForegroundColor Green
    }

    Write-Host "=== 4. Accounts Expiring Within $ExpiringWithinDays Days (or Already Expired) ===" -ForegroundColor Cyan
    $cutoff = (Get-Date).AddDays($ExpiringWithinDays)
    $expiring = Get-ADUser -Filter { Enabled -eq $true -and PasswordNeverExpires -eq $false } `
        -Properties PasswordLastSet, "msDS-UserPasswordExpiryTimeComputed" |
        ForEach-Object {
            $rawExpiry = $_."msDS-UserPasswordExpiryTimeComputed"
            if ($rawExpiry -and $rawExpiry -ne 0 -and $rawExpiry -ne [int64]::MaxValue) {
                $expiryDate = [datetime]::FromFileTime($rawExpiry)
                if ($expiryDate -le $cutoff) {
                    [PSCustomObject]@{
                        SamAccountName  = $_.SamAccountName
                        PasswordLastSet = $_.PasswordLastSet
                        ExpiryDate      = $expiryDate
                        DaysRemaining   = [math]::Round(($expiryDate - (Get-Date)).TotalDays, 1)
                    }
                }
            }
        } | Sort-Object ExpiryDate

    if ($expiring) {
        $expiring | Format-Table -AutoSize
    } else {
        Write-Host "[+] No enabled user passwords expiring within the next $ExpiringWithinDays days." -ForegroundColor Green
    }
} else {
    Write-Warning "ActiveDirectory PowerShell module (RSAT) not found. Falling back to 'net accounts /domain'."
    net accounts /domain
}
