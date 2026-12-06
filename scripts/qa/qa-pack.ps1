#Requires -Version 5.1
<#
.SYNOPSIS
    Helpers that pack the current working tree for the Windows QA VM.

.DESCRIPTION
    Dot-source this file; it defines functions only and runs nothing. It is
    used by scripts/qa/start-windows-qa-vm.ps1 and covered by
    scripts/qa/tests/qa-pack.Tests.ps1.
#>

# Folders that never travel to the VM: private research notes and git metadata.
$script:QaPackExcludedPattern = '^(reports|research_notes|\.git)/'

function Get-QaSourceFiles {
    <#
    .SYNOPSIS
        Lists the files of the working tree that the VM needs.

    .DESCRIPTION
        Tracked files plus untracked-but-not-ignored files, so uncommitted work
        travels too. Files deleted from disk but still tracked are skipped, and
        so are the folders in $QaPackExcludedPattern.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ProjectPath
    )

    Push-Location -LiteralPath $ProjectPath
    try {
        $listed = & git -c core.quotePath=false ls-files --cached --others --exclude-standard
        if ($LASTEXITCODE -ne 0) { throw "git ls-files failed with exit code $LASTEXITCODE" }
        $listed |
            Where-Object {
                $_ -and
                $_ -notmatch $script:QaPackExcludedPattern -and
                (Test-Path -LiteralPath $_ -PathType Leaf)
            }
    } finally {
        Pop-Location
    }
}

function New-QaSourceArchive {
    <#
    .SYNOPSIS
        Creates a zip with the files returned by Get-QaSourceFiles.

    .OUTPUTS
        The archive path.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ProjectPath,
        [Parameter(Mandatory)][string]$Archive
    )

    $listFile = [IO.Path]::ChangeExtension($Archive, '.txt')
    Remove-Item -LiteralPath $Archive, $listFile -Force -ErrorAction SilentlyContinue

    $files = @(Get-QaSourceFiles -ProjectPath $ProjectPath)
    if ($files.Count -eq 0) { throw "No files to pack in $ProjectPath" }
    # UTF-8 *without* BOM: bsdtar reads the BOM as part of the first file name.
    [IO.File]::WriteAllLines($listFile, [string[]]$files, (New-Object Text.UTF8Encoding($false)))

    # Windows' bsdtar by full path: with Git for Windows on PATH, `tar.exe`
    # resolves to GNU tar, which reads `C:` as a remote host and cannot write zip.
    $tar = Join-Path $env:SystemRoot 'System32\tar.exe'
    Push-Location -LiteralPath $ProjectPath
    try {
        & $tar -a -c -f $Archive -T $listFile
        if ($LASTEXITCODE -ne 0) { throw "tar failed with exit code $LASTEXITCODE" }
    } finally {
        Pop-Location
    }
    Remove-Item -LiteralPath $listFile -Force -ErrorAction SilentlyContinue
    return $Archive
}
