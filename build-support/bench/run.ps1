#requires -Version 5.1
param(
    [string]$ModelsDir = 'C:\ProgramData\obs-studio\plugins\obs-backgroundremoval\data\models'
)

$ErrorActionPreference = 'Stop'

$root = Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent
$deps = Join-Path $root 'deps'
$out = Join-Path $root 'build\bench'
New-Item -ItemType Directory -Force $out | Out-Null

$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products * -property installationPath
$vcvars = Join-Path $vs 'VC\Auxiliary\Build\vcvars64.bat'

# A batch file avoids cmd quoting problems with spaces in the paths
$batch = Join-Path $out 'compile.bat'
@(
    '@echo off'
    "call `"$vcvars`" >nul"
    "cl /nologo /std:c++20 /EHsc /O2 /MD /I`"$deps\ort\build\native\include`" /I`"$deps\directml\include`" " +
    "`"$PSScriptRoot\bench.cpp`" /Fo`"$out\bench.obj`" /Fe`"$out\bench.exe`" " +
    "/link `"$deps\ort\runtimes\win-x64\native\onnxruntime.lib`""
) | Set-Content -Encoding oem $batch
cmd /c "`"$batch`""
if ($LASTEXITCODE -ne 0) { throw 'Benchmark compilation failed' }

Copy-Item "$deps\ort\runtimes\win-x64\native\onnxruntime.dll", "$deps\directml\bin\x64-win\DirectML.dll" $out -Force

$models = 'mediapipe', 'selfie_segmentation', 'SINet_Softmax_simple', 'pphumanseg_fp32', 'selfie_multiclass_256x256' |
    ForEach-Object { Join-Path $ModelsDir "$_.with_runtime_opt.ort" }
& "$out\bench.exe" @models
