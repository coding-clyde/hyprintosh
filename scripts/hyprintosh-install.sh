#!/usr/bin/env bash
# Instalador de Hyprintosh para CachyOS/Arch desde una TTY o una terminal.
#   ./scripts/hyprintosh-install.sh          instala lo que falte y aplica la configuración
#   ./scripts/hyprintosh-install.sh --check  solo muestra lo que falta
# Es seguro repetirlo tras un "git pull": no reinstala paquetes presentes, no borra nada
# y guarda copias de seguridad antes de tocar configuraciones existentes.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
check_only=0
[[ "${1:-}" == "--check" ]] && check_only=1

hypr_dir="$HOME/.config/hypr"
lua="$hypr_dir/hyprland.lua"

# Paquetes de los repositorios oficiales.
official=(
  hyprland quickshell kitty ttf-jetbrains-mono-nerd
  networkmanager bluez bluez-utils
  pipewire pipewire-pulse wireplumber upower power-profiles-daemon
  brightnessctl ddcutil hyprsunset hyprlock
  wl-clipboard cliphist grim slurp libnotify
  kdeconnect poppler ffmpeg mpv
  papirus-icon-theme qt6ct dbus xdg-utils
)
# Paquetes del AUR (requieren un ayudante como yay o paru).
aur=(mpvpaper adw-gtk-theme)

say() { printf '\033[1m==>\033[0m %s\n' "$*"; }
installed() { pacman -Qq "$1" &>/dev/null; }

command -v pacman >/dev/null || { echo "Este instalador necesita pacman (CachyOS o Arch)."; exit 1; }

# 1. Paquetes oficiales que faltan.
missing=()
for p in "${official[@]}"; do
  installed "$p" || missing+=("$p")
done
if (( ${#missing[@]} == 0 )); then
  say "Paquetes oficiales: todos instalados."
elif (( check_only )); then
  say "Faltan (oficiales): ${missing[*]}"
else
  say "Instalando paquetes oficiales: ${missing[*]}"
  sudo pacman -S --needed --noconfirm "${missing[@]}"
fi

# 2. Paquetes del AUR que faltan.
aur_missing=()
for p in "${aur[@]}"; do
  installed "$p" || aur_missing+=("$p")
done
helper=""
command -v paru >/dev/null && helper=paru
command -v yay >/dev/null && helper=yay
if (( ${#aur_missing[@]} > 0 )); then
  if (( check_only )); then
    say "Faltan (AUR): ${aur_missing[*]}"
  elif [[ -n "$helper" ]]; then
    say "Instalando desde el AUR con $helper: ${aur_missing[*]}"
    "$helper" -S --needed --noconfirm "${aur_missing[@]}"
  else
    say "Estos paquetes son del AUR y no tienes paru ni yay. Instálalos a mano: ${aur_missing[*]}"
  fi
fi

(( check_only )) && exit 0

# 3. Configuración base de Hyprland, solo si el usuario no tiene ninguna.
if [[ ! -f "$lua" ]]; then
  say "No hay configuración de Hyprland; creo una base mínima en $hypr_dir."
  mkdir -p "$hypr_dir"
  cat > "$lua" <<'LUA'
-- Configuración base creada por hyprintosh-install.sh. Puedes ampliarla.
hl.config({
  general = { gaps_in = 4, gaps_out = 8, border_size = 2 },
})

hl.bind("SUPER + Return", hl.dsp.exec_cmd("kitty"))
hl.bind("SUPER + Q", hl.dsp.window.close())

hl.on("hyprland.start", function()
  hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP")
  hl.exec_cmd("systemctl --user start hyprintosh.service || qs -c hyprintosh")
end)

require("config.hyprintosh")
LUA
elif ! grep -q 'require("config.hyprintosh")' "$lua"; then
  say "La configuración de Hyprland ya existe: la integración de Hyprintosh se añade con switch-to-hyprintosh.sh."
fi

# 4. Enlace de la shell, terminal y tema. Son idempotentes.
say "Enlazando la shell"
"$repo/scripts/install.sh"
say "Configurando kitty"
"$repo/scripts/install-terminal.sh"
say "Configurando el tema"
"$repo/scripts/install-theme.sh" || echo "  (tema: revisa el aviso anterior)"

# 5. Integración con Hyprland: solo la primera vez, porque hace copias de seguridad.
if [[ -f "$lua" ]] && grep -q 'require("config.hyprintosh")' "$lua"; then
  say "Hyprland ya está integrado con Hyprintosh."
else
  say "Integrando Hyprintosh con Hyprland (copia de seguridad en ~/.config/hyprintosh/backups)"
  "$repo/scripts/switch-to-hyprintosh.sh"
fi

say "Listo. Cierra sesión y entra en Hyprland, o ejecuta: systemctl --user restart hyprintosh.service"
