#!/usr/bin/env bash
# Enlaza la shell en ~/.config/quickshell (lo llama switch-to-hyprintosh.sh). No toca Hyprland.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
config="${XDG_CONFIG_HOME:-$HOME/.config}"
link="$config/quickshell/hyprintosh"

command -v qs >/dev/null || { echo "Falta Quickshell: sudo pacman -S quickshell"; exit 1; }
if [[ -e "$link" && ! -L "$link" ]]; then
  echo "$link ya existe y no es un enlace; no lo toco."
  exit 1
fi

mkdir -p "$config/quickshell" "$config/hyprintosh"
ln -sfn "$repo/shell" "$link"
echo "Instalado. Prueba con: qs -c hyprintosh"
