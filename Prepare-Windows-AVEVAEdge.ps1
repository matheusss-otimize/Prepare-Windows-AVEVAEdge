# Prepare-Windows-AVEVAEdge.ps1
# Enables Windows features required for an AVEVA Edge environment with IIS.
# Run this script as Administrator.

param(
    [string]$NetFx3Source = "",
    [switch]$InstallVCRedist,
    [switch]$CreateFirewallRules
)

# ==============================
# Administrator validation
# ==============================

$IsAdmin = ([Security.Principal.WindowsPrincipal] `
    [Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $IsAdmin) {
    Write-Host "ERROR: Run this script as Administrator." -ForegroundColor Red
    pause
    exit 1
}

# ==============================
# Log preparation
# ==============================

$SetupPath = "C:\Setup_AVEVA_Edge"

if (-not (Test-Path $SetupPath)) {
    New-Item -ItemType Directory -Path $SetupPath -Force | Out-Null
}

$LogFile = Join-Path $SetupPath "install_windows_features.log"

Start-Transcript -Path $LogFile -Append

Write-Host ""
Write-Host "Starting Windows setup for AVEVA Edge..." -ForegroundColor Cyan
Write-Host "Log file: $LogFile"
Write-Host ""

# ==============================
# Windows feature list
# ==============================

$Features = @(
    # .NET Framework 3.5
    "NetFx3",

    # IIS Core
    "IIS-WebServerRole",
    "IIS-WebServer",

    # Common HTTP Features
    "IIS-CommonHttpFeatures",
    "IIS-DefaultDocument",
    "IIS-DirectoryBrowsing",
    "IIS-HttpErrors",
    "IIS-StaticContent",

    # Health and Diagnostics
    "IIS-HealthAndDiagnostics",
    "IIS-HttpLogging",

    # Performance
    "IIS-Performance",
    "IIS-HttpCompressionStatic",

    # Security
    "IIS-Security",
    "IIS-RequestFiltering",

    # Application Development
    "IIS-ApplicationDevelopment",
    "IIS-ASP",
    "IIS-ASPNET45",
    "IIS-NetFxExtensibility45",
    "IIS-ISAPIExtensions",
    "IIS-ISAPIFilter",
    "IIS-CGI",

    # IIS Management Console
    "IIS-ManagementConsole"
)

# ==============================
# Safe feature enable function
# ==============================

function Enable-WindowsFeatureSafe {
    param(
        [string]$FeatureName
    )

    $Feature = Get-WindowsOptionalFeature -Online -FeatureName $FeatureName -ErrorAction SilentlyContinue

    if ($null -eq $Feature) {
        Write-Warning "Feature not found in this Windows edition: $FeatureName"
        return
    }

    if ($Feature.State -eq "Enabled") {
        Write-Host "Already enabled: $FeatureName" -ForegroundColor Green
        return
    }

    Write-Host "Enabling: $FeatureName" -ForegroundColor Yellow

    try {
        if ($FeatureName -eq "NetFx3" -and $NetFx3Source -ne "") {
            Enable-WindowsOptionalFeature `
                -Online `
                -FeatureName $FeatureName `
                -All `
                -Source $NetFx3Source `
                -LimitAccess `
                -NoRestart `
                -ErrorAction Stop | Out-Null
        }
        else {
            Enable-WindowsOptionalFeature `
                -Online `
                -FeatureName $FeatureName `
                -All `
                -NoRestart `
                -ErrorAction Stop | Out-Null
        }

        Write-Host "OK: $FeatureName" -ForegroundColor Green
    }
    catch {
        Write-Host "FAILED to enable: $FeatureName" -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
    }
}

# ==============================
# Enable Windows features
# ==============================

foreach ($Feature in $Features) {
    Enable-WindowsFeatureSafe -FeatureName $Feature
}

# ==============================
# Optional Visual C++ Redistributable installation
# ==============================

if ($InstallVCRedist) {
    Write-Host ""
    Write-Host "Installing Visual C++ Redistributables using winget..." -ForegroundColor Cyan

    $Winget = Get-Command winget -ErrorAction SilentlyContinue

    if ($null -eq $Winget) {
        Write-Warning "winget was not found. Install the Visual C++ Redistributables manually."
    }
    else {
        winget install Microsoft.VCRedist.2015+.x86 --accept-package-agreements --accept-source-agreements
        winget install Microsoft.VCRedist.2015+.x64 --accept-package-agreements --accept-source-agreements
    }
}

# ==============================
# Optional firewall rules
# ==============================

if ($CreateFirewallRules) {
    Write-Host ""
    Write-Host "Creating IIS HTTP/HTTPS firewall rules for the Private profile..." -ForegroundColor Cyan

    if (-not (Get-NetFirewallRule -DisplayName "AVEVA Edge / IIS HTTP - Private" -ErrorAction SilentlyContinue)) {
        New-NetFirewallRule `
            -DisplayName "AVEVA Edge / IIS HTTP - Private" `
            -Direction Inbound `
            -Protocol TCP `
            -LocalPort 80 `
            -Action Allow `
            -Profile Private | Out-Null
    }

    if (-not (Get-NetFirewallRule -DisplayName "AVEVA Edge / IIS HTTPS - Private" -ErrorAction SilentlyContinue)) {
        New-NetFirewallRule `
            -DisplayName "AVEVA Edge / IIS HTTPS - Private" `
            -Direction Inbound `
            -Protocol TCP `
            -LocalPort 443 `
            -Action Allow `
            -Profile Private | Out-Null
    }

    Write-Host "Firewall rules created or already present." -ForegroundColor Green
}

# ==============================
# Validation
# ==============================

Write-Host ""
Write-Host "Validating IIS..." -ForegroundColor Cyan

$W3SVC = Get-Service W3SVC -ErrorAction SilentlyContinue

if ($null -eq $W3SVC) {
    Write-Warning "W3SVC service was not found. Check the IIS installation."
}
else {
    Write-Host "IIS service found: $($W3SVC.Status)" -ForegroundColor Green

    if ($W3SVC.Status -ne "Running") {
        Write-Host "Starting IIS service..." -ForegroundColor Yellow
        Start-Service W3SVC
    }
}

Write-Host ""
Write-Host "Testing local port 80..." -ForegroundColor Cyan
Test-NetConnection localhost -Port 80

Write-Host ""
Write-Host "Enabled IIS features:" -ForegroundColor Cyan

Get-WindowsOptionalFeature -Online |
    Where-Object {
        $_.FeatureName -like "IIS*" -and $_.State -eq "Enabled"
    } |
    Select-Object FeatureName, State |
    Format-Table -AutoSize

Write-Host ""
Write-Host "Checking .NET Framework 4.x..." -ForegroundColor Cyan

$DotNet4 = Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full" -ErrorAction SilentlyContinue

if ($null -ne $DotNet4) {
    $DotNet4 | Select-Object Release, Version | Format-List
}
else {
    Write-Warning ".NET Framework 4.x was not found."
}

Write-Host ""
Write-Host "Windows setup completed." -ForegroundColor Green
Write-Host "Restart Windows before installing AVEVA Edge." -ForegroundColor Yellow

Stop-Transcript

$Restart = Read-Host "Do you want to restart now? [Y/N]"

if ($Restart -eq "Y" -or $Restart -eq "y") {
    Restart-Computer
}