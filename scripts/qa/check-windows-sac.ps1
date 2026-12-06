#Requires -Version 5.1
<#
.SYNOPSIS
    Shows the Smart App Control state and explains what it means for local builds.

.DESCRIPTION
    Smart App Control (SAC) blocks unsigned, low-reputation executables. When it
    is On, locally built Streamore executables cannot be launched on this PC.
    Do not turn it off on the host: use the disposable VM described in
    docs/WINDOWS_QA.md instead.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts/qa/check-windows-sac.ps1
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

try {
    $status = Get-MpComputerStatus
} catch {
    Write-Error "Could not read Microsoft Defender status: $($_.Exception.Message)"
    exit 2
}

$state = $status.SmartAppControlState
if ([string]::IsNullOrWhiteSpace($state)) {
    Write-Host 'Smart App Control: not available on this Windows version.'
    exit 0
}

Write-Host "Smart App Control: $state"
Write-Host "Antivirus enabled:  $($status.AntivirusEnabled)"
Write-Host "Real-time protection: $($status.RealTimeProtectionEnabled)"
Write-Host ''

switch ($state) {
    'Off' {
        Write-Host 'Local unsigned builds can run on this PC.'
        exit 0
    }
    { $_ -in 'Evaluation', 'Eval' } {
        # Windows reports the learning state as "Eval" on current builds.
        Write-Host 'SAC is learning; unsigned builds may be blocked at any time.'
        Write-Host 'Use the disposable VM or a signed Store package for QA.'
        exit 1
    }
    default {
        Write-Host 'SAC is On: unsigned local builds will be blocked.'
        Write-Host 'Do NOT turn it off on the host. Follow docs/WINDOWS_QA.md:'
        Write-Host '  - disposable VM for daily QA'
        Write-Host '  - signed Microsoft Store package flight for pre-production QA'
        exit 1
    }
}
