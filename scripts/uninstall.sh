#!/usr/bin/env bash
# Quita Hyprintosh de la configuración. No borra nada: lo que retira se mueve a
# ~/.config/hyprintosh/uninstalled-<fecha>/. Tus ajustes, notas, copias de seguridad y
# paquetes instalados se quedan como están.
#   scripts/uninstall.sh          muestra lo que haría
#   scripts/uninstall.sh --yes    lo hace
set -euo pipefail

home="$HOME"
hypr="$home/.config/hypr"
stamp="$(date +%Y%m%d-%H%M%S)"
dest="$home/.config/hyprintosh/uninstalled-$stamp"
apply=0
[[ "${1:-}" == "--yes" ]] && apply=1

# Lista de lo que se tocaría (mismas comprobaciones que abajo)
plan=()
add() { plan+=("$1"); }
[[ -f "$home/.config/systemd/user/hyprintosh.service" ]] && add "servicio hyprintosh.service (se detiene y se aparta)"
[[ -f "$hypr/hyprland.lua" ]] && grep -q 'require("config.hyprintosh")' "$hypr/hyprland.lua" && add "require(\"config.hyprintosh\") de hyprland.lua"
compgen -G "$hypr/config/hyprintosh*.lua" >/dev/null && add "config/hyprintosh*.lua de Hyprland"
[[ -L "$home/.config/quickshell/hyprintosh" ]] && add "enlace ~/.config/quickshell/hyprintosh"
compgen -G "$home/.local/share/applications/hyprintosh-*.desktop" >/dev/null && add "lanzadores de las apps de Hyprintosh"
[[ -e "$home/.local/bin/hyprintosh-msg" ]] && add "~/.local/bin/hyprintosh-msg"
[[ -e "$home/.local/bin/hyprintosh-fetch" ]] && add "~/.local/bin/hyprintosh-fetch"
[[ -L "$home/.local/bin/hyprintosh-apps" ]] && add "~/.local/bin/hyprintosh-apps"
[[ -f "$home/.config/kitty/kitty.conf" ]] && grep -qxF 'include hyprintosh.conf' "$home/.config/kitty/kitty.conf" && add "include de kitty.conf (kitty vuelve a su configuración)"
[[ -e "$home/.config/kitty/hyprintosh.conf" ]] && add "~/.config/kitty/hyprintosh.conf"
[[ -e "$home/.config/fish/conf.d/hyprintosh.fish" ]] && add "prompt y saludo de fish"
head -n1 "$home/.config/fastfetch/config.jsonc" 2>/dev/null | grep -qF '// hyprintosh-fetch' && add "configuración de fastfetch"
[[ -s "$home/.config/hyprintosh/previous-shell" ]] && add "tu shell de inicio vuelve a ser $(cat "$home/.config/hyprintosh/previous-shell")"
grep -q 'hyprintosh-msg' "$hypr/config/binds.lua" 2>/dev/null && add "binds.lua: noctalia msg vuelve a usarse"
grep -q 'desactivado por Hyprintosh' "$hypr/config/autostart.lua" 2>/dev/null && add "autostart.lua: Noctalia vuelve a arrancar"

if (( ${#plan[@]} == 0 )); then echo "No encuentro nada de Hyprintosh que quitar."; exit 0; fi
echo "Se retirará:"; printf '  - %s\n' "${plan[@]}"
echo "Se conservarán: ~/.config/hyprintosh (ajustes, notas, copias), los paquetes y el repo."
if (( ! apply )); then echo; echo "Para hacerlo: scripts/uninstall.sh --yes"; exit 0; fi

mkdir -p "$dest"
echo "Copia de lo que cambia en: $dest"
move() { if [[ -e "$1" || -L "$1" ]]; then mv "$1" "$dest/$(echo "$1" | tr / _)"; fi; }

systemctl --user stop hyprintosh.service 2>/dev/null || true
pkill -f "qs -c hyprintosh" 2>/dev/null || true
move "$home/.config/systemd/user/hyprintosh.service"
systemctl --user daemon-reload 2>/dev/null || true

if [[ -f "$hypr/hyprland.lua" ]]; then
  cp -a "$hypr/hyprland.lua" "$dest/hyprland.lua"
  sed -i '/^require("config.hyprintosh")$/d' "$hypr/hyprland.lua"
fi
for f in "$hypr"/config/hyprintosh*.lua; do [[ -e "$f" ]] && move "$f"; done

move "$home/.config/quickshell/hyprintosh"
for f in "$home"/.local/share/applications/hyprintosh-*.desktop; do [[ -e "$f" ]] && move "$f"; done
move "$home/.local/bin/hyprintosh-msg"
move "$home/.local/bin/hyprintosh-fetch"
move "$home/.local/bin/hyprintosh-apps"
update-desktop-database "$home/.local/share/applications" >/dev/null 2>&1 || true

if [[ -f "$home/.config/kitty/kitty.conf" ]]; then
  cp -a "$home/.config/kitty/kitty.conf" "$dest/kitty.conf"
  sed -i '/^include hyprintosh.conf$/d' "$home/.config/kitty/kitty.conf"
fi
move "$home/.config/kitty/hyprintosh.conf"
move "$home/.config/fish/conf.d/hyprintosh.fish"
if head -n1 "$home/.config/fastfetch/config.jsonc" 2>/dev/null | grep -qF '// hyprintosh-fetch'; then
  move "$home/.config/fastfetch/config.jsonc"
fi
move "$home/.config/hyprintosh/fastfetch-ready"
if [[ -s "$home/.config/hyprintosh/previous-shell" ]]; then
  previous="$(cat "$home/.config/hyprintosh/previous-shell")"
  if sudo chsh -s "$previous" "$(id -un)"; then move "$home/.config/hyprintosh/previous-shell"
  else echo "aviso: recupera tu shell con: chsh -s $previous"; fi
fi

for rc in "$home/.bashrc" "$home/.zshrc"; do
  [[ -f "$rc" ]] || continue
  cp -a "$rc" "$dest/$(basename "$rc")"
  sed -i '/^# Hyprintosh: mini fetch/d; /hyprintosh-fetch/d' "$rc"
done

if [[ -f "$hypr/config/binds.lua" ]]; then
  cp -a "$hypr/config/binds.lua" "$dest/binds.lua"
  sed -i "s|^local noctCall = \"$home/.local/bin/hyprintosh-msg \"|local noctCall = \"noctalia msg \"|" "$hypr/config/binds.lua"
fi
if [[ -f "$hypr/config/autostart.lua" ]]; then
  cp -a "$hypr/config/autostart.lua" "$dest/autostart.lua"
  sed -i 's|^\([[:space:]]*\)-- hl.exec_cmd("noctalia")  -- desactivado por Hyprintosh|\1hl.exec_cmd("noctalia")|' "$hypr/config/autostart.lua"
fi

echo "Hecho. Recarga con: hyprctl reload (y arranca Noctalia si quieres: noctalia &)."
echo "Para volver a instalar: scripts/install.sh"
