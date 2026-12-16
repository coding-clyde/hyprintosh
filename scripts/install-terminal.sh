#!/usr/bin/env bash
# Aplica el estilo de terminal de Hyprintosh. Hace copia de kitty.conf y ~/.bashrc/.zshrc antes de tocarlos.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
home="$HOME"
conf="$home/.config/kitty"
stamp="$(date +%Y%m%d-%H%M%S)"
backup="$home/.config/hyprintosh/backups/terminal-$stamp"
mkdir -p "$conf" "$home/.local/bin" "$backup"

command -v kitty >/dev/null || echo "Aviso: kitty no está instalado (sudo pacman -S kitty). Se prepara la configuración igualmente."

[[ -f "$conf/kitty.conf" ]] && cp -a "$conf/kitty.conf" "$backup/kitty.conf"
install -m 644 "$repo/terminal/hyprintosh.conf" "$conf/hyprintosh.conf"
touch "$conf/kitty.conf"
grep -qxF 'include hyprintosh.conf' "$conf/kitty.conf" || printf '\ninclude hyprintosh.conf\n' >> "$conf/kitty.conf"

install -m 755 "$repo/terminal/hyprintosh-fetch" "$home/.local/bin/hyprintosh-fetch"
line='[[ $- == *i* && -n "$KITTY_WINDOW_ID" ]] && command -v hyprintosh-fetch >/dev/null && hyprintosh-fetch'
for rc in "$home/.bashrc" "$home/.zshrc"; do
  [[ -f "$rc" ]] || continue
  cp -a "$rc" "$backup/$(basename "$rc")"
  grep -qF 'hyprintosh-fetch' "$rc" || printf '\n# Hyprintosh: mini fetch al abrir kitty (HYPRINTOSH_NO_FETCH=1 lo desactiva)\n%s\n' "$line" >> "$rc"
done
echo "Listo. Copias en $backup. Asegúrate de que ~/.local/bin está en el PATH."
