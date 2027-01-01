# SPDX-License-Identifier: LicenseRef-MITNC-1.1
#
# Build and install shunt.exe and shunt-cli.exe on Windows (requires H compiler hlc v0.5.0+).
#
# Remote usage (PowerShell):
#   irm https://raw.githubusercontent.com/buntatoes/shunt/main/scripts/install.ps1 | iex
#
# Local checkout usage:
#   .\scripts\install.ps1 -Local [-Prefix DIR] [-SkipTest] [-NoPathUpdate]

param(
    [string]$Prefix = $(if ($env:SHUNT_PREFIX) { $env:SHUNT_PREFIX } else { Join-Path $env:LOCALAPPDATA "Programs\shunt" }),
    [string]$Ref = $(if ($env:SHUNT_REF) { $env:SHUNT_REF } else { "main" }),
    [string]$ArchiveUrl = $(if ($env:SHUNT_ARCHIVE) { $env:SHUNT_ARCHIVE } else { "" }),
    [string]$HllibsTag = $(if ($env:HLLIBS_TAG) { $env:HLLIBS_TAG } else { "v0.5.0" }),
    [string]$HllibsDir = $(if ($env:HLLIBS_DIR) { $env:HLLIBS_DIR } else { "" }),
    [string]$Hlc = "hlc",
    [switch]$Local,
    [switch]$SkipTest,
    [switch]$NoPathUpdate
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

function Resolve-HlcPath([string]$Candidate) {
    $cmd = Get-Command $Candidate -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $fallbacks = @(
        (Join-Path $env:LOCALAPPDATA "Programs\h\bin\hlc.exe"),
        (Join-Path $env:USERPROFILE ".local\bin\hlc.exe")
    )
    foreach ($fb in $fallbacks) {
        if ($fb -and (Test-Path $fb)) { return $fb }
    }
    throw "H compiler 'hlc' not found in PATH. Install H first: irm https://h-lang.dev/install.ps1 | iex"
}

$HlcBin = Resolve-HlcPath $Hlc

if ([string]::IsNullOrWhiteSpace($ArchiveUrl)) {
    if ($Ref -match "^v[0-9]") {
        $ArchiveUrl = "https://github.com/buntatoes/shunt/archive/refs/tags/$Ref.zip"
    } else {
        $ArchiveUrl = "https://github.com/buntatoes/shunt/archive/refs/heads/$Ref.zip"
    }
}

$TempDir = $null
try {
    $TempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("shunt-install-" + [System.Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path $TempDir | Out-Null

    if ($Local -and $PSScriptRoot) {
        $OrigSrc = Split-Path -Parent $PSScriptRoot
        $OrigParent = Split-Path -Parent $OrigSrc
        $SiblingHl = Join-Path $OrigParent "hllibs"
        if ([string]::IsNullOrWhiteSpace($HllibsDir) -and (Test-Path (Join-Path $SiblingHl "hlgui"))) {
            $HllibsDir = $SiblingHl
            $SrcDir = $OrigSrc
        } else {
            $SrcDir = Join-Path $TempDir "shunt"
            Copy-Item -Recurse -Force $OrigSrc $SrcDir
            $BuildSub = Join-Path $SrcDir "build"
            if (Test-Path $BuildSub) { Remove-Item -Recurse -Force $BuildSub }
        }
    } else {
        $ZipPath = Join-Path $TempDir "shunt.zip"
        Write-Host "Downloading shunt source archive ($Ref)..."
        Invoke-WebRequest -Uri $ArchiveUrl -OutFile $ZipPath -UseBasicParsing
        Expand-Archive -Path $ZipPath -DestinationPath $TempDir -Force

        $Extracted = Get-ChildItem -Path $TempDir -Directory |
            Where-Object { (Test-Path (Join-Path $_.FullName "h.toml")) -and (Test-Path (Join-Path $_.FullName "src\main.hln")) } |
            Select-Object -First 1 -ExpandProperty FullName
        if (-not $Extracted) {
            throw "Failed to locate extracted shunt source directory."
        }
        $SrcDir = Join-Path $TempDir "shunt"
        if ($Extracted -ne $SrcDir) {
            Move-Item -Path $Extracted -Destination $SrcDir
        }
    }

    if ([string]::IsNullOrWhiteSpace($HllibsDir)) {
        $HlZip = Join-Path $TempDir "hllibs.zip"
        $HlUrl = "https://github.com/hlangdev/hllibs/archive/refs/tags/$HllibsTag.zip"
        Write-Host "Downloading hllibs ($HllibsTag)..."
        Invoke-WebRequest -Uri $HlUrl -OutFile $HlZip -UseBasicParsing
        Expand-Archive -Path $HlZip -DestinationPath $TempDir -Force

        $HlExtracted = Get-ChildItem -Path $TempDir -Directory |
            Where-Object { $_.Name -like "hllibs-*" -and (Test-Path (Join-Path $_.FullName "hlgui")) } |
            Select-Object -First 1 -ExpandProperty FullName
        if (-not $HlExtracted) {
            throw "Failed to locate extracted hllibs directory."
        }
        $HllibsDir = Join-Path $TempDir "hllibs"
        if ($HlExtracted -ne $HllibsDir) {
            Move-Item -Path $HlExtracted -Destination $HllibsDir
        }
    } else {
        $ParentDir = Split-Path -Parent $SrcDir
        $ExpectedHl = Join-Path $ParentDir "hllibs"
        if ($HllibsDir -ne $ExpectedHl -and -not (Test-Path $ExpectedHl)) {
            $TomlPath = Join-Path $SrcDir "h.toml"
            $TomlText = Get-Content -Raw -Path $TomlPath
            $EscHl = $HllibsDir -replace "\\", "/"
            $TomlText = $TomlText -replace '\.\./hllibs/', "$EscHl/"
            Set-Content -Path $TomlPath -Value $TomlText -NoNewline
        }
    }

    $BuildDir = Join-Path $SrcDir "build"
    New-Item -ItemType Directory -Force -Path $BuildDir | Out-Null

    Write-Host "Building shunt.exe and shunt-cli.exe..."
    Push-Location $SrcDir
    try {
        & $HlcBin build -O2 -I src -I $HllibsDir -o "build\shunt.exe"
        if ($LASTEXITCODE -ne 0) { throw "shunt.exe build failed (exit $LASTEXITCODE)" }

        & $HlcBin -O2 -I src -I $HllibsDir "src\cli\entry.hln" -o "build\shunt-cli.exe"
        if ($LASTEXITCODE -ne 0) { throw "shunt-cli.exe build failed (exit $LASTEXITCODE)" }
    } finally {
        Pop-Location
    }

    if (-not $SkipTest) {
        Write-Host "Running fixture verification..."
        $FixDir = Join-Path $TempDir "fixtures"
        New-Item -ItemType Directory -Force -Path $FixDir | Out-Null
        & (Join-Path $BuildDir "shunt-cli.exe") gen-fixtures $FixDir | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "shunt-cli gen-fixtures failed" }
        & (Join-Path $BuildDir "shunt-cli.exe") verify (Join-Path $FixDir "bms_adas_v43.mf4") | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "shunt-cli verify failed" }
    }

    $BinDir = Join-Path $Prefix "bin"
    New-Item -ItemType Directory -Force -Path $BinDir | Out-Null
    Copy-Item -Force (Join-Path $BuildDir "shunt.exe") (Join-Path $BinDir "shunt.exe")
    Copy-Item -Force (Join-Path $BuildDir "shunt-cli.exe") (Join-Path $BinDir "shunt-cli.exe")
    Write-Host "Installed shunt.exe and shunt-cli.exe to $BinDir"

    $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $Entries = @()
    if ($UserPath) {
        $Entries = $UserPath -split ";" | Where-Object { $_ -ne "" }
    }
    $NormalizedBin = $BinDir.TrimEnd("\")
    $AlreadyPresent = $false
    foreach ($Entry in $Entries) {
        if ($Entry.TrimEnd("\") -ieq $NormalizedBin) {
            $AlreadyPresent = $true
            break
        }
    }

    if (-not $AlreadyPresent) {
        if (-not $NoPathUpdate) {
            $NewPath = if ([string]::IsNullOrEmpty($UserPath)) { $BinDir } else { "$UserPath;$BinDir" }
            [Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
            Write-Host "Added $BinDir to your user PATH. Open a new terminal to use 'shunt' and 'shunt-cli'."
        } else {
            Write-Host "Note: $BinDir is not in your PATH."
        }
    }
} finally {
    if ($TempDir -and (Test-Path $TempDir)) {
        Remove-Item -Recurse -Force $TempDir
    }
}
