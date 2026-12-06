#Requires -Version 5.1
<#
.SYNOPSIS
    Starts the Windows QA VM with the current Streamore working tree.

.DESCRIPTION
    Host-side helper used by the VS Code task "Start Windows QA VM". It:
      1. starts the VM when it is powered off,
      2. waits for Guest Additions,
      3. copies the guest runner script,
      4. zips the current working tree (uncommitted changes included), pushes
         it into the VM with Guest Additions and starts the app,
      5. waits for the forwarded Dart VM service port.

    The code travels through `VBoxManage guestcontrol copyto`, not through a
    VirtualBox shared folder, so it works from any checkout or git worktree.

    The guest password is read from STREAMORA_QA_VM_PASSWORD or from
    %USERPROFILE%\.streamora-qa\vm-password. Never commit that file.

.PARAMETER Mode
    Debug (default) starts `flutter run` and exposes the VM service so VS Code
    can attach. Release builds and starts the release executable instead.

.PARAMETER Stop
    Stops the app and the previous `flutter run` process, leaving the VM on.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts/qa/start-windows-qa-vm.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts/qa/start-windows-qa-vm.ps1 -Mode Release
#>
[CmdletBinding()]
param(
    [string]$VmName = 'Streamora-Win11-QA',
    [ValidateSet('Debug', 'Release')]
    [string]$Mode = 'Debug',
    [string]$GuestUser = 'guill',
    [int]$VmServicePort = 8182,
    [int]$BootTimeoutSeconds = 300,
    [int]$AppTimeoutSeconds = 1800,
    [switch]$Stop
)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'qa-pack.ps1')

$projectPath = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$guestRunner = Join-Path $PSScriptRoot 'guest\run-current.ps1'
$passwordFile = Join-Path $env:USERPROFILE '.streamora-qa\vm-password'

$vboxCandidates = @(
    $env:VBOX_MSI_INSTALL_PATH,
    'C:\Program Files\Oracle\VirtualBox'
) | Where-Object { $_ }

$vbox = $null
foreach ($dir in $vboxCandidates) {
    $candidate = Join-Path $dir 'VBoxManage.exe'
    if (Test-Path -LiteralPath $candidate) {
        $vbox = $candidate
        break
    }
}
if (-not $vbox) {
    $command = Get-Command VBoxManage.exe -ErrorAction SilentlyContinue
    if ($command) { $vbox = $command.Source }
}
if (-not $vbox) {
    throw 'VBoxManage.exe not found. Install VirtualBox or set VBOX_MSI_INSTALL_PATH.'
}

if (-not (Test-Path -LiteralPath $passwordFile)) {
    if (-not $env:STREAMORA_QA_VM_PASSWORD) {
        $secure = Read-Host -AsSecureString "Password for the guest user '$GuestUser'"
        $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
        try {
            $plain = [Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
        } finally {
            [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
        }
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $passwordFile) | Out-Null
        Set-Content -LiteralPath $passwordFile -Value $plain -NoNewline
        Write-Host "Saved the disposable VM password in $passwordFile"
    } else {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $passwordFile) | Out-Null
        Set-Content -LiteralPath $passwordFile -Value $env:STREAMORA_QA_VM_PASSWORD -NoNewline
    }
}

function Get-VmValue([string]$Key) {
    $line = & $vbox showvminfo $VmName --machinereadable 2>$null |
        Where-Object { $_ -like "$Key=*" } |
        Select-Object -First 1
    if (-not $line) { return $null }
    return ($line -split '=', 2)[1].Trim('"')
}

function Test-TcpPort([int]$Port) {
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $client.Connect('127.0.0.1', $Port)
        return $true
    } catch {
        return $false
    } finally {
        $client.Dispose()
    }
}

$state = Get-VmValue 'VMState'
if (-not $state) {
    throw "Virtual machine not found: $VmName"
}

if ($state -ne 'running') {
    Write-Host "Starting $VmName..."
    & $vbox startvm $VmName --type gui
    if ($LASTEXITCODE -ne 0) {
        & $vbox startvm $VmName --type headless
    }
}

Write-Host 'Waiting for Guest Additions...'
$deadline = (Get-Date).AddSeconds($BootTimeoutSeconds)
do {
    $level = Get-VmValue 'GuestAdditionsRunLevel'
    if ($level -and [int]$level -ge 2) { break }
    if ((Get-Date) -ge $deadline) {
        throw "Guest Additions did not become ready after ${BootTimeoutSeconds}s. Check the VM window; docs/WINDOWS_QA.md covers the snapshot and provisioning."
    }
    Start-Sleep -Seconds 5
} while ($true)

$forwarding = & $vbox showvminfo $VmName --machinereadable 2>$null |
    Where-Object { $_ -like 'Forwarding*=*' -and $_ -match 'vmservice' }
if (-not $forwarding) {
    Write-Host "Adding NAT forwarding for the Dart VM service on port $VmServicePort..."
    if ((Get-VmValue 'VMState') -eq 'running') {
        & $vbox controlvm $VmName natpf1 "vmservice,tcp,127.0.0.1,$VmServicePort,,8182"
    } else {
        & $vbox modifyvm $VmName --natpf1 "vmservice,tcp,127.0.0.1,$VmServicePort,,8182"
    }
}

Write-Host 'Copying the guest runner to C:\qa...'
& $vbox guestcontrol $VmName mkdir --parents "--username=$GuestUser" "--passwordfile=$passwordFile" 'C:\qa' | Out-Null
# `copyto <host file> <guest file>`: the `--target-directory=` form fails with
# "Destination ... already exists and is a directory" once C:\qa exists.
& $vbox guestcontrol $VmName copyto "--username=$GuestUser" "--passwordfile=$passwordFile" $guestRunner 'C:\qa\run-current.ps1' | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw 'Could not copy the guest runner. Check the Guest Additions and the guest credentials.'
}

if (-not $Stop) {
    # Tracked and untracked-but-not-ignored files, so uncommitted work travels
    # too. Deleted tracked files and private research folders are skipped.
    Write-Host 'Packing the current working tree...'
    $archive = Join-Path ([IO.Path]::GetTempPath()) 'streamora-qa-src.zip'
    New-QaSourceArchive -ProjectPath $projectPath -Archive $archive | Out-Null
    $sizeMb = [math]::Round((Get-Item -LiteralPath $archive).Length / 1MB, 1)
    Write-Host "Pushing $sizeMb MB into the VM..."
    & $vbox guestcontrol $VmName copyto "--username=$GuestUser" "--passwordfile=$passwordFile" $archive 'C:\qa\src.zip' | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not copy the source archive into the VM.'
    }
}

$powershellExe = 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe'
$guestArgs = @(
    'run', '--exe', $powershellExe,
    "--username=$GuestUser", "--passwordfile=$passwordFile",
    '--wait-stdout', '--wait-stderr', '--',
    'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', 'C:\qa\run-current.ps1',
    '-Mode', $Mode, '-VmServicePort', '8181'
)
if ($Stop) {
    $guestArgs = @(
        'run', '--exe', $powershellExe,
        "--username=$GuestUser", "--passwordfile=$passwordFile",
        '--wait-stdout', '--wait-stderr', '--',
        'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', 'C:\qa\run-current.ps1', '-Stop'
    )
}

Write-Host "Running Streamore in the VM ($Mode)..."
& $vbox guestcontrol $VmName @guestArgs
$guestExit = $LASTEXITCODE

if ($Stop) {
    if ($guestExit -ne 0) { throw "Guest stop command failed with exit code $guestExit" }
    Write-Host 'Streamore QA processes stopped.'
    exit 0
}

if ($guestExit -ne 0) {
    throw "The guest runner failed with exit code $guestExit. See C:\qa\flutter-run.log in the VM."
}

if ($Mode -eq 'Debug') {
    Write-Host "Waiting for the forwarded VM service on 127.0.0.1:$VmServicePort..."
    $deadline = (Get-Date).AddSeconds($AppTimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        if (Test-TcpPort $VmServicePort) {
            Write-Host "Ready: attach your debugger to http://127.0.0.1:$VmServicePort/"
            exit 0
        }
        Start-Sleep -Seconds 2
    }
    throw "The VM service did not answer on 127.0.0.1:$VmServicePort."
}

Write-Host 'Release build started in the VM.'
exit 0
