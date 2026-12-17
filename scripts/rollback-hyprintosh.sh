#!/usr/bin/env bash
# Deshace switch-to-hyprintosh.sh con la última copia de seguridad. No borra nada: lo retirado se guarda en removed/.
set -euo pipefail

home="${HOME}"
hypr="$home/.config/hypr"
store="$home/.config/hyprintosh/backups"
# La copia más antigua es la del estado original (las siguientes ya incluyen los cambios)
last="$(ls -1d "$store"/[0-9]* 2>/dev/null | sort | head -n1 || true)"
last="${last%/}"
[[ -n "$last" && -d "$last/hypr" ]] || { echo "No hay copias de seguridad en $store"; exit 1; }

systemctl --user disable --now hyprintosh.service 2>/dev/null || true
if [[ -f "$home/.config/systemd/user/hyprintosh.service" ]]; then
  mkdir -p "$last/removed"
  mv "$home/.config/systemd/user/hyprintosh.service" "$last/removed/"
fi

removed="$last/removed"
mkdir -p "$removed"
# Archivos de Hyprintosh que no existían en la copia: se apartan, no se borran
for f in "$hypr"/config/hyprintosh*.lua; do
  [[ -e "$f" ]] || continue
  [[ -e "$last/hypr/config/$(basename "$f")" ]] || mv "$f" "$removed/$(basename "$f")"
done

# Restaurar los archivos que existían (binds, autostart, hyprland.lua...)
cp -a "$last/hypr/." "$hypr/"
echo "Restaurado desde $last"
echo "Reinicia Noctalia (noctalia &) y ejecuta: hyprctl reload"
