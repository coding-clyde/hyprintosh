#!/usr/bin/env bash
# Integra Hyprintosh en Hyprland y copia la configuración del repo. Idempotente: si ya está
# al día no toca nada; si cambia algo, guarda copia antes (ver scripts/lib/sync.sh).
# Uso: scripts/switch-to-hyprintosh.sh
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
home="${HOME}"
hypr="$home/.config/hypr"
. "$repo/scripts/lib/sync.sh"

[[ -f "$hypr/hyprland.lua" ]] || { echo "No encuentro $hypr/hyprland.lua (hace falta Hyprland >= 0.55 con configuración Lua)."; exit 1; }

echo "Shell y utilidades"
"$repo/scripts/link-shell.sh" >/dev/null
sync_file "$repo/scripts/hyprintosh-msg" "$home/.local/bin/hyprintosh-msg" 755

echo "Configuración de Hyprland"
mkdir -p "$hypr/config"
for f in hyprintosh.lua hyprintosh-binds.lua hyprintosh-bars.lua hyprintosh-glass.lua hyprintosh-liquidglass.lua; do
  [[ -f "$repo/hypr/$f" ]] && sync_file "$repo/hypr/$f" "$hypr/config/$f"
done

echo "Servicio de usuario"
sync_file "$repo/systemd/hyprintosh.service" "$home/.config/systemd/user/hyprintosh.service"
systemctl --user daemon-reload 2>/dev/null || true

# Atajos de CachyOS: que "noctalia msg" pase por el shim (conserva todos los atajos)
binds="$hypr/config/binds.lua"
if [[ -f "$binds" ]] && grep -q '^local noctCall = "noctalia msg "' "$binds"; then
  hyp_backup_hypr
  sed -i "s|^local noctCall = \"noctalia msg \"|local noctCall = \"$home/.local/bin/hyprintosh-msg \"|" "$binds"
  echo "  binds.lua: noctalia msg -> hyprintosh-msg"
fi

# hyprland.lua: cargar Hyprintosh (una sola vez)
if ! grep -q 'require("config.hyprintosh")' "$hypr/hyprland.lua"; then
  hyp_backup_hypr
  printf '\nrequire("config.hyprintosh")\n' >> "$hypr/hyprland.lua"
  echo "  hyprland.lua: añadido require(\"config.hyprintosh\")"
fi

# Noctalia deja de arrancar con Hyprland (no se desinstala)
auto="$hypr/config/autostart.lua"
if [[ -f "$auto" ]] && grep -qE '^[[:space:]]*hl\.exec_cmd\("noctalia"\)' "$auto"; then
  hyp_backup_hypr
  sed -i -E 's|^([[:space:]]*)hl\.exec_cmd\("noctalia"\)|\1-- hl.exec_cmd("noctalia")  -- desactivado por Hyprintosh|' "$auto"
  echo "  autostart.lua: Noctalia desactivado"
fi

if (( HYP_CHANGED > 0 )); then
  echo "Cambios aplicados: $HYP_CHANGED archivo(s)."
else
  echo "Configuración al día: no había nada que cambiar."
fi
cat <<MSG

Para aplicar en la sesión actual:
  hyprctl reload
  systemctl --user restart hyprintosh.service
Para volver atrás: scripts/rollback-hyprintosh.sh
MSG
