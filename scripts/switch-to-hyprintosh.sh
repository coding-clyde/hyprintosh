#!/usr/bin/env bash
# Cambia de Noctalia a Hyprintosh sin borrar nada. Idempotente.
# Uso: scripts/switch-to-hyprintosh.sh [--no-service]
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
home="${HOME}"
hypr="$home/.config/hypr"
store="$home/.config/hyprintosh/backups"
service=1
[[ "${1:-}" == "--no-service" ]] && service=0

[[ -f "$hypr/hyprland.lua" ]] || { echo "No encuentro $hypr/hyprland.lua (hace falta Hyprland >= 0.55 con configuración Lua)."; exit 1; }

# 1. Copia de seguridad (una por ejecución)
stamp="$(date +%Y%m%d-%H%M%S)"
backup="$store/$stamp"
n=1; while [[ -e "$backup" ]]; do backup="$store/$stamp-$n"; n=$((n+1)); done
mkdir -p "$backup"
cp -a "$hypr" "$backup/hypr"
[[ -d "$home/.config/noctalia" ]] && cp -a "$home/.config/noctalia" "$backup/noctalia"
echo "Copia de seguridad: $backup"

# 2. Shell y shim
"$repo/scripts/install.sh"
mkdir -p "$home/.local/bin"
install -m 755 "$repo/scripts/hyprintosh-msg" "$home/.local/bin/hyprintosh-msg"

# 3. Configuración de Hyprland
mkdir -p "$hypr/config"
added=()
for f in hyprintosh.lua hyprintosh-binds.lua hyprintosh-bars.lua hyprintosh-glass.lua hyprintosh-liquidglass.lua; do
  [[ -e "$hypr/config/$f" ]] || added+=("config/$f")
  install -m 644 "$repo/hypr/$f" "$hypr/config/$f"
done
printf '%s\n' "${added[@]:-}" > "$backup/added-files.txt"

# Atajos de CachyOS: que "noctalia msg" pase por el shim (conserva todos los atajos)
binds="$hypr/config/binds.lua"
if [[ -f "$binds" ]] && grep -q '^local noctCall = "noctalia msg "' "$binds"; then
  sed -i "s|^local noctCall = \"noctalia msg \"|local noctCall = \"$home/.local/bin/hyprintosh-msg \"|" "$binds"
  echo "binds.lua: noctalia msg -> hyprintosh-msg"
fi

# hyprland.lua: cargar Hyprintosh (una sola vez)
grep -q 'require("config.hyprintosh")' "$hypr/hyprland.lua" || printf '\nrequire("config.hyprintosh")\n' >> "$hypr/hyprland.lua"

# Noctalia deja de arrancar con Hyprland (no se desinstala)
auto="$hypr/config/autostart.lua"
if [[ -f "$auto" ]] && grep -qE '^[[:space:]]*hl\.exec_cmd\("noctalia"\)' "$auto"; then
  sed -i -E 's|^([[:space:]]*)hl\.exec_cmd\("noctalia"\)|\1-- hl.exec_cmd("noctalia")  -- desactivado por Hyprintosh|' "$auto"
  echo "autostart.lua: Noctalia desactivado"
fi

# 4. Servicio de usuario con reinicio automático
if (( service )); then
  unit="$home/.config/systemd/user/hyprintosh.service"
  mkdir -p "$(dirname "$unit")"
  cat > "$unit" <<UNIT
[Unit]
Description=Hyprintosh (shell de escritorio)
PartOf=graphical-session.target
After=graphical-session.target

[Service]
ExecStart=/usr/bin/env qs -c hyprintosh
Restart=on-failure
RestartSec=2

[Install]
WantedBy=graphical-session.target
UNIT
  systemctl --user daemon-reload 2>/dev/null || true
  systemctl --user enable hyprintosh.service 2>/dev/null || echo "No pude activar el servicio (¿sin sesión systemd?). Lánzalo con: qs -c hyprintosh"
fi

cat <<MSG

Hecho. Para empezar a usarlo:
  1. Cierra Noctalia (pkill -f noctalia): solo puede haber un servidor de notificaciones.
  2. hyprctl reload
  3. systemctl --user start hyprintosh   (o: qs -c hyprintosh)
Para volver atrás: scripts/rollback-hyprintosh.sh
MSG
