> 🌐 **Language / Dil:** **English** | [Türkçe](README.tr.md)

# Active Directory Security & Group Policy Hardening

Universal, vendor-neutral **Active Directory (AD) Group Policy (GPO)** hardening guides, operational runbooks, and PowerShell verification scripts designed for enterprise Windows Server environments.

## Why This Repository Exists

Default Windows Server configurations often leave critical security gaps—such as Remote Desktop (RDP) sessions staying disconnected (`Disc`) indefinitely, keeping privileged Kerberos TGT and NTLM credentials resident in `lsass.exe` memory for days or weeks. This repository provides clean, reproducible, least-privilege GPO baselines and verification scripts that can be deployed in any Active Directory domain.

## Contents

| Category | Document / Script | Purpose |
| :--- | :--- | :--- |
| **GPO Guide (EN)** | [gpo/rdp-session-time-limits.md](gpo/rdp-session-time-limits.md) | Enforce automatic logoff for disconnected and idle RDP sessions via Active Directory GPO |
| **GPO Guide (TR)** | [gpo-tr/rdp-session-time-limits.md](gpo-tr/rdp-session-time-limits.md) | Turkish translation of the RDP Session Time Limits GPO guide |
| **GPO Guide (EN)** | [gpo/password-expiration-policy.md](gpo/password-expiration-policy.md) | Enforce 45-day automatic password rotation via Default Domain Policy or Fine-Grained Password Policy (FGPP) |
| **GPO Guide (TR)** | [gpo-tr/password-expiration-policy.md](gpo-tr/password-expiration-policy.md) | Turkish translation of the 45-day Password Expiration Policy guide |
| **GPO Guide (EN)** | [gpo/desktop-wallpaper-policy.md](gpo/desktop-wallpaper-policy.md) | Enforce a unified corporate desktop wallpaper across all domain Windows clients (with offline-safe local staging) |
| **GPO Guide (TR)** | [gpo-tr/desktop-wallpaper-policy.md](gpo-tr/desktop-wallpaper-policy.md) | Turkish translation of the Corporate Desktop Wallpaper Policy guide |
| **Scripts Docs (EN / TR)** | [scripts/README.md](scripts/README.md) · [scripts/README.tr.md](scripts/README.tr.md) | Overview, prerequisites, and usage examples for all PowerShell scripts |
| **PowerShell (Apply)** | [scripts/Set-RdpSessionTimeout.ps1](scripts/Set-RdpSessionTimeout.ps1) | Local/standalone fallback script to configure Terminal Services timeout policy keys |
| **PowerShell (Audit)** | [scripts/Verify-RdpSessionPolicy.ps1](scripts/Verify-RdpSessionPolicy.ps1) | Read-only audit script to verify applied GPO registry values and detect stale disconnected sessions |
| **PowerShell (Apply)** | [scripts/Set-PasswordExpirationPolicy.ps1](scripts/Set-PasswordExpirationPolicy.ps1) | Apply 45-day password expiration policy domain-wide or via Fine-Grained Password Policy (FGPP) |
| **PowerShell (Audit)** | [scripts/Verify-PasswordExpirationPolicy.ps1](scripts/Verify-PasswordExpirationPolicy.ps1) | Read-only audit script to verify domain/FGPP password policies, `PasswordNeverExpires` accounts, and expiring users |
| **PowerShell (Apply)** | [scripts/Set-DesktopWallpaperPolicy.ps1](scripts/Set-DesktopWallpaperPolicy.ps1) | Local/standalone script to stage a corporate wallpaper and configure Desktop Wallpaper policy keys |
| **PowerShell (Audit)** | [scripts/Verify-DesktopWallpaperPolicy.ps1](scripts/Verify-DesktopWallpaperPolicy.ps1) | Read-only audit script to verify Desktop Wallpaper GPO registry keys and image file accessibility |

## Quick Start

1. Read the step-by-step GPO guide: [gpo/rdp-session-time-limits.md](gpo/rdp-session-time-limits.md)
2. Create and link the GPO to your target **Servers OU** (excluding dedicated multi-user RDS/VDI farms if different SLAs apply).
3. Force policy refresh on target servers:
   ```powershell
   gpupdate /force
   ```
4. Verify policy enforcement:
   ```powershell
   .\scripts\Verify-RdpSessionPolicy.ps1
   ```

## License

MIT License — see [LICENSE](LICENSE) for details.
