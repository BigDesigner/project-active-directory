<#
.SYNOPSIS
    Audits applied Desktop Wallpaper GPO registry settings and verifies image file accessibility.

.DESCRIPTION
    Read-only verification script that inspects:
    1. HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System (Wallpaper, WallpaperStyle)
    2. HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\ActiveDesktop (NoChangingWallPaper)
    3. HKCU:\Control Panel\Desktop (current active WallPaper path)
    4. Whether the configured policy wallpaper file exists and is readable from this session.

.EXAMPLE
    .\Verify-DesktopWallpaperPolicy.ps1
#>

[CmdletBinding()]
param()

$styleNames = @{
    "0"  = "Center (0)"
    "2"  = "Stretch (2)"
    "6"  = "Fit (6)"
    "10" = "Fill (10)"
    "22" = "Span (22)"
}

$systemPolicyPath  = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System"
$activeDesktopPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\ActiveDesktop"
$desktopPath       = "HKCU:\Control Panel\Desktop"

Write-Host "=== 1. Desktop Wallpaper Policy Registry Check ===" -ForegroundColor Cyan
$policyWallpaper = $null
$policyStyle     = $null

if (Test-Path -Path $systemPolicyPath) {
    $sysProps = Get-ItemProperty -Path $systemPolicyPath -ErrorAction SilentlyContinue
    $policyWallpaper = $sysProps.Wallpaper
    $policyStyle     = $sysProps.WallpaperStyle
}

$noChange = $null
if (Test-Path -Path $activeDesktopPath) {
    $adProps  = Get-ItemProperty -Path $activeDesktopPath -ErrorAction SilentlyContinue
    $noChange = $adProps.NoChangingWallPaper
}

$activeWallpaper = (Get-ItemProperty -Path $desktopPath -ErrorAction SilentlyContinue).WallPaper

[PSCustomObject]@{
    PolicyWallpaper      = if ($policyWallpaper) { $policyWallpaper } else { "Not Set (No GPO Applied)" }
    PolicyWallpaperStyle = if ($policyStyle -and $styleNames.ContainsKey([string]$policyStyle)) { $styleNames[[string]$policyStyle] } elseif ($policyStyle) { $policyStyle } else { "Not Set" }
    PreventUserChange    = if ($noChange -eq 1) { "Enabled (1)" } else { "Not Enabled ($noChange)" }
    ActiveDesktopPath    = if ($activeWallpaper) { $activeWallpaper } else { "(None / Solid Color)" }
} | Format-List

Write-Host "=== 2. Wallpaper File Accessibility Check ===" -ForegroundColor Cyan
if (-not [string]::IsNullOrWhiteSpace($policyWallpaper)) {
    if (Test-Path -Path $policyWallpaper -PathType Leaf) {
        $fileInfo = Get-Item -Path $policyWallpaper
        Write-Host "[+] Wallpaper file is accessible: $($fileInfo.FullName) ($([math]::Round($fileInfo.Length / 1KB, 1)) KB)" -ForegroundColor Green
    } else {
        Write-Warning "Policy wallpaper file is NOT accessible from this session: $policyWallpaper (This may cause a black desktop background)."
    }
} else {
    Write-Warning "No GPO wallpaper path is configured under $systemPolicyPath."
}
