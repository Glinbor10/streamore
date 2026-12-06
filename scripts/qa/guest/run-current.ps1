#Requires -Version 5.1
<#
.SYNOPSIS
    Runs the current Streamore working tree inside the Windows QA VM.

.DESCRIPTION
    Executed inside the guest by scripts/qa/start-windows-qa-vm.ps1. It unpacks
    the working-tree archive the host pushed with Guest Additions (C:\qa\src.zip),
    syncs it into C:\src\streamora, refreshes dependencies and starts the app in
    debug or release mode. Build caches (build, .dart_tool) are kept between
    runs so only the first run is slow.

    Debug mode starts `flutter run` with a fixed VM service port and no auth
    codes, so the host VS Code can attach through the VirtualBox NAT rule. The
    process is detached on purpose: the host preLaunchTask must finish before
    VS Code starts the debug session.
#>
[CmdletBinding()]
param(
    [ValidateSet('Debug', 'Release')]
    [string]$Mode = 'Debug',

    [int]$VmServicePort = 8181,

    [string]$Archive = 'C:\qa\src.zip',
    [string]$Destination = 'C:\src\streamora',
    [string]$Flutter = 'C:\src\flutter\bin\flutter.bat',

    [switch]$Stop,
    [int]$TimeoutSeconds = 1800
)

$ErrorActionPreference = 'Stop'

$logDir = 'C:\qa'
$stdout = Join-Path $logDir 'flutter-run.log'
$stderr = Join-Path $logDir 'flutter-run.err.log'
$relayPort = 8182

function Stop-QaProcesses {
    Get-Process -Name 'streamora' -ErrorAction SilentlyContinue |
        Stop-Process -Force -ErrorAction SilentlyContinue

    Get-CimInstance Win32_Process -Filter "Name = 'dart.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -and $_.CommandLine -match 'flutter_tools' } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

    Get-CimInstance Win32_Process -Filter "Name = 'cmd.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -and $_.CommandLine -match 'flutter[\\/]bin[\\/]flutter\.bat' } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}

if ($Stop) {
    Stop-QaProcesses
    Write-Host 'Streamore QA processes stopped.'
    exit 0
}

New-Item -ItemType Directory -Force -Path $logDir | Out-Null

if (-not (Test-Path -LiteralPath $Archive)) {
    Write-Error "Source archive not found: $Archive. Run scripts/qa/start-windows-qa-vm.ps1 from the host."
    exit 1
}
if (-not (Test-Path -LiteralPath $Flutter)) {
    Write-Error "Flutter not found in the VM: $Flutter"
    exit 1
}

Write-Host 'Stopping previous Streamore QA instance...'
Stop-QaProcesses

Write-Host "Syncing the host working tree: $Archive -> $Destination"
$incoming = Join-Path $logDir 'src-incoming'
Remove-Item -LiteralPath $incoming -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $incoming, $Destination | Out-Null
& (Join-Path $env:SystemRoot 'System32\tar.exe') -x -f $Archive -C $incoming
if ($LASTEXITCODE -ne 0) {
    Write-Error "tar failed with exit code $LASTEXITCODE"
    exit 1
}
& robocopy $incoming $Destination /MIR /MT:8 /R:2 /W:2 /NFL /NDL /NJH /NJS /NP `
    /XD '.git' 'build' '.dart_tool' 'ephemeral'
if ($LASTEXITCODE -ge 8) {
    Write-Error "robocopy failed with exit code $LASTEXITCODE"
    exit 1
}

Set-Location -LiteralPath $Destination

Write-Host 'Refreshing dependencies (flutter pub get)...'
& $Flutter pub get
if ($LASTEXITCODE -ne 0) {
    Write-Error "flutter pub get failed with exit code $LASTEXITCODE"
    exit 1
}

if ($Mode -eq 'Release') {
    Write-Host 'Building Windows release...'
    & $Flutter build windows --release
    if ($LASTEXITCODE -ne 0) {
        Write-Error "flutter build windows failed with exit code $LASTEXITCODE"
        exit 1
    }
    $exe = Join-Path $Destination 'build\windows\x64\runner\Release\streamora.exe'
    if (-not (Test-Path -LiteralPath $exe)) {
        Write-Error "Release executable not found: $exe"
        exit 1
    }
    Write-Host "Starting $exe"
    Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe)
    exit 0
}

Write-Host 'Starting flutter run in the VM (detached)...'
Remove-Item -LiteralPath $stdout, $stderr -Force -ErrorAction SilentlyContinue
$arguments = @(
    '/c', $Flutter, 'run', '-d', 'windows',
    "--device-vmservice-port=$VmServicePort",
    # Without --no-dds the VM service answers 302 to the tool's DDS on a random
    # port the host cannot reach; VS Code starts its own DDS when it attaches.
    '--no-dds',
    '--disable-service-auth-codes',
    '--disable-service-origin-check'
)
$process = Start-Process -FilePath $env:ComSpec -ArgumentList $arguments `
    -WorkingDirectory $Destination `
    -RedirectStandardOutput $stdout -RedirectStandardError $stderr `
    -WindowStyle Hidden -PassThru

function Test-AppPort {
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $client.Connect('127.0.0.1', $VmServicePort)
        return $true
    } catch {
        return $false
    } finally {
        $client.Dispose()
    }
}

$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
Write-Host "Waiting for the VM service on 127.0.0.1:$VmServicePort..."
while ((Get-Date) -lt $deadline) {
    if (Test-AppPort) {
        Write-Host 'Streamore is running in the VM and the VM service is ready.'
        exit 0
    }
    if ($process.HasExited) {
        Write-Host "flutter run exited with code $($process.ExitCode)." -ForegroundColor Red
        if (Test-Path -LiteralPath $stdout) {
            Write-Host '--- flutter-run.log (tail) ---'
            Get-Content -LiteralPath $stdout -Tail 40
        }
        if (Test-Path -LiteralPath $stderr) {
            Write-Host '--- flutter-run.err.log (tail) ---'
            Get-Content -LiteralPath $stderr -Tail 40
        }
        exit 1
    }
    Start-Sleep -Seconds 3
}

Write-Host "Timed out after ${TimeoutSeconds}s waiting for the VM service." -ForegroundColor Red
if (Test-Path -LiteralPath $stdout) {
    Get-Content -LiteralPath $stdout -Tail 40
}
exit 1
