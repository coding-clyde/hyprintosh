# Biblioteca de copia para los scripts de Hyprintosh (se carga con: . scripts/lib/sync.sh).
# Registra en ~/.config/hyprintosh/manifest el hash de cada archivo que instala. Así:
#   - si el archivo no ha cambiado desde la última instalación, se actualiza sin preguntar;
#   - si lo has editado tú, no se toca: la versión nueva queda en <archivo>.hyprintosh-new y se avisa.
# Nunca borra nada.

HYP_DIR="$HOME/.config/hyprintosh"
HYP_MANIFEST="$HYP_DIR/manifest"
HYP_BACKUP_DIR="$HYP_DIR/backups"
HYP_CHANGED=0
HYP_BACKUP_TAKEN=""

hyp_hash() { sha256sum "$1" | cut -d' ' -f1; }

hyp_manifest_get() {
  [[ -f "$HYP_MANIFEST" ]] || return 0
  awk -F'\t' -v d="$1" '$2 == d { print $1 }' "$HYP_MANIFEST" | tail -n1
}

hyp_manifest_set() {  # hash destino
  mkdir -p "$HYP_DIR"
  touch "$HYP_MANIFEST"
  awk -F'\t' -v d="$2" '$2 != d' "$HYP_MANIFEST" > "$HYP_MANIFEST.tmp" || true
  printf '%s\t%s\n' "$1" "$2" >> "$HYP_MANIFEST.tmp"
  mv "$HYP_MANIFEST.tmp" "$HYP_MANIFEST"
}

# Copia de seguridad de ~/.config/hypr, una vez por ejecución, antes del primer cambio.
hyp_backup_hypr() {
  [[ -n "$HYP_BACKUP_TAKEN" ]] && return 0
  local stamp dir n=1
  stamp="$(date +%Y%m%d-%H%M%S)"
  dir="$HYP_BACKUP_DIR/$stamp"
  while [[ -e "$dir" ]]; do dir="$HYP_BACKUP_DIR/$stamp-$n"; n=$((n+1)); done
  mkdir -p "$dir"
  [[ -d "$HOME/.config/hypr" ]] && cp -a "$HOME/.config/hypr" "$dir/hypr"
  [[ -d "$HOME/.config/noctalia" ]] && cp -a "$HOME/.config/noctalia" "$dir/noctalia"
  HYP_BACKUP_TAKEN="$dir"
  echo "  copia de seguridad: $dir"
}

# sync_file origen destino [modo]
sync_file() {
  local src="$1" dst="$2" mode="${3:-644}" new cur recorded
  new="$(hyp_hash "$src")"
  if [[ -f "$dst" ]]; then
    cur="$(hyp_hash "$dst")"
    if [[ "$cur" == "$new" ]]; then
      hyp_manifest_set "$new" "$dst"
      return 0
    fi
    recorded="$(hyp_manifest_get "$dst")"
    if [[ -z "$recorded" || "$cur" != "$recorded" ]]; then
      # Lo has editado tú: no lo piso. Dejo la versión nueva junto a él para que compares.
      cp -f "$src" "$dst.hyprintosh-new"
      echo "  AVISO: $dst lo has modificado; no lo he cambiado. Versión nueva: $dst.hyprintosh-new"
      return 0
    fi
  fi
  hyp_backup_hypr
  mkdir -p "$(dirname "$dst")"
  install -m "$mode" "$src" "$dst"
  hyp_manifest_set "$new" "$dst"
  HYP_CHANGED=$((HYP_CHANGED+1))
  echo "  instalado: $dst"
}
