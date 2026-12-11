#!/bin/sh
# =============================================================================
# copia.sh: copia de seguridad verificable de JuliaDo en iCloud Drive
#
#   sh scripts/copia.sh            crea la copia del día y la verifica
#   sh scripts/copia.sh --comprobar verifica la última copia sin crear otra
#
# Guarda en «iCloud Drive/Claude/juliado/copias/AAAA-MM-DD/»:
#   - juliado.bundle    el repositorio completo (todas las ramas, también lo que aún no
#                       se ha subido a GitHub), con `git bundle`;
#   - progreso.tar.gz   el registro de aprendizaje (ficheros de eventos de cada equipo).
# Comprueba las dos piezas al crearlas y conserva las 10 copias más recientes.
#
# Restaurar:
#   git clone ".../copias/AAAA-MM-DD/juliado.bundle" juliado
#   tar -xzf ".../copias/AAAA-MM-DD/progreso.tar.gz" -C ".../Claude/juliado/"
#
# Sin dependencias: git, tar y sh. No copia datos/privados/ ni docs/ (no están en git).
# =============================================================================
set -eu

ICLOUD="$HOME/Library/Mobile Documents/com~apple~CloudDocs/Claude/juliado"
COPIAS="${JULIADO_COPIAS:-$ICLOUD/copias}"
PROGRESO="${JULIADO_PROGRESO:-$ICLOUD/progreso}"
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
CONSERVAR=10

comprobar() {
  d="$1"
  git bundle verify -q "$d/juliado.bundle" >/dev/null 2>&1 \
    || { echo "✗ $d/juliado.bundle no se puede verificar"; return 1; }
  ramas=$(git bundle list-heads "$d/juliado.bundle" | wc -l | tr -d ' ')
  if [ -f "$d/progreso.tar.gz" ]; then
    n=$(tar -tzf "$d/progreso.tar.gz" | grep -c '\.tsv$' || true)
    echo "✓ $(basename "$d"): repositorio con $ramas referencias y $n ficheros de eventos"
  else
    echo "✓ $(basename "$d"): repositorio con $ramas referencias (sin registro de progreso)"
  fi
}

if [ "${1:-}" = "--comprobar" ]; then
  ultima=$(ls -d "$COPIAS"/????-??-?? 2>/dev/null | tail -1)
  [ -n "$ultima" ] || { echo "No hay copias en $COPIAS"; exit 1; }
  comprobar "$ultima"
  exit $?
fi

dia=$(date +%Y-%m-%d)
dest="$COPIAS/$dia"
mkdir -p "$dest"

git -C "$RAIZ" bundle create -q "$dest/juliado.bundle.tmp" --all
mv "$dest/juliado.bundle.tmp" "$dest/juliado.bundle"

if [ -d "$PROGRESO" ]; then
  tar -czf "$dest/progreso.tar.gz.tmp" -C "$(dirname "$PROGRESO")" "$(basename "$PROGRESO")"
  mv "$dest/progreso.tar.gz.tmp" "$dest/progreso.tar.gz"
fi

comprobar "$dest"

# Conserva las $CONSERVAR copias más recientes (borra solo carpetas con nombre de fecha)
total=$(ls -d "$COPIAS"/????-??-?? | wc -l | tr -d ' ')
if [ "$total" -gt "$CONSERVAR" ]; then
  ls -d "$COPIAS"/????-??-?? | sort | head -n $((total - CONSERVAR)) | while read -r vieja; do
    rm -rf "$vieja"
  done
fi
