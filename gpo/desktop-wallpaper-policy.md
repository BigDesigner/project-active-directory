> 🌐 **Language / Dil:** **English** | [Türkçe](../gpo-tr/desktop-wallpaper-policy.md)

# GPO Guide: Corporate Desktop Wallpaper Policy

## 1. Operational & Security Rationale

Deploying a standardized **Desktop Wallpaper** across all domain-joined Windows clients ensures consistent corporate branding, provides visual environment awareness (e.g., distinguishing production workstations, kiosk machines, or corporate-managed devices), and can display IT support or acceptable-use notices directly on the desktop.

Key architectural considerations:
1. **Offline & Remote Laptop Reliability:** Pointing the wallpaper GPO directly to a network share (`\\domain\NETLOGON\wallpaper.jpg`) causes a **black background** when laptops sign in off-network before VPN connects. The recommended enterprise pattern is to **stage the image locally** via **Group Policy Preferences (Files)** and reference the local path in the policy.
2. **Aspect Ratio Consistency:** Modern fleets mix 16:9, 16:10, and ultrawide monitors. Using the **`Fill`** style prevents stretching or letterboxing across different resolutions.
3. **Preventing User Override:** Pairing the wallpaper policy with **Prevent changing desktop background** ensures consistent compliance across all endpoints.

---

## 2. Step-by-Step Group Policy Configuration (GPMC)

Perform the following steps on a Domain Controller or management workstation with **Group Policy Management Console (`gpmc.msc`)**:

### Step 1: Host the Wallpaper Image in NETLOGON / SYSVOL
1. Prepare a high-resolution **`.jpg`** image (recommended: `1920x1080` or `3840x2160`, `< 2 MB`).
   > **Tip:** Prefer **`.jpg`** over `.png` for maximum compatibility across all Windows 10/11 builds and GPO wallpaper caching.
2. Copy the image to your domain's `NETLOGON` share so it replicates automatically across all Domain Controllers:
   `\\<your-domain>\NETLOGON\Wallpapers\corporate-wallpaper.jpg`
   *(Read access is granted to `Authenticated Users` by default.)*

### Step 2: Create and Link the GPO
1. Open **`gpmc.msc`**.
2. Right-click the target **Users OU** (or Domain root if applying to all domain users) → **Create a GPO in this domain, and Link it here...**
3. Name the GPO clearly, for example: `USR-CLI-Corporate-Desktop-Wallpaper`.
4. Right-click the new GPO → **Edit...**

> **Targeting Workstations Only (Excluding Servers):** Because `Desktop Wallpaper` is a **User Configuration** setting, if you want it applied only when users log on to **client workstations** (and not servers), link the GPO to your **Workstations OU** and enable **Configure user Group Policy loopback processing mode** (`Merge`) under:
> `Computer Configuration → Policies → Administrative Templates → System → Group Policy`.

### Step 3: Stage the Wallpaper Locally via GPP Files *(Recommended)*
To ensure remote/offline laptops never show a black screen, copy the file locally:

```text
Computer Configuration
 └── Preferences
      └── Windows Settings
           └── Files
```

1. Right-click **Files** → **New → File**.
2. Configure the following fields:
   - **Action:** `Update` (or `Replace` when updating the image)
   - **Source file(s):** `\\<your-domain>\NETLOGON\Wallpapers\corporate-wallpaper.jpg`
   - **Destination File:** `C:\ProgramData\Corporate\wallpaper.jpg`

### Step 4: Configure the Desktop Wallpaper Policy
Navigate to:

```text
User Configuration
 └── Policies
      └── Administrative Templates
           └── Desktop
                └── Desktop
```

Configure **Desktop Wallpaper**:

| Setting | Recommended Value | Effect |
| :--- | :--- | :--- |
| **Desktop Wallpaper** | **Enabled** | Enforces the specified desktop background image. |
| **Wallpaper Name** | `C:\ProgramData\Corporate\wallpaper.jpg` | Local path staged in Step 3 *(or UNC path `\\<domain>\NETLOGON\Wallpapers\corporate-wallpaper.jpg` for always-on LAN desktops)*. |
| **Wallpaper Style** | **`Fill`** | Scales the image cleanly to fill any monitor aspect ratio without distortion. |

### Step 5: Prevent Users from Changing the Wallpaper *(Optional)*
Navigate to:

```text
User Configuration
 └── Policies
      └── Administrative Templates
           └── Control Panel
                └── Personalization
```

| Policy Name | Recommended State | Effect |
| :--- | :--- | :--- |
| **Prevent changing desktop background** | **Enabled** | Locks the Windows Personalization background selector so users cannot change the wallpaper. |

### Step 6: Apply Policy on Target Clients
On a client machine, run:

```powershell
gpupdate /force
```

> **Note:** Desktop wallpaper GPO changes take effect on the next **Sign out / Sign in** (or after restarting `explorer.exe`).

---

## 3. Underlying Registry Keys

When the GPO is applied to a user session, Windows writes the following values under the user's hive (`HKCU`):

### Wallpaper Policy (`HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System`)
| Registry Value | Type | Value | Meaning |
| :--- | :--- | :--- | :--- |
| `Wallpaper` | `REG_SZ` | `C:\ProgramData\Corporate\wallpaper.jpg` | Full path to the enforced wallpaper image |
| `WallpaperStyle` | `REG_SZ` | `10` | `10` = Fill, `6` = Fit, `2` = Stretch, `0` = Center, `22` = Span |

### Prevent Changing Background (`HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\ActiveDesktop`)
| Registry Value | Type | Value | Meaning |
| :--- | :--- | :--- | :--- |
| `NoChangingWallPaper` | `REG_DWORD` | `1` | Blocks users from modifying the desktop background |

---

## 4. Verification

### Option A: Automated Audit Script
Run the included verification script on any client machine (under the target user session):

```powershell
.\scripts\Verify-DesktopWallpaperPolicy.ps1
```

### Option B: Manual PowerShell Check
```powershell
Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System" -ErrorAction SilentlyContinue |
    Select-Object Wallpaper, WallpaperStyle

Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\ActiveDesktop" -ErrorAction SilentlyContinue |
    Select-Object NoChangingWallPaper
```

Expected output:
```text
Wallpaper                               WallpaperStyle
---------                               --------------
C:\ProgramData\Corporate\wallpaper.jpg  10

NoChangingWallPaper
-------------------
                  1
```

To confirm which GPO applied the setting for the logged-on user:
```powershell
gpresult /r /scope user
```

---

## 5. References

- Microsoft Learn — [Desktop Wallpaper Group Policy Setting](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-personalization)
- Microsoft Learn — [Group Policy Loopback Processing Mode](https://learn.microsoft.com/en-us/troubleshoot/windows-server/group-policy/loopback-processing-of-group-policy)
- Microsoft Learn — [Configure a File Item (Group Policy Preferences)](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/dn789186(v=ws.11))
