#!/usr/bin/env bash
# Solo lectura: recoge datos del sistema en un único archivo de texto.
out="${1:-$HOME/hyprintosh-inspeccion.txt}"
umask 077

section() { printf '\n===== %s =====\n' "$1"; }

redact() {
  sed -E 's/((api[_-]?key|token|secret|passw(or)?d)[A-Za-z_-]*"?[[:space:]]*[:=][[:space:]]*).+/\1[OCULTO]/I'
}

run() {
  section "$*"
  command -v "$1" >/dev/null || { echo "no instalado"; return; }
  timeout 10 "$@" 2>&1
}

{
  run cat /etc/os-release
  run uname -r
  run hyprctl version
  run hyprctl monitors
  run hyprctl binds
  run hyprctl plugin list
  run qs --version
  run noctalia --version
  run pacman -Q hyprland quickshell quickshell-git noctalia noctalia-shell noctalia-qs

  section "Herramientas"
  for tool in nmcli bluetoothctl wpctl brightnessctl ddcutil hyprsunset upower powerprofilesctl \
              playerctl cliphist wl-copy grim slurp hyprshot fd gio hyprpm; do
    printf '%s: %s\n' "$tool" "$(command -v "$tool" || echo no)"
  done

  run pacman -Qqe
  run systemctl --user list-units --type=service --state=running --no-pager

  section "Aplicaciones"
  find /usr/share/applications "$HOME/.local/share/applications" \
       /var/lib/flatpak/exports/share/applications -name '*.desktop' 2>/dev/null |
    sed 's|.*/||' | sort -u

  # Configuración de Hyprland y Noctalia (sin cachés ni historiales).
  find -L "$HOME/.config/hypr" "$HOME/.config/noctalia" "$HOME/.config/uwsm" \
       -type f \( -name '*.conf' -o -name '*.lua' -o -name '*.toml' -o -name '*.json' -o -name 'env*' \) \
       -size -200k 2>/dev/null | sort |
    while IFS= read -r file; do
      section "$file"
      cat "$file"
    done
} | redact >"$out"

echo "Listo: $out"
echo "Revísalo antes de compartirlo."
