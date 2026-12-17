#!/usr/bin/env bash
# Aplica el tema de iconos WhiteSur y el cursor WhiteSur si están instalados. No cambia el modo oscuro
# ni nada que no sea iconos y cursor. Idempotente.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
. "$repo/scripts/lib/sync.sh"

icons_root="${HYP_ICONS_ROOT:-/usr/share/icons}"   # HYP_ICONS_ROOT solo para pruebas
icon_theme=""
for t in WhiteSur WhiteSur-dark WhiteSur-light; do
  [[ -d "$icons_root/$t" ]] && { icon_theme="$t"; break; }
done
cursor_theme=""
for d in "$icons_root"/*WhiteSur*/cursors; do
  [[ -d "$d" ]] && { cursor_theme="$(basename "$(dirname "$d")")"; break; }
done

if [[ -z "$icon_theme" && -z "$cursor_theme" ]]; then
  echo "WhiteSur no está instalado (whitesur-icon-theme / whitesur-cursor-theme-git); lo dejo como está."
  exit 0
fi

# Nombres de icono que usan las apps de Hyprintosh: avisa de los que el tema no trae (la shell dibuja una ficha con inicial).
if [[ -n "$icon_theme" ]]; then
  for name in system-file-manager accessories-text-editor folder-pictures application-pdf preferences-system utilities-system-monitor folder user-trash; do
    find "$icons_root/$icon_theme" -name "$name.*" -print -quit 2>/dev/null | grep -q . || echo "  aviso: el tema $icon_theme no trae el icono «$name»"
  done
fi

if [[ -n "$icon_theme" ]] && command -v gsettings >/dev/null; then
  gsettings set org.gnome.desktop.interface icon-theme "$icon_theme" 2>/dev/null || true
  echo "Tema de iconos: $icon_theme"
fi

if [[ -n "$cursor_theme" ]]; then
  if command -v gsettings >/dev/null; then
    gsettings set org.gnome.desktop.interface cursor-theme "$cursor_theme" 2>/dev/null || true
  fi
  # Cursor para X11 y apps sin GTK/Qt: ~/.icons/default
  idx="$HOME/.icons/default/index.theme"
  if [[ ! -f "$idx" ]]; then
    mkdir -p "$(dirname "$idx")"
    printf '[Icon Theme]\nName=Default\nInherits=%s\n' "$cursor_theme" > "$idx"
  fi
  # Cursor para Hyprland (variable de entorno al arrancar), generado desde aquí
  tmp="$(mktemp)"
  cat > "$tmp" <<LUA
-- Generado por scripts/install-icons.sh: cursor WhiteSur para Hyprland.
hl.env("XCURSOR_THEME", "$cursor_theme")
hl.env("XCURSOR_SIZE", "24")
LUA
  sync_file "$tmp" "$HOME/.config/hypr/config/hyprintosh-cursor.lua"
  rm -f "$tmp"
  echo "Cursor: $cursor_theme"
fi
