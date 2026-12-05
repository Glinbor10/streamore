#Requires -Version 5.1
<#
.SYNOPSIS
    Verifies the Streamore MSIX before uploading it to a flight, or the package
    already installed from Microsoft Store.

.DESCRIPTION
    Two modes:

    -MsixPath   Reads a local MSIX (for example the `msix-store` CI artifact),
                checks that it is still unsigned, validates the identity and
                prints its SHA-256. This is what gets uploaded to Partner
                Center.

    -Installed  Reads the package installed by Microsoft Store and checks the
                Store signature, status, publisher, architecture and version.
                Use it after installing from the private `qa-internal` flight.

    Exit code 0 means every expected value matches; 1 means a mismatch or the
    package is missing. The script does not read credentials or provider URLs.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts/qa/check-windows-package.ps1 -MsixPath "C:\Users\guill\AppData\Local\Temp\streamora-qa\streamore-windows-0.7.10.0.msix"

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts/qa/check-windows-package.ps1 -Installed
#>
[CmdletBinding(DefaultParameterSetName = 'Installed')]
param(
    [Parameter(ParameterSetName = 'Msix', Mandatory = $true)]
    [string]$MsixPath,

    [Parameter(ParameterSetName = 'Installed', Mandatory = $true)]
    [switch]$Installed,

    [string]$PackageName = 'Glinbor10.Streamore',
    [string]$ExpectedPublisher = 'CN=25A4B3FF-12DC-4D9E-9817-6A2E10C3D823',
    [version]$MinimumVersion
)

$ErrorActionPreference = 'Stop'
$failed = $false

function Fail([string]$Message) {
    Write-Host "FAIL  $Message" -ForegroundColor Red
    $script:failed = $true
}

function Ok([string]$Message) {
    Write-Host "OK    $Message" -ForegroundColor Green
}

function Check([bool]$Condition, [string]$Message) {
    if ($Condition) { Ok $Message } else { Fail $Message }
}

if ($PSCmdlet.ParameterSetName -eq 'Msix') {
    if (-not (Test-Path -LiteralPath $MsixPath -PathType Leaf)) {
        Fail "MSIX not found: $MsixPath"
        exit 1
    }

    $file = Get-Item -LiteralPath $MsixPath
    $signature = Get-AuthenticodeSignature -LiteralPath $file.FullName
    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash

    Write-Host "MSIX:  $($file.FullName)"
    Write-Host "Bytes: $($file.Length)"
    Write-Host "SHA256: $hash"
    Write-Host ''

    Check ($signature.Status -eq 'NotSigned') "unsigned package (Authenticode: $($signature.Status))"

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [System.IO.Compression.ZipFile]::OpenRead($file.FullName)
    try {
        $entry = $zip.Entries | Where-Object { $_.FullName -eq 'AppxManifest.xml' }
        if ($null -eq $entry) {
            Fail 'AppxManifest.xml is missing from the MSIX'
            exit 1
        }

        $reader = New-Object System.IO.StreamReader($entry.Open())
        try { $manifestXml = $reader.ReadToEnd() } finally { $reader.Dispose() }

        [xml]$manifest = $manifestXml
        $identity = $manifest.Package.Identity
        $displayName = $manifest.Package.Properties.DisplayName
    } finally {
        $zip.Dispose()
    }

    Write-Host "Identity:  $($identity.Name)"
    Write-Host "Publisher: $($identity.Publisher)"
    Write-Host "Version:   $($identity.Version)"
    Write-Host "Arch:      $($identity.ProcessorArchitecture)"
    Write-Host "Display:   $displayName"
    Write-Host ''

    Check ($identity.Name -eq $PackageName) "identity name is $PackageName"
    Check ($identity.Publisher -eq $ExpectedPublisher) 'publisher matches the Store identity'
    Check ($identity.ProcessorArchitecture -eq 'x64') 'architecture is x64'
    Check ($identity.Version -match '^\d+\.\d+\.\d+\.0$') 'version has four parts and ends in .0'

    if ($MinimumVersion) {
        $candidate = [version]$identity.Version
        Check ($candidate -ge $MinimumVersion) "version $candidate is >= $MinimumVersion"
    }

    Write-Host ''
    if ($failed) {
        Write-Host 'The MSIX is not ready to upload.' -ForegroundColor Red
        exit 1
    }
    Write-Host 'The MSIX is ready to upload to the private flight.' -ForegroundColor Green
    exit 0
}

$package = Get-AppxPackage -Name $PackageName -ErrorAction SilentlyContinue |
    Sort-Object Version -Descending |
    Select-Object -First 1

if ($null -eq $package) {
    Fail "Streamore is not installed for the current user: $PackageName"
    exit 1
}

Write-Host "Package:   $($package.PackageFullName)"
Write-Host "Name:      $($package.Name)"
Write-Host "Version:   $($package.Version)"
Write-Host "Publisher: $($package.Publisher)"
Write-Host "Signature: $($package.SignatureKind)"
Write-Host "Status:    $($package.Status)"
Write-Host "Location:  $($package.InstallLocation)"
Write-Host ''

Check ($package.SignatureKind -eq 'Store') 'package is signed by Microsoft Store'
Check ($package.Status -eq 'Ok') 'package status is Ok'
Check ($package.Publisher -eq $ExpectedPublisher) 'publisher matches the Store identity'
Check ($package.Architecture -eq 'X64') 'architecture is x64'

if ($MinimumVersion) {
    Check ([version]$package.Version -ge $MinimumVersion) "version $($package.Version) is >= $MinimumVersion"
}

try {
    $manifest = Get-AppxPackageManifest -Package $package
    $capabilities = $manifest.Package.Capabilities.Capability
    $hasFullTrust = @($capabilities | Where-Object { $_.Name -eq 'runFullTrust' }).Count -gt 0
    Check $hasFullTrust 'runFullTrust capability is declared'
} catch {
    Fail "could not read the package manifest: $($_.Exception.Message)"
}

Write-Host ''
if ($failed) {
    Write-Host 'The installed package does not match the expected Store identity.' -ForegroundColor Red
    exit 1
}
Write-Host 'The Store package is signed, healthy and matches the expected identity.' -ForegroundColor Green
exit 0
