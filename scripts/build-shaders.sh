#!/usr/bin/env bash
# Compila los shaders GLSL de shell/shaders a .qsb (hace falta qsb de qt6-shadertools).
set -euo pipefail
cd "$(dirname "$0")/../shell/shaders"
QSB=${QSB:-$(command -v qsb || command -v qsb6 || true)}
[ -n "$QSB" ] || { echo "Falta qsb: sudo pacman -S qt6-shadertools"; exit 1; }
for f in *.vert *.frag; do
  "$QSB" --qt6 -o "$f.qsb" "$f"
  echo "compilado $f"
done
