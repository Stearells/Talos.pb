<#
.SYNOPSIS
    Compiles and runs the Talos.pb performance benchmarks.

.DESCRIPTION
    Every program in bench/ isolates one operation and reports min / p50 / p95 /
    p99 / max / mean in milliseconds. The programs run against the live desktop,
    so keep the machine otherwise idle for comparable numbers.

    Binaries are written to build\bench\ and the combined output is saved to
    build\bench\results.txt. The script never touches source files.

    The mouse benchmark moves the real cursor and restores it afterwards.

.PARAMETER PbX64
    x64 compiler directory. Defaults to the standard PureBasic install path.

.PARAMETER Filter
    Optional wildcard for the program name, for example "bench_mouse*".

.EXAMPLE
    powershell -NoProfile -File scripts\bench.ps1

.EXAMPLE
    task bench
#>

[CmdletBinding()]
param(
    [string]$PbX64 = 'C:\Program Files\PureBasic\Compilers',
    [string]$Filter = '*'
)

$ErrorActionPreference = 'Stop'

$root      = Split-Path -Parent $PSScriptRoot
$benchDir  = Join-Path $root 'bench'
$buildRoot = Join-Path $root 'build\bench'
$compiler  = Join-Path $PbX64 'pbcompiler.exe'

if (-not (Test-Path -LiteralPath $compiler)) {
    throw "x64 compiler not found: $compiler"
}

if (-not (Test-Path -LiteralPath $buildRoot)) {
    New-Item -ItemType Directory -Path $buildRoot -Force | Out-Null
}

$sources = @(Get-ChildItem -LiteralPath $benchDir -Filter '*.pb' -File |
             Where-Object { $_.Name -like $Filter } |
             Sort-Object Name)
if ($sources.Count -eq 0) {
    throw "no benchmark sources matched '$Filter' in $benchDir"
}

$resultsPath = Join-Path $buildRoot 'results.txt'
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add("Talos.pb benchmarks - $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$lines.Add("compiler: $compiler")

Write-Host ''
Write-Host "== bench: x64/fasm" -ForegroundColor Cyan

foreach ($source in $sources) {
    $output = Join-Path $buildRoot ($source.BaseName + '.exe')
    Write-Host "   $($source.Name)" -ForegroundColor Gray

    & $compiler $source.FullName '/OUTPUT' $output '/CONSOLE' | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "compilation failed: $($source.Name)"
    }

    $run = & $output 2>&1 | ForEach-Object { $_.ToString() }
    if ($LASTEXITCODE -ne 0) {
        $run | ForEach-Object { Write-Host "      $_" }
        throw "benchmark failed: $($source.Name) (exit $LASTEXITCODE)"
    }
    $run | ForEach-Object { Write-Host "      $_" }
    $lines.Add('')
    $lines.Add("[$($source.BaseName)]")
    foreach ($line in $run) {
        $lines.Add("  $line")
    }
}

$lines | Set-Content -LiteralPath $resultsPath -Encoding UTF8

Write-Host ''
Write-Host "results: $resultsPath" -ForegroundColor Green
