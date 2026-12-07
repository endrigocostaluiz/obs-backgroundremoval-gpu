#requires -Version 5.1
# Builds obs-backgroundremoval with the DirectML execution provider and stages it in dist.
# deps, build and dist live next to the repository folder, so they never end up in it.
param(
    [string]$ObsDir = 'C:\Program Files\obs-studio'
)

$ErrorActionPreference = 'Stop'

$src = Split-Path $PSScriptRoot -Parent
$root = Split-Path $src -Parent
$deps = Join-Path $root 'deps'
$build = Join-Path $root 'build'
$implib = Join-Path $build 'obs-implib'
$dist = Join-Path $root 'dist\obs-backgroundremoval'

function Invoke-Checked([string]$Exe, [string[]]$Arguments) {
    & $Exe @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Exe failed with exit code $LASTEXITCODE" }
}

$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $vs) { throw 'Visual C++ build tools not found' }
$cmake = Join-Path $vs 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe'
$msvc = Get-ChildItem (Join-Path $vs 'VC\Tools\MSVC') | Sort-Object Name -Descending | Select-Object -First 1
$msvcBin = Join-Path $msvc.FullName 'bin\Hostx64\x64'

# Import libraries from the installed OBS binaries
New-Item -ItemType Directory -Force $implib | Out-Null
foreach ($name in 'obs', 'obs-frontend-api') {
    $dll = Join-Path $ObsDir "bin\64bit\$name.dll"
    $symbols = & (Join-Path $msvcBin 'dumpbin.exe') /nologo /exports $dll |
        ForEach-Object { if ($_ -match '^\s+\d+\s+[0-9A-F]+\s+[0-9A-F]{8}\s+(\S+)') { $Matches[1] } }
    if (-not $symbols) { throw "No exports found in $dll" }
    $def = Join-Path $implib "$name.def"
    @("LIBRARY $name", 'EXPORTS') + $symbols | Set-Content -Encoding ascii $def
    Invoke-Checked (Join-Path $msvcBin 'lib.exe') @('/nologo', "/def:$def", '/machine:x64', "/out:$implib\$name.lib")
}

# Static OpenCV with only the two modules the plugin uses
$opencv = Join-Path $deps 'opencv'
if (-not (Test-Path (Join-Path $opencv 'OpenCVConfig.cmake'))) {
    $opencvSrc = Join-Path $deps 'opencv-src'
    if (-not (Test-Path $opencvSrc)) {
        Invoke-Checked 'git' @('clone', '--quiet', '--depth', '1', '--branch', '4.12.0',
            'https://github.com/opencv/opencv.git', $opencvSrc)
    }
    Invoke-Checked $cmake @(
        '-S', $opencvSrc, '-B', "$build\opencv", '-A', 'x64',
        "-DCMAKE_INSTALL_PREFIX=$($opencv -replace '\\', '/')",
        '-DBUILD_LIST=core,imgproc', '-DBUILD_SHARED_LIBS=OFF', '-DBUILD_WITH_STATIC_CRT=OFF',
        '-DBUILD_ZLIB=ON', '-DBUILD_TESTS=OFF', '-DBUILD_PERF_TESTS=OFF', '-DBUILD_EXAMPLES=OFF',
        '-DBUILD_opencv_apps=OFF', '-DBUILD_JAVA=OFF', '-DBUILD_opencv_python3=OFF',
        '-DWITH_IPP=OFF', '-DWITH_ITT=OFF', '-DWITH_OPENCL=OFF', '-DWITH_LAPACK=OFF',
        '-DWITH_EIGEN=OFF', '-DWITH_PROTOBUF=OFF', '-DWITH_ADE=OFF',
        '-DWITH_PNG=OFF', '-DWITH_JPEG=OFF', '-DWITH_TIFF=OFF', '-DWITH_WEBP=OFF',
        '-DWITH_OPENJPEG=OFF', '-DWITH_JASPER=OFF', '-DWITH_OPENEXR=OFF', '-DWITH_AVIF=OFF'
    )
    Invoke-Checked $cmake @('--build', "$build\opencv", '--config', 'Release', '--target', 'INSTALL', '--parallel')
}

Invoke-Checked $cmake @(
    '-S', $src, '-B', "$build\plugin", '-A', 'x64',
    '-DENABLE_DIRECTML=ON',
    "-DDEPS_DIR=$($deps -replace '\\', '/')",
    "-DOBS_IMPLIB_DIR=$($implib -replace '\\', '/')",
    "-Dlibobs_DIR=$($PSScriptRoot -replace '\\', '/')/cmake",
    "-Dobs-frontend-api_DIR=$($PSScriptRoot -replace '\\', '/')/cmake",
    "-Donnxruntime_DIR=$($PSScriptRoot -replace '\\', '/')/cmake",
    "-DOpenCV_DIR=$($opencv -replace '\\', '/')",
    '-DOpenCV_STATIC=ON',
    "-DCMAKE_PREFIX_PATH=$($deps -replace '\\', '/')/obs-deps"
)
Invoke-Checked $cmake @('--build', "$build\plugin", '--config', 'RelWithDebInfo', '--parallel')

# Stage only what differs from the official 1.4.1 package
$binDir = Join-Path $dist 'bin\64bit'
$runtimeDir = Join-Path $binDir 'obs-backgroundremoval'
$localeDir = Join-Path $dist 'data\locale'
$effectsDir = Join-Path $dist 'data\effects'
New-Item -ItemType Directory -Force $runtimeDir, $localeDir, $effectsDir | Out-Null
Copy-Item "$build\plugin\RelWithDebInfo\obs-backgroundremoval.dll" $binDir -Force
Copy-Item "$deps\ort\runtimes\win-x64\native\onnxruntime.dll" $runtimeDir -Force
Copy-Item "$deps\directml\bin\x64-win\DirectML.dll" $runtimeDir -Force
Copy-Item "$src\data\locale\*.ini" $localeDir -Force
Copy-Item "$src\data\effects\*.effect" $effectsDir -Force

Write-Output "Staged: $dist"
