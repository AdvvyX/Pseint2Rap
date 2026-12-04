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

function Invoke-Native([scriptblock]$sb) {
  $prev = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  try { & $sb } finally { $ErrorActionPreference = $prev }
}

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

# ── Limpieza de la version vieja (Python/legacy) ────────────────────────────
# Marcas de la instalacion antigua: el paquete pseint2rap\ dentro de la
# carpeta, su pyproject.toml, el shim .ps1 viejo, o el paquete pip del mismo
# nombre. Si existe, se elimina POR COMPLETO antes de instalar el nuevo.
$esLegacy = (Test-Path (Join-Path $InstallDir "pseint2rap")) `
  -or (Test-Path (Join-Path $InstallDir "pyproject.toml")) `
  -or (Test-Path (Join-Path $InstallDir "bin\pseint2rap.ps1"))
if (-not $esLegacy) {
  $pyCmd = Get-Command python -ErrorAction SilentlyContinue
  if (-not $pyCmd) { $pyCmd = Get-Command python3 -ErrorAction SilentlyContinue }
  if (-not $pyCmd) {
    $py = Get-Command py -ErrorAction SilentlyContinue
    if ($py) { $pyCmd = $py }
  }
  if ($pyCmd) {
    $pipOut = Invoke-Native { & $pyCmd.Source -m pip show pseint2rap 2>$null }
    if ($LASTEXITCODE -eq 0 -and $pipOut) { $esLegacy = $true }
  }
}
if ($esLegacy) {
  Write-Step "Detectada una instalacion anterior de pseint2rap (Python); eliminandola por completo"
  if (Test-Path $InstallDir) { Remove-Item -Recurse -Force $InstallDir }
  if ($pyCmd) {
    Invoke-Native { & $pyCmd.Source -m pip uninstall -y pseint2rap 2>$null } | Out-Null
    Write-Step "Paquete pip 'pseint2rap' desinstalado (si existia)"
  }
}

$bin = ""

# 1) release precompilado (autocontenido)
$arch = if ([Environment]::Is64BitOperatingSystem) { "x86_64" } else { "" }
if ($arch) {
  $asset = "psc2rap-windows-$arch.zip"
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
    # la URL latest/download puede dar 404 unos minutos tras subir/reemplazar
    # un asset (cache del CDN): se reintenta y hay fallback por tag exacto.
    $urls = @(
      "https://github.com/$BinRepo/releases/latest/download/$asset"
    )
    try {
      $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$BinRepo/releases/latest" -TimeoutSec 15
      if ($rel.tag_name) {
        $urls += "https://github.com/$BinRepo/releases/download/$($rel.tag_name)/$asset"
      }
    } catch { Write-Warn2 "No pude consultar la API de releases; solo reintento directo." }
    $ok = $false
    $ultimoError = $null
    foreach ($u in $urls) {
      for ($i = 1; $i -le 3 -and -not $ok; $i++) {
        try {
          Write-Step "Descarga (intento $i): $u"
          Invoke-WebRequest -Uri $u -OutFile $tmpZip -UseBasicParsing
          $ok = $true
        } catch {
          $ultimoError = $_.Exception.Message
          Write-Warn2 "fallo: $ultimoError"
          Start-Sleep -Seconds (3 * $i)
        }
      }
      if ($ok) { break }
    }
    if (-not $ok) {
      throw "no se pudo descargar el asset. Descargalo a mano desde https://github.com/$BinRepo/releases/latest y descomprimelo en $InstallDir (ultimo error: $ultimoError)"
    }
    $tmpDir = Join-Path $env:TEMP "psc2rap_pkg"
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
      try {
        Invoke-Native { git pull --ff-only origin main | Out-Host }
        if ($LASTEXITCODE -ne 0) { throw "git pull fallo (codigo $LASTEXITCODE)" }
      } finally { Pop-Location }
    } else {
      Write-Step "Clonando https://github.com/$SrcRepo.git (modo dev)"
      Invoke-Native { git clone --depth 1 "https://github.com/$SrcRepo.git" $InstallDir | Out-Host }
      if ($LASTEXITCODE -ne 0) { throw "git clone fallo (codigo $LASTEXITCODE)" }
    }
    Write-Step "Compilando con cargo (release)..."
    Push-Location $InstallDir
    try {
      Invoke-Native { cargo build --release }
      if ($LASTEXITCODE -ne 0) { throw "cargo build fallo (codigo $LASTEXITCODE)" }
    } finally { Pop-Location }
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
    try {
      Invoke-Native { npm install --no-audit --no-fund | Out-Null }
      if ($LASTEXITCODE -ne 0) { throw "npm exit $LASTEXITCODE" }
      Write-Step "Coordinador listo"
    }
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
