> 🌐 **Language / Dil:** **English** | [Türkçe](../gpo-tr/password-expiration-policy.md)

# GPO Guide: 45-Day Automatic Password Expiration Policy

## 1. Security Rationale

Enforcing a **45-day maximum password age** in Active Directory ensures that user credentials are rotated on a predictable schedule, limiting the window of exposure if a password hash or plaintext credential is compromised without immediate detection.

This control addresses three key operational and compliance requirements:
1. **Reduced Credential Exposure Window:** Limits the usable lifetime of stolen or leaked passwords (MITRE ATT&CK **T1078 — Valid Accounts** and **T1110 — Brute Force**).
2. **Regulatory & Audit Compliance:** Meets strict internal security baselines and periodic credential rotation mandates commonly audited under **ISO 27001**, **PCI-DSS**, and **KVKK / GDPR** technical controls.
3. **Prevention of Password Cycling:** When paired with **Minimum password age** and **Enforce password history**, prevents users from immediately resetting back to a previously used password.

> **Modern Security Note (NIST SP 800-63B):** Where strong **MFA** and breached-password screening are universally enforced, NIST SP 800-63B discourages arbitrary frequent rotation because it can encourage predictable password patterns. Use a 45-day rotation policy where required by compliance frameworks, legacy/non-MFA environments, or privileged-tier security policies—and combine it with strong length/history rules.

---

## 2. Step-by-Step Configuration

> **Critical Active Directory Rule:** Domain-wide **Account Policies** (Password Policy) in Group Policy are **only** applied to Active Directory domain user accounts when linked at the **Domain Root** (typically `Default Domain Policy`). Linking a Password Policy GPO to a child OU only affects *local* accounts on computers inside that OU—**not** domain users.
>
> - To apply the 45-day rule to **all domain users**, use **Method A (Default Domain Policy via GPMC)**.
> - To apply the 45-day rule only to **specific groups or users** (e.g., privileged admins or a pilot group), use **Method B (Fine-Grained Password Policy / FGPP)**.

---

### Method A: Domain-Wide Policy via GPMC (`Default Domain Policy`)

Perform the following steps on a Domain Controller or management workstation with **Group Policy Management Console (`gpmc.msc`)**:

#### Step 1: Open the Default Domain Policy
1. Open **`gpmc.msc`**.
2. Expand your forest and domain (e.g., `corp.example`).
3. Right-click **`Default Domain Policy`** → **Edit...**

#### Step 2: Configure Password Policy
Navigate to:

```text
Computer Configuration
 └── Policies
      └── Windows Settings
           └── Security Settings
                └── Account Policies
                     └── Password Policy
```

Configure the following settings:

| Policy Name | Recommended Value | Effect |
| :--- | :--- | :--- |
| **Maximum password age** | **`45 days`** | Forces users to change their password automatically every 45 days. |
| **Minimum password age** | **`1 day`** | Prevents users from cycling through passwords immediately to reuse an old password. |
| **Enforce password history** | **`24 passwords remembered`** | Blocks reuse of the last 24 passwords. |
| **Minimum password length** | **`14 characters`** | Enforces strong passphrase/password length (CIS Benchmark). |
| **Password must meet complexity requirements** | **`Enabled`** | Requires uppercase, lowercase, digits, and special characters (at least 3 of 4 categories). |
| **Store passwords using reversible encryption** | **`Disabled`** | Prevents storing passwords in a recoverable format. |

#### Step 3: Configure Expiration Warning Prompt *(Recommended)*
To notify users in advance before their password expires on day 45, navigate to:

```text
Computer Configuration
 └── Policies
      └── Windows Settings
           └── Security Settings
                └── Local Policies
                     └── Security Options
```

| Policy Name | Recommended Value | Effect |
| :--- | :--- | :--- |
| **Interactive logon: Prompt user to change password before expiration** | **`7 days`** *(or `14 days`)* | Displays a sign-in reminder starting 7 days before the 45-day expiration deadline (default is 5 days). |

#### Step 4: Force Policy Refresh
On Domain Controllers and member machines, run:

```powershell
gpupdate /force
```

---

### Method B: Targeted 45-Day Policy via Fine-Grained Password Policy (FGPP)

Use **FGPP (Password Settings Objects — PSO)** if you want the 45-day expiration rule to apply only to specific AD security groups (e.g., `GRP-Admins` or `GRP-45Day-PasswordPolicy`) without altering the domain-wide policy.

#### Option 1: PowerShell (Recommended)
Run on a Domain Controller (or RSAT workstation) with Domain Admin privileges:

```powershell
New-ADFineGrainedPasswordPolicy `
    -Name "PSO-45Day-Password-Policy" `
    -Precedence 10 `
    -MaxPasswordAge "45.00:00:00" `
    -MinPasswordAge "1.00:00:00" `
    -PasswordHistoryCount 24 `
    -MinPasswordLength 14 `
    -ComplexityEnabled $true `
    -ReversibleEncryptionEnabled $false `
    -LockoutThreshold 5 `
    -LockoutDuration "00:30:00" `
    -LockoutObservationWindow "00:30:00"

# Apply the PSO to a target security group
Add-ADFineGrainedPasswordPolicySubject `
    -Identity "PSO-45Day-Password-Policy" `
    -Subjects "GRP-45Day-PasswordPolicy"
```

#### Option 2: Active Directory Administrative Center (`dsac.exe`)
1. Open **`dsac.exe`**.
2. Navigate to **`<Domain>` → `System` → `Password Settings Container`**.
3. Click **New → Password Settings**.
4. Set **Name** (`PSO-45Day-Password-Policy`), **Precedence** (`10`), and **User must change password after (days):** **`45`**.
5. Under **Directly Applies To**, add the target security group(s) or user(s) and click **OK**.

> **Operational Warning (Service Accounts):** Before rolling out a 45-day expiration policy domain-wide, audit all service accounts. Migrate eligible services to **Group Managed Service Accounts (gMSA)** so automated services do not fail on day 45.

---

## 3. Underlying Active Directory Attributes

Unlike standard Registry-backed GPOs, Domain Password Policies are stored directly on the **Domain root object** in Active Directory (and in `CN=Password Settings Container,CN=System` for FGPPs):

| Policy Setting | Domain Attribute (Default Policy) | FGPP Attribute (PSO) | Value for 45 Days |
| :--- | :--- | :--- | :--- |
| **Maximum password age** | `maxPwdAge` | `msDS-MaximumPasswordAge` | `-38880000000000` (100-ns intervals = 45 days) |
| **Minimum password age** | `minPwdAge` | `msDS-MinimumPasswordAge` | `-864000000000` (100-ns intervals = 1 day) |
| **Password history** | `pwdHistoryLength` | `msDS-PasswordHistoryLength` | `24` |
| **Minimum password length** | `minPwdLength` | `msDS-MinimumPasswordLength` | `14` |
| **Expiration warning** | Registry: `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon\PasswordExpiryWarning` (`REG_DWORD`) | — | `7` (days) |

---

## 4. Verification

### Option A: Automated Audit Script
Run the included verification script on a Domain Controller or RSAT workstation:

```powershell
.\scripts\Verify-PasswordExpirationPolicy.ps1
```

To also list accounts expiring within 14 days:
```powershell
.\scripts\Verify-PasswordExpirationPolicy.ps1 -ExpiringWithinDays 14
```

### Option B: Check Default Domain Password Policy (PowerShell)
```powershell
Get-ADDefaultDomainPasswordPolicy |
    Select-Object MaxPasswordAge, MinPasswordAge, PasswordHistoryCount, MinPasswordLength, ComplexityEnabled
```

Expected output:
```text
MaxPasswordAge       : 45.00:00:00
MinPasswordAge       : 1.00:00:00
PasswordHistoryCount : 24
MinPasswordLength    : 14
ComplexityEnabled    : True
```

### Option C: Quick Built-in Command (No RSAT Required)
```powershell
net accounts /domain
```
Verify that **`Maximum password age (days): 45`** is displayed.

### Option D: Verify Effective Policy for a Specific User (FGPP Check)
```powershell
Get-ADUserResultantPasswordPolicy -Identity "jdoe" |
    Select-Object Name, Precedence, MaxPasswordAge, MinPasswordLength
```

### Option E: Inspect Computed Password Expiry Dates
```powershell
Get-ADUser -Filter { Enabled -eq $true -and PasswordNeverExpires -eq $false } `
    -Properties PasswordLastSet, "msDS-UserPasswordExpiryTimeComputed" |
    Select-Object SamAccountName, PasswordLastSet, @{
        Name       = "ExpiryDate"
        Expression = { [datetime]::FromFileTime($_."msDS-UserPasswordExpiryTimeComputed") }
    } | Sort-Object ExpiryDate | Format-Table -AutoSize
```

---

## 5. References

- Microsoft Learn — [Maximum password age (Windows Security Policy)](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/security-policy-settings/maximum-password-age)
- Microsoft Learn — [AD DS Fine-Grained Password and Account Lockout Policy](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/get-started/adac/introduction-to-active-directory-administrative-center-enhancements--level-100-#fine_grained_pswd_policy_mgmt)
- CIS Benchmark for Microsoft Windows Server — *Account Policies / Password Policy*
- MITRE ATT&CK — [T1078: Valid Accounts](https://attack.mitre.org/techniques/T1078/)
