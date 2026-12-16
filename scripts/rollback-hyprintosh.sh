#!/usr/bin/env bash
# Deshace switch-to-hyprintosh.sh con la última copia de seguridad. No borra nada: lo retirado se guarda en removed/.
set -euo pipefail

home="${HOME}"
hypr="$home/.config/hypr"
store="$home/.config/hyprintosh/backups"
# La copia más antigua es la del estado original (las siguientes ya incluyen los cambios)
last="$(ls -1d "$store"/* 2>/dev/null | sort | head -n1 || true)"
last="${last%/}"
[[ -n "$last" && -d "$last/hypr" ]] || { echo "No hay copias de seguridad en $store"; exit 1; }

systemctl --user disable --now hyprintosh.service 2>/dev/null || true
rm -f "$home/.config/systemd/user/hyprintosh.service"

removed="$last/removed"
mkdir -p "$removed"
# Archivos añadidos por el cambio: se apartan, no se borran
while IFS= read -r rel; do
  [[ -n "$rel" && -e "$hypr/$rel" ]] && mv "$hypr/$rel" "$removed/$(basename "$rel")"
done < "$last/added-files.txt"

# Restaurar los archivos que existían (binds, autostart, hyprland.lua...)
cp -a "$last/hypr/." "$hypr/"
echo "Restaurado desde $last"
echo "Reinicia Noctalia (noctalia &) y ejecuta: hyprctl reload"
