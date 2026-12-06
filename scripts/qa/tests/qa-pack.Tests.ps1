# Pester tests (legacy `Should Be` syntax so they run on Pester 3, 4 and 5).
#   Invoke-Pester scripts/qa/tests
. (Join-Path $PSScriptRoot '..\qa-pack.ps1')

function New-FixtureRepo {
    $root = Join-Path ([IO.Path]::GetTempPath()) ("qa-pack-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $root | Out-Null
    Push-Location $root
    try {
        & git init -q . | Out-Null
        & git config user.email 'qa@example.invalid'
        & git config user.name 'QA fixture'
        New-Item -ItemType Directory -Path 'lib', 'build', 'reports' | Out-Null
        Set-Content 'pubspec.yaml' 'name: fixture'
        Set-Content 'lib\main.dart' 'void main() {}'
        Set-Content 'lib\deleted.dart' 'gone'
        Set-Content '.gitignore' 'build/'
        Set-Content 'build\output.bin' 'ignored'
        & git add pubspec.yaml lib .gitignore 2>&1 | Out-Null
        & git commit -q -m 'fixture' | Out-Null
        # Uncommitted work: a new file, a modified file, a deleted tracked file
        # and a private folder that must never be packed.
        Set-Content 'lib\new_feature.dart' 'new'
        Set-Content 'lib\main.dart' 'void main() { print(1); }'
        Remove-Item 'lib\deleted.dart'
        Set-Content 'reports\private.md' 'secret'
    } finally {
        Pop-Location
    }
    return $root
}

Describe 'Get-QaSourceFiles' {
    $repo = New-FixtureRepo
    $files = @(Get-QaSourceFiles -ProjectPath $repo)

    It 'includes tracked files' {
        ($files -contains 'pubspec.yaml') | Should Be $true
    }
    It 'includes uncommitted new files' {
        ($files -contains 'lib/new_feature.dart') | Should Be $true
    }
    It 'skips tracked files deleted from disk' {
        ($files -contains 'lib/deleted.dart') | Should Be $false
    }
    It 'skips git-ignored build output' {
        ($files | Where-Object { $_ -like 'build/*' }).Count | Should Be 0
    }
    It 'never includes the reports folder' {
        ($files | Where-Object { $_ -like 'reports/*' }).Count | Should Be 0
    }

    Remove-Item -LiteralPath $repo -Recurse -Force -ErrorAction SilentlyContinue
}

Describe 'New-QaSourceArchive' {
    $repo = New-FixtureRepo
    $zip = Join-Path ([IO.Path]::GetTempPath()) ("qa-pack-" + [guid]::NewGuid().ToString('N') + '.zip')
    New-QaSourceArchive -ProjectPath $repo -Archive $zip | Out-Null
    $out = Join-Path ([IO.Path]::GetTempPath()) ("qa-pack-out-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $out | Out-Null
    & (Join-Path $env:SystemRoot 'System32\tar.exe') -x -f $zip -C $out

    It 'creates a non-empty archive' {
        (Get-Item $zip).Length -gt 0 | Should Be $true
    }
    It 'ships the modified content, not the committed one' {
        (Get-Content (Join-Path $out 'lib\main.dart') -Raw) -match 'print\(1\)' | Should Be $true
    }
    It 'ships uncommitted new files' {
        Test-Path (Join-Path $out 'lib\new_feature.dart') | Should Be $true
    }
    It 'does not ship private or ignored folders' {
        (Test-Path (Join-Path $out 'reports')) -or (Test-Path (Join-Path $out 'build')) | Should Be $false
    }

    Remove-Item -LiteralPath $repo, $out -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue
}
