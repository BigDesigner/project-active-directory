> 🌐 **Language / Dil:** **English** | [Türkçe](../gpo-tr/rdp-session-time-limits.md)

# GPO Guide: Remote Desktop (RDP) Session Time Limits

## 1. Security Rationale

When administrators or users close a Remote Desktop (`mstsc`) window using the **`X`** button instead of signing out (**Sign out**), Windows leaves the session in a **`Disconnected` (`Disc`)** state indefinitely by default.

This introduces three operational and security risks:
1. **Credential Exposure in Memory:** Privileged sessions (e.g., Domain Admins, Server Operators) remain loaded in `lsass.exe` memory for days or weeks, increasing the blast radius of credential dumping attacks (MITRE ATT&CK **T1003.001**).
2. **Continuous Privileged Logon Noise:** Background processes inside disconnected sessions (`explorer.exe`, sync clients, nested RDP clients) periodically refresh Kerberos tickets and GPO/SMB connections against Domain Controllers, generating noisy **Event ID 4672** (*Special privileges assigned to new logon*) alerts in SIEM platforms.
3. **Resource Exhaustion:** Orphaned desktop sessions consume server RAM and CPU unnecessarily.

Enforcing **RDP Session Time Limits** via Active Directory Group Policy ensures disconnected sessions are automatically logged off within a strict window (recommended: **60 minutes**).

---

## 2. Step-by-Step Group Policy Configuration (GPMC)

Perform the following steps on a Domain Controller or management workstation with **Group Policy Management Console (`gpmc.msc`)**:

### Step 1: Create and Link the GPO
1. Open **`gpmc.msc`**.
2. Navigate to the Organizational Unit (OU) containing your member servers (e.g., `OU=Servers,DC=corp,DC=example`).
   > **Best Practice:** Do **not** link aggressive session timeouts to the root domain (`Default Domain Policy`) without evaluating dedicated RDS/Terminal Server farms where users may intentionally keep long-running disconnected sessions. Target a dedicated **Servers OU** first.
3. Right-click the target OU → **Create a GPO in this domain, and Link it here...**
4. Name the GPO clearly, for example: `SEC-SRV-RDP-Session-Timeouts`.
5. Right-click the new GPO → **Edit...**

### Step 2: Configure Session Time Limits
Navigate to:

```text
Computer Configuration
 └── Policies
      └── Administrative Templates
           └── Windows Components
                └── Remote Desktop Services
                     └── Remote Desktop Session Host
                          └── Session Time Limits
```

Configure the following policies:

| Policy Name | Recommended State | Recommended Value | Effect |
| :--- | :--- | :--- | :--- |
| **Set time limit for disconnected sessions** | **Enabled** | **`1 hour`** (60 min) | Automatically terminates (`logoff`) any session left in `Disconnected` state after 60 minutes. |
| **End session when time limits are reached** | **Enabled** | *(Enabled)* | Ensures the session is fully **logged off** (clearing memory/tokens) rather than merely disconnected when a limit is reached. |
| **Set time limit for active but idle Remote Desktop Services sessions** *(Optional)* | **Enabled** | **`2 hours`** | Moves unattended, idle RDP sessions to `Disconnected` after 2 hours (and logs them off 1 hour later). |

### Step 3: Apply Policy to Target Servers
Policies refresh automatically every ~90 minutes (plus random offset). To apply immediately on a target server, open an elevated PowerShell/CMD prompt and run:

```powershell
gpupdate /force
```

> **Note:** Existing sessions that were *already* disconnected prior to policy application may require a one-time manual `logoff <SessionID>` after inspecting `query user`.

---

## 3. Underlying Registry Keys

When the GPO is successfully applied, Windows writes the following policy values under:

`HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services`

| Registry Value | Type | Value (Hex / Dec) | Meaning |
| :--- | :--- | :--- | :--- |
| `MaxDisconnectionTime` | `REG_DWORD` | `3600000` (ms) | 60 minutes (`60 * 60 * 1000`) |
| `fResetBroken` | `REG_DWORD` | `1` | End (log off) session when time limit is reached |
| `MaxIdleTime` | `REG_DWORD` | `7200000` (ms) | *(Optional)* 2 hours idle timeout (`120 * 60 * 1000`) |

---

## 4. Verification

### Option A: Automated Audit Script
Run the included verification script on any target server:

```powershell
.\scripts\Verify-RdpSessionPolicy.ps1
```

### Option B: Manual PowerShell Check
```powershell
Get-ItemProperty "HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services" |
    Select-Object MaxDisconnectionTime, MaxIdleTime, fResetBroken
```

Expected output for a 60-minute disconnected timeout:
```text
MaxDisconnectionTime MaxIdleTime fResetBroken
-------------------- ----------- ------------
             3600000                        1
```

To confirm which GPO applied the setting:
```powershell
gpresult /r /scope computer
```

---

## 5. References

- Microsoft Learn — [Session Time Limits Group Policy Settings](https://learn.microsoft.com/en-us/windows-server/remote/remote-desktop-services/rds-roles)
- CIS Benchmark for Microsoft Windows Server — *Remote Desktop Session Host / Session Time Limits*
- MITRE ATT&CK — [T1003.001: OS Credential Dumping: LSASS Memory](https://attack.mitre.org/techniques/T1003/001/)
