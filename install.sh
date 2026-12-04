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
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/Pseint2Rap"
BIN_DIR="$HOME/.local/bin"

step() { printf '\033[36m[psc2rap]\033[0m %s\n' "$*"; }
warn() { printf '\033[33m[psc2rap]\033[0m %s\n' "$*"; }
die() { printf '\033[31m[psc2rap]\033[0m %s\n' "$*" >&2; exit 1; }

command -v curl >/dev/null 2>&1 || die "Se necesita curl para descargar."
command -v tar >/dev/null 2>&1 || die "Se necesita tar para extraer."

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
  if curl -fsSL --max-time 120 "$URL" -o "$tmp/pkg.tar.gz"; then
    tar -xzf "$tmp/pkg.tar.gz" -C "$tmp"
    mv "$tmp"/psc2rap-*/* "$INSTALL_DIR/"
    BIN="$INSTALL_DIR/psc2rap"
    chmod +x "$BIN"
  else
    warn "No hay release precompilado para $ASSET."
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

# lanzadores en ~/.local/bin con PSC2RAP_HOME apuntando a los recursos
mkdir -p "$BIN_DIR"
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
