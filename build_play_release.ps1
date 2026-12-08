<#
.SYNOPSIS
    Builds the signed Google Play Store Android App Bundle (.aab) for Keto Planner.
.DESCRIPTION
    1. Verifies keystore.properties exists.
    2. Runs .\gradlew.bat bundlePlayRelease (flavor: play, applicationId: app.ketoplanner.mobile).
    3. Verifies the merged Play Release AndroidManifest contains ZERO REQUEST_INSTALL_PACKAGES permission.
    4. Copies the signed .aab to Desktop\Keto planner\KetoPlanner-PlayStore-v<Version>.aab.
#>
param (
    [switch]$BumpVersion,
    [string]$Version
)

$ErrorActionPreference = "Stop"

$RepoDir = "C:\Users\Casperikz\AndroidStudioProjects\KetoPlanner"
$BuildGradle = Join-Path $RepoDir "app\build.gradle.kts"
$KeystoreProps = Join-Path $RepoDir "keystore.properties"
$Gradlew = Join-Path $RepoDir "gradlew.bat"
$DesktopOutDir = "C:\Users\Casperikz\Desktop\Keto planner"

$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"

Write-Host "=================================================" -ForegroundColor Cyan
Write-Host "  Keto Planner — Google Play Release (.aab) Build" -ForegroundColor Cyan
Write-Host "=================================================" -ForegroundColor Cyan

if (-not (Test-Path $KeystoreProps)) {
    throw "Missing keystore.properties at $KeystoreProps. Cannot sign Play Store release bundle."
}

$gradleContent = Get-Content $BuildGradle -Raw
$currentCode = 1
$currentName = "1.0.0"
if ($gradleContent -match 'versionCode\s*=\s*(\d+)') { $currentCode = [int]$matches[1] }
if ($gradleContent -match 'versionName\s*=\s*"([^"]+)"') { $currentName = $matches[1] }

if ($BumpVersion -or $Version) {
    $newCode = $currentCode + 1
    if ($Version) {
        $newVersion = $Version.TrimStart('v')
    } else {
        $parts = $currentName.Split('.')
        if ($parts.Count -eq 3) {
            $newVersion = "$($parts[0]).$($parts[1]).$([int]$parts[2] + 1)"
        } else {
            $newVersion = "$currentName.1"
        }
    }
    Write-Host "-> Bumping version: v$currentName ($currentCode) -> v$newVersion ($newCode)" -ForegroundColor Yellow
    $gradleContent = $gradleContent -replace 'versionCode\s*=\s*\d+', "versionCode = $newCode"
    $gradleContent = $gradleContent -replace 'versionName\s*=\s*"[^"]+"', "versionName = `"$newVersion`""
    Set-Content -Path $BuildGradle -Value $gradleContent -NoNewline
    $currentName = $newVersion
    $currentCode = $newCode
} else {
    Write-Host "-> Building current version: v$currentName (versionCode $currentCode)" -ForegroundColor Green
}

Push-Location $RepoDir
try {
    & $Gradlew bundlePlayRelease
    if ($LASTEXITCODE -ne 0) {
        throw "Gradle bundlePlayRelease failed with exit code $LASTEXITCODE"
    }
} finally {
    Pop-Location
}

# Verify merged Play Release manifest compliance
$mergedManifest = Join-Path $RepoDir "app\build\intermediates\merged_manifest\playRelease\processPlayReleaseMainManifest\AndroidManifest.xml"
if (Test-Path $mergedManifest) {
    $manifestXml = Get-Content $mergedManifest -Raw
    if ($manifestXml -match "REQUEST_INSTALL_PACKAGES") {
        throw "COMPLIANCE ERROR: REQUEST_INSTALL_PACKAGES found in playRelease merged manifest!"
    }
    if ($manifestXml -notmatch 'package="app\.ketoassistant\.mobile"') {
        throw "COMPLIANCE ERROR: Expected package app.ketoassistant.mobile in playRelease merged manifest!"
    }
    Write-Host "-> Manifest compliance verified: package=app.ketoassistant.mobile, zero REQUEST_INSTALL_PACKAGES." -ForegroundColor Green
}

$builtAab = Join-Path $RepoDir "app\build\outputs\bundle\playRelease\app-play-release.aab"
if (-not (Test-Path $builtAab)) {
    # Fallback search in case AGP places bundle under play\release
    $found = Get-ChildItem -Path (Join-Path $RepoDir "app\build\outputs\bundle") -Filter "*play*release*.aab" -Recurse | Select-Object -First 1
    if ($found) {
        $builtAab = $found.FullName
    } else {
        throw "Built AAB not found under app\build\outputs\bundle"
    }
}

$destAab = Join-Path $DesktopOutDir "KetoAssistant-PlayStore-v$currentName.aab"
Copy-Item -Path $builtAab -Destination $destAab -Force

$sizeMb = [math]::Round((Get-Item $destAab).Length / 1MB, 2)
Write-Host ""
Write-Host "==========================================================" -ForegroundColor Green
Write-Host " SUCCESS! Signed Google Play Bundle is ready!" -ForegroundColor Green
Write-Host " File: $destAab ($sizeMb MB)" -ForegroundColor Green
Write-Host " Version: v$currentName (versionCode $currentCode)" -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Green
