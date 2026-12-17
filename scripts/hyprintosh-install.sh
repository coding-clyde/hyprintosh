#!/usr/bin/env bash
# Instalador de Hyprintosh para CachyOS/Arch desde una TTY o una terminal.
#   ./scripts/hyprintosh-install.sh          instala lo que falte y aplica la configuración
#   ./scripts/hyprintosh-install.sh --check  solo muestra lo que falta
#   ./scripts/hyprintosh-install.sh --update rellena dependencias y configuración sin tocar el tema
#   ./scripts/hyprintosh-install.sh --darling  además instala Darling (darling-bin, AUR), opcional
# Es seguro repetirlo tras un "git pull": no reinstala paquetes presentes, no borra nada
# y guarda copias de seguridad antes de tocar configuraciones existentes.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
check_only=0
update_mode=0
with_darling=0
for arg in "$@"; do
  case "$arg" in
    --check) check_only=1 ;;
    --update) update_mode=1 ;;   # lo llama update.sh: no toca el tema (no fuerza el modo oscuro)
    --darling) with_darling=1 ;; # Darling es opcional: solo con este flag
  esac
done

hypr_dir="$HOME/.config/hypr"
lua="$hypr_dir/hyprland.lua"

# Paquetes de los repositorios oficiales.
official=(
  hyprland quickshell kitty ttf-jetbrains-mono-nerd
  networkmanager bluez bluez-utils
  pipewire pipewire-pulse wireplumber upower power-profiles-daemon
  brightnessctl ddcutil hyprsunset hyprlock hypridle hyprpicker wf-recorder
  wl-clipboard cliphist grim slurp libnotify
  kdeconnect poppler ffmpeg mpv
  qt6ct dbus xdg-utils pandoc-cli
)
# Paquetes del AUR (requieren un ayudante como yay o paru).
# whitesur-icon-theme entra en conflicto con whitesur-icon-theme-git; ese caso se salta abajo.
aur=(mpvpaper adw-gtk-theme whitesur-icon-theme whitesur-cursor-theme-git)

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
# Si ya tienes la variante -git del icono, no instalo la estable (entran en conflicto).
if installed whitesur-icon-theme-git; then
  aur=("${aur[@]/whitesur-icon-theme/}")
fi
# Darling: darling-bin entra en conflicto con darling-git y con darling.
if (( with_darling )); then
  if installed darling-git || installed darling; then
    say "Ya tienes una variante de Darling; no instalo darling-bin (conflicto)."
  else
    aur+=(darling-bin)
  fi
fi
for p in "${aur[@]}"; do
  [[ -n "$p" ]] || continue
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

require("config.hyprintosh")
LUA
fi

# 4. Shell, terminal, tema y configuración de Hyprland. Todo es idempotente:
#    solo cambia lo que difiere del repo y guarda copia de lo que hayas editado.
say "Enlazando la shell y copiando configuración"
"$repo/scripts/switch-to-hyprintosh.sh"
say "Iconos y cursor WhiteSur"
"$repo/scripts/install-icons.sh"
say "Lanzadores de las apps (quitadas: no se vuelven a poner)"
"$repo/scripts/hyprintosh-apps.sh" sync
say "Configurando kitty"
"$repo/scripts/install-terminal.sh"
if (( update_mode == 0 )); then
  say "Configurando el tema"
  "$repo/scripts/install-theme.sh" || echo "  (tema: revisa el aviso anterior)"
fi

say "Listo. Si Hyprland ya está en marcha: hyprctl reload && systemctl --user restart hyprintosh.service"
say "Si es la primera vez, cierra sesión y entra en Hyprland."
