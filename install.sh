#!/usr/bin/env bash
# Instala psc2rap (Pseint2Rap, binario Rust) en Linux/macOS.
# Uso: curl -fsSL https://raw.githubusercontent.com/ZLostTK/Pseint2Rap/main/install.sh | bash
#
# Descarga el tarball autocontenido del repo publico de releases (binario +
# coord/ + scripts de RAPTOR + VERSION); NO necesita acceso al codigo fuente.
# Con PSEINT2RAP_DEV=1 y acceso al repo privado + cargo, compila desde fuente.
set -euo pipefail

SRC_REPO="ZLostTK/Pseint2Rap-priv"        # privado: solo para el modo dev
BIN_REPO="ZLostTK/Pseint2Rap"    # publico: binarios
BIN_REPO_DL="https://github.com/$BIN_REPO/releases/download"
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/Pseint2Rap"
BIN_DIR="$HOME/.local/bin"

step() { printf '\033[36m[psc2rap]\033[0m %s\n' "$*"; }
warn() { printf '\033[33m[psc2rap]\033[0m %s\n' "$*"; }
die() { printf '\033[31m[psc2rap]\033[0m %s\n' "$*" >&2; exit 1; }

command -v curl >/dev/null 2>&1 || die "Se necesita curl para descargar."
command -v tar >/dev/null 2>&1 || die "Se necesita tar para extraer."

# ── Limpieza de la version vieja (Python/legacy) ────────────────────────────
# Marcas de la instalacion antigua: el paquete pseint2rap/ dentro de la
# carpeta, su pyproject.toml, o el paquete pip del mismo nombre. Si existe,
# se elimina POR COMPLETO (carpeta + paquete pip) antes de instalar el nuevo.
es_legacy=0
if [ -d "$INSTALL_DIR/pseint2rap" ] || [ -f "$INSTALL_DIR/pyproject.toml" ] \
   || [ -f "$INSTALL_DIR/pseint2rap.py" ]; then
  es_legacy=1
fi
if command -v python3 >/dev/null 2>&1 \
   && python3 -m pip show pseint2rap >/dev/null 2>&1; then
  es_legacy=1
fi
if [ "$es_legacy" = "1" ]; then
  step "Detectada una instalacion anterior de pseint2rap (Python); eliminandola por completo"
  rm -rf "$INSTALL_DIR"
  if command -v python3 >/dev/null 2>&1; then
    python3 -m pip uninstall -y pseint2rap >/dev/null 2>&1 \
      || python3 -m pip uninstall -y --break-system-packages pseint2rap >/dev/null 2>&1 \
      || true
    # barrido final SOLO en el site-packages del usuario: si pip no pudo
    # (metadatos rotos, PEP 668), se borra a mano. Nunca se toca lo que
    # import resuelva fuera del user-site (una instalacion editable apunta
    # al codigo fuente y borraria el proyecto).
    if python3 -m pip show pseint2rap >/dev/null 2>&1; then
      python3 - <<'PYSWEEP'
import glob, os, shutil, site
sp = site.getusersitepackages()
for p in glob.glob(os.path.join(sp, "pseint2rap*")):
    if os.path.isdir(p):
        shutil.rmtree(p, ignore_errors=True)
    else:
        try:
            os.remove(p)
        except OSError:
            pass
PYSWEEP
    fi
    step "Paquete pip 'pseint2rap' desinstalado (si existia)"
  fi
fi

os_arch() {
  local os arch
  os="$(uname -s)"; arch="$(uname -m)"
  case "$os" in
    Linux) os="linux" ;;
    Darwin) os="macos" ;;
    *) return 1 ;;
  esac
  case "$arch" in
    x86_64|amd64) arch="x86_64" ;;
    aarch64|arm64) arch="aarch64" ;;
    *) return 1 ;;
  esac
  printf 'psc2rap-%s-%s' "$os" "$arch"
}

ASSET="$(os_arch || true)"
BIN=""

if [ -n "${ASSET:-}" ]; then
  # ultima version: la API de releases redirige a latest/download/<asset>
  URL="https://github.com/$BIN_REPO/releases/latest/download/$ASSET.tar.gz"
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  if [ -d "$INSTALL_DIR" ]; then
    step "Reemplazando instalacion existente en $INSTALL_DIR"
    rm -rf "$INSTALL_DIR"
  fi
  mkdir -p "$INSTALL_DIR"
  step "Descargando $ASSET.tar.gz (release mas reciente)"
  # la URL latest/download puede dar 404 unos minutos tras subir/reemplazar
  # un asset (cache del CDN): se reintenta y hay fallback por tag exacto.
  URLS="$URL"
  # tag exacto como fallback (la URL latest puede estar cacheada en 404)
  REL_JSON="$(curl -fsSL --max-time 15 https://api.github.com/repos/$BIN_REPO/releases/latest 2>/dev/null)"
  TAG=""
  if [ -n "$REL_JSON" ]; then
    TAG="$(printf '%s' "$REL_JSON" | grep -o '"tag_name": *"[^"]*"' | head -1 | sed 's/.*: *"//; s/"//')"
  fi
  if [ -n "$TAG" ]; then
    URLS="$URLS https://github.com/$BIN_REPO/releases/download/$TAG/$ASSET.tar.gz"
  fi
  BIN=""
  for u in $URLS; do
    # reconstruir la URL por tag (necesita el formato completo)
    case "$u" in
      http*) url="$u" ;;
      *) url="https://github.com/$u" ;;
    esac
    i=1
    while [ $i -le 3 ]; do
      step "Descarga (intento $i): $url"
      if curl -fsSL --max-time 120 "$url" -o "$tmp/pkg.tar.gz"; then
        tar -xzf "$tmp/pkg.tar.gz" -C "$tmp" && break 2
      fi
      warn "fallo la descarga; reintentando..."
      sleep $((3 * i))
      i=$((i + 1))
    done
  done
  if [ -f "$tmp/pkg.tar.gz" ] && tar -tzf "$tmp/pkg.tar.gz" >/dev/null 2>&1; then
    rm -rf "$INSTALL_DIR"
    mkdir -p "$INSTALL_DIR"
    tar -xzf "$tmp/pkg.tar.gz" -C "$tmp"
    mv "$tmp"/psc2rap-*/* "$INSTALL_DIR/"
    BIN="$INSTALL_DIR/psc2rap"
    chmod +x "$BIN"
  else
    warn "No hay release precompilado para $ASSET. Descargalo a mano desde https://github.com/$BIN_REPO/releases/latest"
  fi
fi

if [ -z "$BIN" ]; then
  if [ "${PSEINT2RAP_DEV:-}" = "1" ] && command -v cargo >/dev/null 2>&1; then
    # modo desarrollador: compilar desde el fuente (requiere acceso al repo privado)
    if [ -d "$INSTALL_DIR/.git" ] && command -v git >/dev/null 2>&1; then
      step "Actualizando fuente en $INSTALL_DIR"
      git -C "$INSTALL_DIR" pull --ff-only origin main
    elif [ -d "$INSTALL_DIR" ]; then
      rm -rf "$INSTALL_DIR"
    fi
    if [ ! -d "$INSTALL_DIR" ]; then
      step "Clonando https://github.com/$SRC_REPO.git (modo dev)"
      git clone --depth 1 "https://github.com/$SRC_REPO.git" "$INSTALL_DIR"
    fi
    step "Compilando con cargo (release)..."
    (cd "$INSTALL_DIR" && cargo build --release)
    BIN="$INSTALL_DIR/target/release/psc2rap"
  else
    die "No hay binario precompilado para esta maquina. Compilalo desde el fuente con cargo, o exporta PSEINT2RAP_DEV=1 teniendo acceso al repo privado."
  fi
fi

"$BIN" -v || die "el binario no arranca"

# lanzadores en ~/.local/bin con PSC2RAP_HOME apuntando a los recursos.
# Se eliminan los anteriores ANTES de escribir: la instalacion Python-era
# dejaba psc2rap como symlink -> pseint2rap (archivo), y escribir a traves
# del symlink crea un loop psc2rap -> pseint2rap -> psc2rap.
mkdir -p "$BIN_DIR"
rm -f "$BIN_DIR/psc2rap" "$BIN_DIR/pseint2rap"
cat > "$BIN_DIR/psc2rap" <<WRAP
#!/usr/bin/env bash
set -euo pipefail
export PSC2RAP_HOME="$INSTALL_DIR"
exec "$BIN" "\$@"
WRAP
chmod +x "$BIN_DIR/psc2rap"
ln -sf psc2rap "$BIN_DIR/pseint2rap"

case ":$PATH:" in
  *":$BIN_DIR:"*) step "$BIN_DIR ya esta en PATH" ;;
  *)
    export PATH="$BIN_DIR:$PATH"
    line='export PATH="$HOME/.local/bin:$PATH"'
    for rc in "$HOME/.bashrc" "$HOME/.zshrc" "$HOME/.profile"; do
      if [ -f "$rc" ] && ! grep -Fqx "$line" "$rc"; then
        printf '\n%s\n' "$line" >> "$rc"
        step "Agregado $BIN_DIR a PATH en $rc"
      fi
    done
    if [ ! -f "$HOME/.bashrc" ] && [ ! -f "$HOME/.zshrc" ] && [ ! -f "$HOME/.profile" ]; then
      printf '%s\n' "$line" >> "$HOME/.profile"
      step "Agregado $BIN_DIR a PATH en ~/.profile"
    fi
    ;;
esac

# opcional: dependencias del coordinador IA y del examen (-i / -e)
if [ -d "$INSTALL_DIR/coord" ]; then
  if command -v npm >/dev/null 2>&1; then
    step "Instalando dependencias del coordinador (npm install en coord/)"
    (cd "$INSTALL_DIR/coord" && npm install --no-audit --no-fund >/dev/null 2>&1) \
      && step "Coordinador listo" \
      || warn "npm install fallo; el conversor funciona igual, solo faltara -i/-e (reinstalalas con 'npm install' en $INSTALL_DIR/coord)"
  else
    warn "npm no encontrado: el conversor funciona igual, pero -i (coordinador) y -e (examen) necesitan 'npm install' en $INSTALL_DIR/coord"
  fi
fi

printf '\n\033[32mListo.\033[0m Abre una nueva terminal y ejecuta:\n'
printf '  psc2rap --activate AXS-XXXX-XXXX-XXXX   (activar licencia)\n'
printf '  psc2rap ruta/al/archivo.psc             (convertir)\n'
printf '  psc2rap -h                              (ayuda completa)\n'
warn "Si la terminal actual no reconoce 'psc2rap', ejecuta: export PATH=\"\$HOME/.local/bin:\$PATH\""
