# Configures and builds the project with the Visual Studio toolchain
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

# Locates Visual Studio instead of relying on a fixed install path
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
$vsPath = $null
if (Test-Path $vswhere) {
    $vsPath = & $vswhere -latest -products * -property installationPath
}

# vcpkg: VCPKG_ROOT if it is set, otherwise the copy shipped with Visual Studio
$vcpkgRoot = $env:VCPKG_ROOT
if (-not $vcpkgRoot -and $vsPath) {
    $candidate = Join-Path $vsPath 'VC\vcpkg'
    if (Test-Path $candidate) { $vcpkgRoot = $candidate }
}
if (-not $vcpkgRoot) {
    throw "vcpkg was not found. Install it and set VCPKG_ROOT to its folder."
}
$toolchain = Join-Path $vcpkgRoot 'scripts\buildsystems\vcpkg.cmake'

# cmake: the one on PATH, otherwise the copy shipped with Visual Studio
$cmake = (Get-Command cmake -ErrorAction SilentlyContinue).Source
if (-not $cmake -and $vsPath) {
    $candidate = Join-Path $vsPath 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe'
    if (Test-Path $candidate) { $cmake = $candidate }
}
if (-not $cmake) {
    throw "cmake was not found. Install CMake 3.21 or newer, or Visual Studio with the CMake component."
}

Write-Host "cmake: $cmake"
Write-Host "vcpkg: $vcpkgRoot"
Write-Host ""

& $cmake -S . -B build -A x64 `
    "-DCMAKE_TOOLCHAIN_FILE=$toolchain" `
    "-DVCPKG_TARGET_TRIPLET=x64-windows" `
    "-DVCPKG_INSTALLED_DIR=$root\vcpkg_installed"
if ($LASTEXITCODE -ne 0) { throw "configure failed" }

& $cmake --build build --config Release
if ($LASTEXITCODE -ne 0) { throw "build failed" }

Write-Host ""
Write-Host "Binaries are in build\Release"
