<#
.SYNOPSIS
    Builds and tests the Talos.pb framework with every installed PureBasic
    compiler backend.

.DESCRIPTION
    The script looks for PureBasic 6.x installations (x64 and x86), then uses
    both available backends for each architecture:

        pbcompiler.exe   - fasm backend
        pbcompilerc.exe  - C backend

    Missing installations or backends are skipped with a warning, so the same
    command works on machines that only have one architecture installed.

    Test binaries are written to build\tests\<arch>-<backend>\ and examples to
    build\examples\<arch>-<backend>\. The script never touches source files.

.PARAMETER Target
    all       compile and run the tests, then compile the examples (default)
    test      compile and run the tests only
    examples  compile the examples only
    clean     remove the build directory

.PARAMETER Arch
    all (default), x64 or x86.

.PARAMETER Backend
    all (default), fasm or c.

.PARAMETER PbX64
    x64 compiler directory. Defaults to the standard PureBasic install path.

.PARAMETER PbX86
    x86 compiler directory. Defaults to the standard PureBasic install path.

.EXAMPLE
    powershell -NoProfile -File scripts\build.ps1 -Target test -Arch x64

.EXAMPLE
    task test
#>

[CmdletBinding()]
param(
    [ValidateSet('all', 'test', 'examples', 'clean')]
    [string]$Target = 'all',

    [ValidateSet('all', 'x64', 'x86')]
    [string]$Arch = 'all',

    [ValidateSet('all', 'fasm', 'c')]
    [string]$Backend = 'all',

    [string]$PbX64 = 'C:\Program Files\PureBasic\Compilers',
    [string]$PbX86 = 'C:\Program Files (x86)\PureBasic\Compilers'
)

$ErrorActionPreference = 'Stop'

$root       = Split-Path -Parent $PSScriptRoot
$buildRoot  = Join-Path $root 'build'
$testsFile  = Join-Path $root 'tests\TalosTests.pb'
$exampleDir = Join-Path $root 'examples'

function Write-Step([string]$Text) {
    Write-Host ''
    Write-Host "== $Text" -ForegroundColor Cyan
}

function Write-Note([string]$Text) {
    Write-Host "   $Text" -ForegroundColor Gray
}

function Write-Warn([string]$Text) {
    Write-Host "   $Text" -ForegroundColor Yellow
}

function Get-CompilerList {
    $candidates = @(
        [pscustomobject]@{ Arch = 'x64'; Backend = 'fasm'; Dir = $PbX64; Exe = 'pbcompiler.exe'  },
        [pscustomobject]@{ Arch = 'x64'; Backend = 'c';    Dir = $PbX64; Exe = 'pbcompilerc.exe' },
        [pscustomobject]@{ Arch = 'x86'; Backend = 'fasm'; Dir = $PbX86; Exe = 'pbcompiler.exe'  },
        [pscustomobject]@{ Arch = 'x86'; Backend = 'c';    Dir = $PbX86; Exe = 'pbcompilerc.exe' }
    )

    if ($Arch -ne 'all')     { $candidates = $candidates | Where-Object { $_.Arch -eq $Arch } }
    if ($Backend -ne 'all')  { $candidates = $candidates | Where-Object { $_.Backend -eq $Backend } }

    $result = @()
    foreach ($candidate in $candidates) {
        $exePath = Join-Path $candidate.Dir $candidate.Exe
        if (-not (Test-Path -LiteralPath $exePath)) {
            Write-Warn "skipping $($candidate.Arch)/$($candidate.Backend): $exePath not found"
            continue
        }
        $candidate | Add-Member -NotePropertyName ExePath -NotePropertyValue $exePath
        $result += $candidate
    }

    return $result
}

function Invoke-PbCompile {
    param(
        [pscustomobject]$Compiler,
        [string]$Source,
        [string]$Output,
        [switch]$Console
    )

    $outputDir = Split-Path -Parent $Output
    if (-not (Test-Path -LiteralPath $outputDir)) {
        New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
    }

    $arguments = @($Source, '/OUTPUT', $Output)
    if ($Console) {
        $arguments += '/CONSOLE'
    }

    & $Compiler.ExePath @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "compilation failed ($($Compiler.Arch)/$($Compiler.Backend)): $Source"
    }
}

function Invoke-TestSuite {
    param([pscustomobject[]]$Compilers)

    $failures = 0

    foreach ($compiler in $Compilers) {
        $label = "$($compiler.Arch)/$($compiler.Backend)"
        Write-Step "tests: $label"

        $output = Join-Path $buildRoot "tests\$($compiler.Arch)-$($compiler.Backend)\TalosTests.exe"
        Invoke-PbCompile -Compiler $compiler -Source $testsFile -Output $output -Console

        & $output
        if ($LASTEXITCODE -ne 0) {
            Write-Host "   FAILED: $label" -ForegroundColor Red
            $failures++
        } else {
            Write-Host "   passed: $label" -ForegroundColor Green
        }
    }

    if ($failures -gt 0) {
        throw "$failures test run(s) failed"
    }
}

function Invoke-Examples {
    param([pscustomobject[]]$Compilers)

    $sources = @(Get-ChildItem -LiteralPath $exampleDir -Filter '*.pb' -File | Sort-Object Name)
    if ($sources.Count -eq 0) {
        Write-Warn "no examples found in $exampleDir"
        return
    }

    foreach ($compiler in $Compilers) {
        $label = "$($compiler.Arch)/$($compiler.Backend)"
        Write-Step "examples: $label"

        $outputDir = Join-Path $buildRoot "examples\$($compiler.Arch)-$($compiler.Backend)"
        foreach ($source in $sources) {
            $output = Join-Path $outputDir ($source.BaseName + '.exe')
            Write-Note $source.Name
            Invoke-PbCompile -Compiler $compiler -Source $source.FullName -Output $output -Console
        }
    }
}

if ($Target -eq 'clean') {
    Write-Step "clean"
    if (Test-Path -LiteralPath $buildRoot) {
        Remove-Item -LiteralPath $buildRoot -Recurse -Force
        Write-Note "removed $buildRoot"
    } else {
        Write-Note "nothing to remove"
    }
    return
}

$compilers = @(Get-CompilerList)
if ($compilers.Count -eq 0) {
    throw 'no PureBasic compiler found; install PureBasic or pass -PbX64 / -PbX86'
}

if ($Target -eq 'test' -or $Target -eq 'all') {
    Invoke-TestSuite -Compilers $compilers
}

if ($Target -eq 'examples' -or $Target -eq 'all') {
    Invoke-Examples -Compilers $compilers
}

Write-Step 'done'
