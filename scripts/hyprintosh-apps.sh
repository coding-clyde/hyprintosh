#!/usr/bin/env bash
# Lanzadores de las apps de Hyprintosh (Finder, Notas, Galería, Visor, Ajustes, Monitor de actividad).
#   scripts/hyprintosh-apps.sh list                 muestra cuáles están instaladas
#   scripts/hyprintosh-apps.sh remove <nombre>      quita un lanzador (lo aparta, no lo borra)
#   scripts/hyprintosh-apps.sh install <nombre>     lo vuelve a instalar
#   scripts/hyprintosh-apps.sh sync                 instala los que no hayas quitado (lo usa el instalador)
# Los nombres son los de desktop/*.desktop sin el prefijo "hyprintosh-", p. ej. finder, notes, pdf.
set -euo pipefail

repo="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"   # readlink: funciona también desde el enlace de ~/.local/bin
. "$repo/scripts/lib/sync.sh"

apps_dir="$HOME/.local/share/applications"
removed_list="$HYP_DIR/apps-removed"
mkdir -p "$apps_dir" "$HYP_DIR" "$HOME/.local/bin"
touch "$removed_list"
# Enlace para que Ajustes llame a este script sin conocer la ruta del repo.
ln -sfn "$repo/scripts/hyprintosh-apps.sh" "$HOME/.local/bin/hyprintosh-apps"

all_apps() { for f in "$repo"/desktop/hyprintosh-*.desktop; do b="$(basename "$f" .desktop)"; echo "${b#hyprintosh-}"; done; }
is_removed() { grep -qxF "$1" "$removed_list"; }

install_app() {
  local app="$1"
  local src="$repo/desktop/hyprintosh-$app.desktop"
  [[ -f "$src" ]] || { echo "No conozco la app «$app»."; return 1; }
  # Al reinstalar se quita de la lista de retiradas, así el instalador vuelve a incluirla.
  grep -vxF "$app" "$removed_list" > "$removed_list.tmp" || true
  mv "$removed_list.tmp" "$removed_list"
  render_and_sync "$src" "$apps_dir/hyprintosh-$app.desktop"
}

remove_app() {
  local app="$1"
  local dst="$apps_dir/hyprintosh-$app.desktop"
  is_removed "$app" || echo "$app" >> "$removed_list"
  if [[ -e "$dst" ]]; then
    local keep="$HYP_BACKUP_DIR/apps/$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$keep"
    mv "$dst" "$keep/"
    echo "  quitado: $app (lanzador guardado en $keep)"
  else
    echo "  $app ya no estaba instalada"
  fi
  update-desktop-database "$apps_dir" >/dev/null 2>&1 || true
}

# Icon=<nombre> pasa a ruta absoluta si existe assets/app-icons/<nombre>.svg (iconos propios de Hyprintosh).
render_and_sync() {
  local src="$1" dst="$2" tmp line name
  tmp="$(mktemp)"
  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" == Icon=* ]]; then
      name="${line#Icon=}"
      if [[ -f "$repo/assets/app-icons/$name.svg" ]]; then
        line="Icon=$repo/assets/app-icons/$name.svg"
      fi
    fi
    printf '%s\n' "$line"
  done < "$src" > "$tmp"
  sync_file "$tmp" "$dst"
  rm -f "$tmp"
}

case "${1:-list}" in
  list)
    for app in $(all_apps); do
      if [[ -f "$apps_dir/hyprintosh-$app.desktop" ]]; then echo "instalada  $app"; else echo "quitada    $app"; fi
    done ;;
  remove)  remove_app "${2:?indica la app}" ;;
  install) install_app "${2:?indica la app}"; update-desktop-database "$apps_dir" >/dev/null 2>&1 || true ;;
  sync)
    for app in $(all_apps); do
      dst="$apps_dir/hyprintosh-$app.desktop"
      # Si lo borraste a mano (estaba en el manifiesto y ya no existe), cuenta como quitada.
      if [[ ! -e "$dst" && -n "$(hyp_manifest_get "$dst")" ]]; then
        is_removed "$app" || echo "$app" >> "$removed_list"
      fi
      is_removed "$app" && continue
      render_and_sync "$repo/desktop/hyprintosh-$app.desktop" "$apps_dir/hyprintosh-$app.desktop"
    done
    update-desktop-database "$apps_dir" >/dev/null 2>&1 || true ;;
  *) echo "Uso: $0 list | remove <app> | install <app> | sync"; exit 1 ;;
esac
