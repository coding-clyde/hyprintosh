#!/usr/bin/env bash
# Instala el plugin hyprglass (Liquid Glass real: blur, refracción, especular) con hyprpm.
# Compila contra tu versión exacta de Hyprland. Si falla, Hyprintosh sigue funcionando con el desenfoque normal.
set -euo pipefail

missing=()
for tool in hyprpm git cmake ninja pkg-config; do
  command -v "$tool" >/dev/null || missing+=("$tool")
done
if ((${#missing[@]})); then
  echo "Faltan: ${missing[*]}"
  echo "Instala: sudo pacman -S --needed git cmake ninja pkgconf base-devel"
  exit 1
fi

echo "Hyprland: $(hyprctl version 2>/dev/null | head -1 || echo 'no está en ejecución')"
hyprpm update
if ! hyprpm list 2>/dev/null | grep -qi hyprglass; then
  hyprpm add https://github.com/hyprnux/hyprglass
fi
hyprpm enable hyprglass
hyprpm reload -n || true
hyprctl reload || true

echo
echo "Comprobación:"
hyprctl hyprglass status 2>&1 || echo "hyprglass no responde: mira 'hyprctl plugin list' (puede estar en pausa si no coincide la versión de Hyprland)."
hyprctl configerrors 2>&1 | head -20
