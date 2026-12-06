# Provision a disposable Streamore Windows QA VM.
# Run as Administrator inside the guest. Log: C:\streamora-provision.log

$ErrorActionPreference = 'Continue'

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host 'Not elevated. Relaunching as Administrator (accept the UAC prompt in the VM)...'
    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $PSCommandPath
    )
    exit 0
}

Remove-Item -LiteralPath 'C:\streamora-provision.done' -Force -ErrorAction SilentlyContinue
Start-Transcript -Path 'C:\streamora-provision.log' -Append

try {

$downloads = '\\VBoxSvr\host-downloads'

Write-Host '== Waiting for network =='
$deadline = (Get-Date).AddMinutes(5)
while ((Get-Date) -lt $deadline) {
    if (Test-NetConnection -ComputerName 'github.com' -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue) { break }
    Start-Sleep -Seconds 5
}

Write-Host '== Developer Mode =='
$appModel = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock'
New-Item -Path $appModel -Force | Out-Null
Set-ItemProperty -Path $appModel -Name AllowDevelopmentWithoutDevLicense -Value 1 -Type DWord

Write-Host '== Smart App Control off (VM only) =='
$ciPolicy = 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy'
if (Test-Path $ciPolicy) {
    Set-ItemProperty -Path $ciPolicy -Name VerifiedAndReputablePolicyState -Value 0 -Type DWord
}
Write-Host 'SAC registry set; verify in Windows Security and reboot if needed.'

Write-Host '== Long paths and Defender exclusions =='
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -Name LongPathsEnabled -Value 1 -Type DWord
Add-MpPreference -ExclusionPath 'C:\src' -ErrorAction SilentlyContinue
Add-MpPreference -ExclusionProcess 'dart.exe' -ErrorAction SilentlyContinue
Add-MpPreference -ExclusionProcess 'flutter.bat' -ErrorAction SilentlyContinue

Write-Host '== QA VM service relay (port 8182 -> 8181) =='
netsh interface portproxy delete v4tov4 listenport=8182 listenaddress=0.0.0.0 2>$null | Out-Null
netsh interface portproxy add v4tov4 listenport=8182 listenaddress=0.0.0.0 connectport=8181 connectaddress=127.0.0.1
New-NetFirewallRule -DisplayName 'Streamore QA VM service' -Direction Inbound -Action Allow -Protocol TCP -LocalPort 8182 -ErrorAction SilentlyContinue | Out-Null

Write-Host '== Git =='
# --source winget: the msstore source can fail with a certificate error in a
# fresh VM and makes winget refuse to pick a source on its own.
if (-not (Test-Path 'C:\Program Files\Git\cmd\git.exe')) {
    winget install --id Git.Git -e --source winget --silent --accept-package-agreements --accept-source-agreements
}
if (Test-Path 'C:\Program Files\Git\cmd\git.exe') {
    & 'C:\Program Files\Git\cmd\git.exe' config --system core.longpaths true
}

Write-Host '== Visual Studio Build Tools =='
# Shared folders are optional: when the host downloads folder is not mounted
# the installer and the Flutter SDK are downloaded directly.
$ProgressPreference = 'SilentlyContinue'
New-Item -ItemType Directory -Force -Path 'C:\qa' | Out-Null
$bootstrapper = Join-Path $downloads 'vs_BuildTools.exe'
if (-not (Test-Path $bootstrapper)) {
    $bootstrapper = 'C:\qa\vs_BuildTools.exe'
    if (-not (Test-Path $bootstrapper)) {
        Invoke-WebRequest -Uri 'https://aka.ms/vs/17/release/vs_BuildTools.exe' -OutFile $bootstrapper
    }
}
# ATL is required by flutter_secure_storage_windows (atlstr.h); it is not part
# of the VCTools workload's recommended set. `install` on a fresh machine and
# `modify` on an existing one both accept the same component list.
$vsVerb = if (Test-Path 'C:\BuildTools\Common7\Tools\VsDevCmd.bat') { 'modify' } else { 'install' }
$atlPresent = Get-ChildItem 'C:\BuildTools\VC\Tools\MSVC\*\atlmfc\include\atlstr.h' -ErrorAction SilentlyContinue
if (-not $atlPresent) {
    Start-Process -FilePath $bootstrapper -Wait -ArgumentList @(
        $vsVerb, '--quiet', '--wait', '--norestart', '--nocache',
        '--installPath', 'C:\BuildTools',
        '--add', 'Microsoft.VisualStudio.Workload.VCTools',
        '--add', 'Microsoft.VisualStudio.Component.VC.ATL',
        '--includeRecommended'
    )
}

Write-Host '== Flutter =='
$flutterVersion = '3.50.1'
$flutterZip = Join-Path $downloads "flutter_windows_$flutterVersion-stable.zip"
if (-not (Test-Path 'C:\src\flutter\bin\flutter.bat')) {
    if (-not (Test-Path $flutterZip)) {
        $flutterZip = "C:\qa\flutter_windows_$flutterVersion-stable.zip"
        if (-not (Test-Path $flutterZip)) {
            Invoke-WebRequest -Uri "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_$flutterVersion-stable.zip" -OutFile $flutterZip
        }
    }
    New-Item -ItemType Directory -Force -Path 'C:\src' | Out-Null
    Expand-Archive -Path $flutterZip -DestinationPath 'C:\src' -Force
}
# Flutter needs git on PATH; winget updated the machine PATH only for new shells.
$env:Path = 'C:\Program Files\Git\cmd;' + $env:Path
& git config --global --add safe.directory '*'
$machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
if ($machinePath -notlike '*C:\src\flutter\bin*') {
    [Environment]::SetEnvironmentVariable('Path', $machinePath + ';C:\src\flutter\bin', 'Machine')
}
$env:Path = 'C:\src\flutter\bin;' + $env:Path

Write-Host '== Repository (read-only mirror is synced by the host launcher) =='
if (!(Test-Path 'C:\src\streamora')) {
    New-Item -ItemType Directory -Force -Path 'C:\src\streamora' | Out-Null
}

Set-Location 'C:\src\streamora'
if (Test-Path 'C:\src\flutter\bin\flutter.bat') {
    & 'C:\src\flutter\bin\flutter.bat' --version
    & 'C:\src\flutter\bin\flutter.bat' doctor -v
}

Write-Host '== Done =='
    Set-Content -LiteralPath 'C:\streamora-provision.done' -Value 'ok'
} catch {
    Write-Host "ERROR: $_"
    Set-Content -LiteralPath 'C:\streamora-provision.done' -Value "error: $_"
} finally {
    Stop-Transcript
}
