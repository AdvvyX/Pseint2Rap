# Instala psc2rap (Pseint2Rap, binario Rust) en Windows.
# Uso: irm https://raw.githubusercontent.com/ZLostTK/Pseint2Rap/main/install.ps1 | iex
#
# Descarga el zip autocontenido del repo publico de releases (binario +
# coord/ + scripts + VERSION); NO necesita acceso al codigo fuente.
# Con $env:PSEINT2RAP_DEV = 1 y acceso al repo privado + cargo, compila desde fuente.

$ErrorActionPreference = "Stop"

$SrcRepo = "ZLostTK/Pseint2Rap-priv"       # privado: solo modo dev
$BinRepo = "ZLostTK/Pseint2Rap"   # publico: binarios
$InstallDir = Join-Path $env:LOCALAPPDATA "Pseint2Rap"
$BinDir = Join-Path $InstallDir "bin"

function Write-Step($msg) { Write-Host "[psc2rap] $msg" -ForegroundColor Cyan }
function Write-Warn2($msg) { Write-Host "[psc2rap] $msg" -ForegroundColor Yellow }

function Add-ToUserPath($dir) {
  $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
  if (-not $userPath) { $userPath = "" }
  $parts = $userPath.Split(';') | Where-Object { $_ -ne "" }
  $already = $parts | Where-Object { $_.TrimEnd('\') -ieq $dir.TrimEnd('\') }
  if ($already) { return $false }
  $newPath = if ($userPath.TrimEnd(';')) { "$($userPath.TrimEnd(';'));$dir" } else { $dir }
  [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
  $env:Path = "$env:Path;$dir"
  return $true
}

$bin = ""

# 1) release precompilado (autocontenido)
$arch = if ([Environment]::Is64BitOperatingSystem) { "x86_64" } else { "" }
if ($arch) {
  $asset = "psc2rap-$arch-windows.zip"
  $url = "https://github.com/$BinRepo/releases/latest/download/$asset"
  $tmpZip = Join-Path $env:TEMP $asset
  $tmpDir = Join-Path $env:TEMP "psc2rap_pkg"
  try {
    if (Test-Path $InstallDir) {
      Write-Step "Reemplazando instalacion existente en $InstallDir"
      Remove-Item -Recurse -Force $InstallDir
    }
    New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
    Write-Step "Descargando $asset (release mas reciente)"
    Invoke-WebRequest -Uri $url -OutFile $tmpZip
    if (Test-Path $tmpDir) { Remove-Item -Recurse -Force $tmpDir }
    Expand-Archive -Path $tmpZip -DestinationPath $tmpDir
    $inner = Get-ChildItem -Path $tmpDir -Directory | Select-Object -First 1
    Copy-Item -Path (Join-Path $inner.FullName '*') -Destination $InstallDir -Recurse -Force
    $bin = Join-Path $InstallDir "psc2rap.exe"
  } catch {
    Write-Warn2 "No hay release precompilado disponible ($($_.Exception.Message))."
  }
}

# 2) modo dev: compilar desde el fuente (requiere acceso al repo privado)
if (-not $bin -or -not (Test-Path $bin)) {
  if ($env:PSEINT2RAP_DEV -eq "1") {
    $cargo = Get-Command cargo -ErrorAction SilentlyContinue
    if (-not $cargo) { throw "PSEINT2RAP_DEV=1 pero cargo no esta instalado (https://rustup.rs)." }
    $git = Get-Command git -ErrorAction SilentlyContinue
    if (-not $git) { throw "PSEINT2RAP_DEV=1 pero git no esta instalado." }
    if (Test-Path (Join-Path $InstallDir ".git")) {
      Write-Step "Actualizando fuente en $InstallDir"
      Push-Location $InstallDir
      try { git pull --ff-only origin main | Out-Host } finally { Pop-Location }
    } else {
      Write-Step "Clonando https://github.com/$SrcRepo.git (modo dev)"
      git clone --depth 1 "https://github.com/$SrcRepo.git" $InstallDir | Out-Host
    }
    Write-Step "Compilando con cargo (release)..."
    Push-Location $InstallDir
    try { cargo build --release } finally { Pop-Location }
    $bin = Join-Path $InstallDir "target\release\psc2rap.exe"
  } else {
    throw "No hay binario precompilado para esta maquina. Compilalo desde el fuente con cargo, o usa `$env:PSEINT2RAP_DEV=1 teniendo acceso al repo privado."
  }
}

& $bin -v
if ($LASTEXITCODE -ne 0) { throw "el binario no arranca" }

# 3) lanzador .cmd con PSC2RAP_HOME apuntando a los recursos
New-Item -ItemType Directory -Force -Path $BinDir | Out-Null
$cmd = @"
@echo off
set "PSC2RAP_HOME=$InstallDir"
"$bin" %*
"@
Set-Content -Path (Join-Path $BinDir "psc2rap.cmd") -Value $cmd -Encoding ASCII
Copy-Item (Join-Path $BinDir "psc2rap.cmd") (Join-Path $BinDir "pseint2rap.cmd") -Force
if (Add-ToUserPath $BinDir) { Write-Step "Agregado $BinDir al PATH de usuario" }

# 4) opcional: dependencias del coordinador IA y del examen (-i / -e)
$coordDir = Join-Path $InstallDir "coord"
if (Test-Path $coordDir) {
  $npm = Get-Command npm -ErrorAction SilentlyContinue
  if ($npm) {
    Write-Step "Instalando dependencias del coordinador (npm install en coord/)"
    Push-Location $coordDir
    try { npm install --no-audit --no-fund | Out-Null; Write-Step "Coordinador listo" }
    catch { Write-Warn2 "npm install fallo; el conversor funciona igual, solo faltara -i/-e" }
    finally { Pop-Location }
  } else {
    Write-Warn2 "npm no encontrado: el conversor funciona igual, pero -i (coordinador) y -e (examen) necesitan 'npm install' en $coordDir"
  }
}

Write-Host ""
Write-Host "Listo. Abre una nueva terminal y ejecuta:" -ForegroundColor Green
Write-Host "  psc2rap --activate AXS-XXXX-XXXX-XXXX   (activar licencia)"
Write-Host "  psc2rap ruta\al\archivo.psc             (convertir)"
Write-Host "  psc2rap -h                              (ayuda completa)"
