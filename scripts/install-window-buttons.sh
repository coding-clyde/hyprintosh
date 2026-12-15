#!/usr/bin/env bash
# Instala el plugin hyprbars (botones rojo, amarillo y verde) con hyprpm.
# Compila contra tu versión de Hyprland, así que tarda y puede pedir confirmaciones.
set -euo pipefail

missing=()
for tool in hyprpm git cmake meson ninja cpio pkg-config; do
  command -v "$tool" >/dev/null || missing+=("$tool")
done
if ((${#missing[@]})); then
  echo "Faltan: ${missing[*]}"
  echo "Instala: sudo pacman -S --needed git cmake meson ninja cpio pkgconf base-devel"
  exit 1
fi

hyprpm update
hyprpm add https://github.com/hyprwm/hyprland-plugins || true
hyprpm enable hyprbars
echo "Listo. Reinicia Hyprland o ejecuta: hyprpm reload -n && hyprctl reload"
