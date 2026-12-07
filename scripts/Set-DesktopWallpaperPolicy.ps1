<#
.SYNOPSIS
    Configures local Windows Desktop Wallpaper policy keys for the current user session.

.DESCRIPTION
    Applies the same policy registry keys managed by Active Directory GPO under:
    - HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System (Wallpaper, WallpaperStyle)
    - HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\ActiveDesktop (NoChangingWallPaper)

    Optionally stages (copies) the wallpaper image from a UNC/source path to a local folder
    (e.g., C:\ProgramData\Corporate\wallpaper.jpg) for offline laptop reliability.
    Note: Domain GPOs will overwrite these local policy keys upon gpupdate.

.PARAMETER SourcePath
    Path to the wallpaper image (.jpg or .bmp). Can be a local path or UNC share (e.g., \\domain\NETLOGON\Wallpapers\corporate-wallpaper.jpg).

.PARAMETER LocalDestination
    Optional local path to copy the wallpaper to before applying. Default: C:\ProgramData\Corporate\wallpaper.jpg.
    Pass an empty string to reference SourcePath directly without copying.

.PARAMETER Style
    Wallpaper display style: Fill (10), Fit (6), Stretch (2), Center (0), or Span (22). Default: Fill.

.PARAMETER PreventChange
    When specified, sets NoChangingWallPaper = 1 to prevent the user from changing the desktop background.

.EXAMPLE
    .\Set-DesktopWallpaperPolicy.ps1 -SourcePath "\\corp.example\NETLOGON\Wallpapers\corporate-wallpaper.jpg" -PreventChange -WhatIf

.EXAMPLE
    .\Set-DesktopWallpaperPolicy.ps1 -SourcePath "C:\Temp\corporate-wallpaper.jpg" -Style Fill -PreventChange
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Mandatory = $true)]
    [string]$SourcePath,

    [Parameter(Mandatory = $false)]
    [string]$LocalDestination = "C:\ProgramData\Corporate\wallpaper.jpg",

    [Parameter(Mandatory = $false)]
    [ValidateSet("Fill", "Fit", "Stretch", "Center", "Span")]
    [string]$Style = "Fill",

    [Parameter(Mandatory = $false)]
    [switch]$PreventChange
)

$styleMap = @{
    "Center"  = "0"
    "Stretch" = "2"
    "Fit"     = "6"
    "Fill"    = "10"
    "Span"    = "22"
}

if (-not (Test-Path -Path $SourcePath -PathType Leaf)) {
    Write-Error "Wallpaper source file not found: $SourcePath"
    exit 1
}

$targetWallpaperPath = $SourcePath

if (-not [string]::IsNullOrWhiteSpace($LocalDestination)) {
    $destDir = Split-Path -Path $LocalDestination -Parent
    if ($PSCmdlet.ShouldProcess($LocalDestination, "Stage wallpaper image locally from '$SourcePath'")) {
        if (-not (Test-Path -Path $destDir)) {
            New-Item -Path $destDir -ItemType Directory -Force | Out-Null
        }
        Copy-Item -Path $SourcePath -Destination $LocalDestination -Force
    }
    $targetWallpaperPath = $LocalDestination
}

$systemPolicyPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System"
$activeDesktopPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\ActiveDesktop"

if ($PSCmdlet.ShouldProcess($systemPolicyPath, "Set Desktop Wallpaper policy to '$targetWallpaperPath' (Style: $Style)")) {
    if (-not (Test-Path -Path $systemPolicyPath)) {
        New-Item -Path $systemPolicyPath -Force | Out-Null
    }

    Set-ItemProperty -Path $systemPolicyPath -Name "Wallpaper" -Type String -Value $targetWallpaperPath
    Set-ItemProperty -Path $systemPolicyPath -Name "WallpaperStyle" -Type String -Value $styleMap[$Style]

    if ($PreventChange) {
        if (-not (Test-Path -Path $activeDesktopPath)) {
            New-Item -Path $activeDesktopPath -Force | Out-Null
        }
        Set-ItemProperty -Path $activeDesktopPath -Name "NoChangingWallPaper" -Type DWord -Value 1
    }

    # Notify Windows shell to refresh user parameters
    Start-Process -FilePath "RUNDLL32.EXE" -ArgumentList "user32.dll,UpdatePerUserSystemParameters ,1 ,True" -NoNewWindow -Wait

    Write-Host "[+] Desktop Wallpaper policy applied successfully:" -ForegroundColor Green
    Get-ItemProperty -Path $systemPolicyPath | Select-Object Wallpaper, WallpaperStyle | Format-List
    if ($PreventChange) {
        Write-Host "[+] Prevent changing desktop background: Enabled (NoChangingWallPaper = 1)" -ForegroundColor Green
    }
    Write-Host "Note: A sign-out/sign-in may be required for Explorer to fully reflect policy-enforced wallpaper changes." -ForegroundColor DarkGray
}
