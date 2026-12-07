#requires -Version 5.1
# Installs the staged DirectML build over the official 1.4.1 plugin. Use -Restore to undo.
param(
    [string]$Target = 'C:\ProgramData\obs-studio\plugins\obs-backgroundremoval',
    [switch]$Restore
)

$ErrorActionPreference = 'Stop'

$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$dist = Join-Path $root 'dist\obs-backgroundremoval'
# Kept outside the OBS plugins folder so OBS never loads it
$backup = Join-Path $root 'backup\obs-backgroundremoval'

if (Get-Process obs64 -ErrorAction SilentlyContinue) { throw 'Feche o OBS antes de continuar.' }
if (-not (Test-Path $Target)) { throw "Plugin não encontrado em $Target" }

$dll = 'bin\64bit\obs-backgroundremoval.dll'
$runtime = Join-Path $Target 'bin\64bit\obs-backgroundremoval'

if ($Restore) {
    if (-not (Test-Path "$backup\$dll")) { throw "Backup não encontrado em $backup" }
    Copy-Item "$backup\$dll" "$Target\$dll" -Force
    Copy-Item "$backup\data\locale\*.ini" "$Target\data\locale" -Force
    if (Test-Path "$backup\data\effects") { Copy-Item "$backup\data\effects\*.effect" "$Target\data\effects" -Force }
    if (Test-Path $runtime) { Remove-Item $runtime -Recurse -Force -Confirm:$false }
    Write-Output 'Plugin original restaurado.'
    return
}

if (-not (Test-Path "$dist\$dll")) { throw 'Execute build.ps1 antes de instalar.' }

# Never overwrite an existing backup: it holds the official files
if (-not (Test-Path "$backup\$dll")) {
    New-Item -ItemType Directory -Force "$backup\bin\64bit", "$backup\data\locale" | Out-Null
    Copy-Item "$Target\$dll" "$backup\$dll"
    if (Test-Path "$Target\data\locale") { Copy-Item "$Target\data\locale\*.ini" "$backup\data\locale" }
}

# Separate check: backups made before the effects were replaced do not contain them
if (-not (Test-Path "$backup\data\effects")) {
    New-Item -ItemType Directory -Force "$backup\data\effects" | Out-Null
    Copy-Item "$Target\data\effects\*.effect" "$backup\data\effects"
}

New-Item -ItemType Directory -Force $runtime, "$Target\data\locale", "$Target\data\effects" | Out-Null
Copy-Item "$dist\data\effects\*.effect" "$Target\data\effects" -Force
Copy-Item "$dist\$dll" "$Target\$dll" -Force
Copy-Item "$dist\bin\64bit\obs-backgroundremoval\*.dll" $runtime -Force
Copy-Item "$dist\data\locale\*.ini" "$Target\data\locale" -Force

Write-Output "Instalado em $Target. Backup em $backup"
