> 🌐 **Language / Dil:** **English** | [Türkçe](README.tr.md)

# PowerShell Scripts

Language-independent PowerShell scripts for applying and auditing the Active Directory GPO hardening baselines in this repository.

## Script Inventory

| Script | Type | Prerequisites | Purpose |
| :--- | :--- | :--- | :--- |
| [Set-RdpSessionTimeout.ps1](Set-RdpSessionTimeout.ps1) | Apply | Local Administrator | Configures local Terminal Services (`HKLM`) registry keys for disconnected (default 60 min) and optional idle RDP session timeouts. Useful for standalone servers or pre-GPO testing. |
| [Verify-RdpSessionPolicy.ps1](Verify-RdpSessionPolicy.ps1) | Audit (Read-only) | Standard / Admin | Inspects applied Terminal Services timeout registry keys and lists current active/disconnected user sessions via `query user`. |
| [Set-PasswordExpirationPolicy.ps1](Set-PasswordExpirationPolicy.ps1) | Apply | Domain Admin + RSAT (`ActiveDirectory` module) | Configures a 45-day password expiration policy either domain-wide (`-Scope Domain`) or for a specific security group via Fine-Grained Password Policy (`-Scope FGPP`). Supports `-WhatIf`. |
| [Verify-PasswordExpirationPolicy.ps1](Verify-PasswordExpirationPolicy.ps1) | Audit (Read-only) | RSAT (`ActiveDirectory` module) or `net accounts` fallback | Audits the Default Domain Password Policy, lists any FGPPs (PSOs), flags enabled accounts with `PasswordNeverExpires`, and lists accounts expiring soon. |
| [Set-DesktopWallpaperPolicy.ps1](Set-DesktopWallpaperPolicy.ps1) | Apply | Standard User (or Admin if writing to `C:\ProgramData`) | Optionally stages a corporate wallpaper locally and configures `HKCU` Desktop Wallpaper policy keys (`Wallpaper`, `WallpaperStyle`, `NoChangingWallPaper`). Supports `-WhatIf`. |
| [Verify-DesktopWallpaperPolicy.ps1](Verify-DesktopWallpaperPolicy.ps1) | Audit (Read-only) | Standard User | Inspects `HKCU` Desktop Wallpaper GPO registry keys and verifies that the configured image file is accessible from the current session. |

---

## Usage Examples

### 1. RDP Session Time Limits
```powershell
# Preview changes without modifying the registry
.\Set-RdpSessionTimeout.ps1 -DisconnectedMinutes 60 -IdleMinutes 120 -WhatIf

# Apply 60-minute disconnected timeout
.\Set-RdpSessionTimeout.ps1 -DisconnectedMinutes 60

# Audit applied policy and current sessions
.\Verify-RdpSessionPolicy.ps1
```

### 2. 45-Day Password Expiration Policy
```powershell
# Preview domain-wide 45-day policy change
.\Set-PasswordExpirationPolicy.ps1 -Scope Domain -MaxPasswordAgeDays 45 -WhatIf

# Apply domain-wide 45-day policy
.\Set-PasswordExpirationPolicy.ps1 -Scope Domain -MaxPasswordAgeDays 45

# Apply 45-day policy only to a specific AD security group (FGPP / PSO)
.\Set-PasswordExpirationPolicy.ps1 -Scope FGPP -PolicyName "PSO-45Day-Password-Policy" -TargetGroup "GRP-45Day-PasswordPolicy"

# Audit policies, non-expiring accounts, and passwords expiring within 14 days
.\Verify-PasswordExpirationPolicy.ps1 -ExpiringWithinDays 14
```

### 3. Corporate Desktop Wallpaper Policy
```powershell
# Preview staging and policy changes
.\Set-DesktopWallpaperPolicy.ps1 -SourcePath "\\corp.example\NETLOGON\Wallpapers\corporate-wallpaper.jpg" -PreventChange -WhatIf

# Stage locally to C:\ProgramData\Corporate\wallpaper.jpg, apply Fill style, and lock user changes
.\Set-DesktopWallpaperPolicy.ps1 -SourcePath "\\corp.example\NETLOGON\Wallpapers\corporate-wallpaper.jpg" -Style Fill -PreventChange

# Audit applied wallpaper GPO keys and verify file accessibility
.\Verify-DesktopWallpaperPolicy.ps1
```

---

## Safety Notes

- All **Apply** scripts support PowerShell's `-WhatIf` parameter so you can preview changes before committing them.
- All **Audit** (`Verify-*`) scripts are strictly **read-only** and make no system or Active Directory modifications.
- Scripts use language-neutral Windows Registry paths, `.NET` roles, and Active Directory cmdlets, so they run identically on English, Turkish, or other localized Windows Server installations.
