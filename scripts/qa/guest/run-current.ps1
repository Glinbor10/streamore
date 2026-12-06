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

function Update-AppWindow {
    # With the VM's software display the Flutter window stays blank until
    # Windows repaints it. Minimise/restore it and fit it to the small screen.
    # It runs in a separate process with its output redirected to files: Add-Type
    # leaves a compiler process behind that would otherwise keep the guestcontrol
    # pipe open and hang the host launcher.
    $script = Join-Path $logDir 'repaint-window.ps1'
    Set-Content -LiteralPath $script -Encoding UTF8 -Value @'
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class QaWindow {
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
}
"@
$limit = (Get-Date).AddSeconds(60)
do {
    $app = Get-Process -Name 'streamora' -ErrorAction SilentlyContinue |
        Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
    if ($app) { break }
    Start-Sleep -Seconds 2
} while ((Get-Date) -lt $limit)
if (-not $app) { exit 3 }
[void][QaWindow]::ShowWindow($app.MainWindowHandle, 6)
Start-Sleep -Milliseconds 800
[void][QaWindow]::ShowWindow($app.MainWindowHandle, 9)
Start-Sleep -Milliseconds 800
# SWP_NOZORDER | SWP_SHOWWINDOW
Add-Type -AssemblyName System.Windows.Forms
$area = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$width = [int]($area.Width * 0.8)
$height = [int]($area.Height * 0.85)
$left = $area.Left + [int](($area.Width - $width) / 2)
$top = $area.Top + [int](($area.Height - $height) / 2)
[void][QaWindow]::SetWindowPos($app.MainWindowHandle, [IntPtr]::Zero, $left, $top, $width, $height, 0x0044)
'@
    $repaint = Start-Process -FilePath 'powershell.exe' -Wait -PassThru -WindowStyle Hidden `
        -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $script `
        -RedirectStandardOutput (Join-Path $logDir 'repaint.log') `
        -RedirectStandardError (Join-Path $logDir 'repaint.err.log')
    # False when the app never created its window (for example after a GPU reset).
    return ($repaint.ExitCode -eq 0)
}

if ($Stop) {
    Stop-QaProcesses
    Write-Host 'Streamore QA processes stopped.'
    exit 0
}

New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$failedMarker = Join-Path $logDir 'failed.txt'
$readyMarker = Join-Path $logDir 'ready.txt'
Remove-Item -LiteralPath $failedMarker, $readyMarker -Force -ErrorAction SilentlyContinue

if (-not (Test-Path -LiteralPath $Archive)) {
    Write-Error "Source archive not found: $Archive. Run scripts/qa/start-windows-qa-vm.ps1 from the host."
    Set-Content -LiteralPath $failedMarker -Value 'failed'; exit 1
}
if (-not (Test-Path -LiteralPath $Flutter)) {
    Write-Error "Flutter not found in the VM: $Flutter"
    Set-Content -LiteralPath $failedMarker -Value 'failed'; exit 1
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
    Set-Content -LiteralPath $failedMarker -Value 'failed'; exit 1
}
& robocopy $incoming $Destination /MIR /MT:8 /R:2 /W:2 /NFL /NDL /NJH /NJS /NP `
    /XD '.git' 'build' '.dart_tool' 'ephemeral'
if ($LASTEXITCODE -ge 8) {
    Write-Error "robocopy failed with exit code $LASTEXITCODE"
    Set-Content -LiteralPath $failedMarker -Value 'failed'; exit 1
}

Set-Location -LiteralPath $Destination

Write-Host 'Refreshing dependencies (flutter pub get)...'
& $Flutter pub get
if ($LASTEXITCODE -ne 0) {
    Write-Error "flutter pub get failed with exit code $LASTEXITCODE"
    Set-Content -LiteralPath $failedMarker -Value 'failed'; exit 1
}

if ($Mode -eq 'Release') {
    Write-Host 'Building Windows release...'
    & $Flutter build windows --release
    if ($LASTEXITCODE -ne 0) {
        Write-Error "flutter build windows failed with exit code $LASTEXITCODE"
        Set-Content -LiteralPath $failedMarker -Value 'failed'; exit 1
    }
    $exe = Join-Path $Destination 'build\windows\x64\runner\Release\streamora.exe'
    if (-not (Test-Path -LiteralPath $exe)) {
        Write-Error "Release executable not found: $exe"
        Set-Content -LiteralPath $failedMarker -Value 'failed'; exit 1
    }
    Write-Host "Starting $exe"
    Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe)
    Update-AppWindow
    Set-Content -LiteralPath $readyMarker -Value 'ready'
    exit 0
}

function Start-FlutterRun {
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
    Start-Process -FilePath $env:ComSpec -ArgumentList $arguments `
        -WorkingDirectory $Destination `
        -RedirectStandardOutput $stdout -RedirectStandardError $stderr `
        -WindowStyle Hidden -PassThru
}

# After a cold boot the display driver can still be switching modes; launching
# now makes the GPU device get lost and the app never creates its window.
Write-Host 'Waiting for the desktop to settle...'
$settleLimit = (Get-Date).AddSeconds(120)
while (-not (Get-Process -Name 'explorer' -ErrorAction SilentlyContinue) -and (Get-Date) -lt $settleLimit) {
    Start-Sleep -Seconds 2
}
Start-Sleep -Seconds 15

Write-Host 'Starting flutter run in the VM (detached)...'
$attempt = 1
$process = Start-FlutterRun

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
        if (-not (Update-AppWindow) -and $attempt -lt 3) {
            $attempt++
            Write-Host "The app has no window (display reset?); restarting it (attempt $attempt of 3)..." -ForegroundColor Yellow
            Stop-QaProcesses
            $closeLimit = (Get-Date).AddSeconds(30)
            while ((Test-AppPort) -and (Get-Date) -lt $closeLimit) { Start-Sleep -Seconds 2 }
            Start-Sleep -Seconds 15
            $process = Start-FlutterRun
            continue
        }
        Set-Content -LiteralPath $readyMarker -Value 'ready'
        Write-Host 'Streamore is running in the VM and the VM service is ready.'
        exit 0
    }
    $silentExit = $process.HasExited -and
        (-not (Test-Path -LiteralPath $stdout) -or (Get-Item -LiteralPath $stdout).Length -eq 0)
    if ($silentExit -and $attempt -lt 3) {
        # Right after the previous instance was stopped, flutter run can exit at
        # once without output (startup lock or port still held): try again.
        $attempt++
        Write-Host "flutter run exited immediately; retrying (attempt $attempt of 3)..." -ForegroundColor Yellow
        Stop-QaProcesses
        Start-Sleep -Seconds 8
        $process = Start-FlutterRun
        continue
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
        Set-Content -LiteralPath $failedMarker -Value 'failed'; exit 1
    }
    Start-Sleep -Seconds 3
}

Write-Host "Timed out after ${TimeoutSeconds}s waiting for the VM service." -ForegroundColor Red
if (Test-Path -LiteralPath $stdout) {
    Get-Content -LiteralPath $stdout -Tail 40
}
Set-Content -LiteralPath $failedMarker -Value 'failed'; exit 1
