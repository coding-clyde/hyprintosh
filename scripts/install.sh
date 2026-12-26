#!/usr/bin/env bash
# Instalador único de Hyprintosh para CachyOS/Arch. Hace todo, sin pasos manuales: paquetes,
# configuración de Hyprland, iconos, kitty, tema, plugins y, al final, recarga Hyprland, reinicia
# la shell y comprueba su registro (los errores QML salen aquí, no hace falta lanzar nada a mano).
#   ./scripts/install.sh              instalación completa
#   ./scripts/install.sh --check      solo muestra lo que falta
#   ./scripts/install.sh --no-darling no instala Darling
#   ./scripts/install.sh --no-plugins no instala los plugins de Hyprland (hyprglass, hyprbars)
#   ./scripts/install.sh --no-apply   no recarga Hyprland ni reinicia la shell
#   ./scripts/install.sh --shaders    recompila los shaders aunque ya existan (hace falta qsb)
#   ./scripts/install.sh --update     lo usa update.sh: no toca el tema (no fuerza el modo oscuro)
# Es seguro repetirlo tras un "git pull": no reinstala paquetes presentes, no borra nada
# y guarda copias de seguridad antes de tocar configuraciones existentes.
# Sale con error si la shell no arranca limpia.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
. "$repo/scripts/lib/sync.sh"

check_only=0
update_mode=0
with_darling=1 # Darling viene incluido; --no-darling lo omite
with_plugins=1
apply=1
force_shaders=0
for arg in "$@"; do
  case "$arg" in
    --check) check_only=1 ;;
    --update) update_mode=1 ;;
    --no-darling) with_darling=0 ;;
    --no-plugins) with_plugins=0 ;;
    --no-apply) apply=0 ;;
    --shaders) force_shaders=1 ;;
    *) echo "Opción desconocida: $arg"; exit 2 ;;
  esac
done

hypr_dir="$HOME/.config/hypr"
lua="$hypr_dir/hyprland.lua"

# Paquetes de los repositorios oficiales.
official=(
  hyprland quickshell kitty ttf-jetbrains-mono-nerd inter-font noto-fonts-emoji
  fish fastfetch
  networkmanager bluez bluez-utils
  pipewire pipewire-pulse wireplumber upower power-profiles-daemon
  brightnessctl ddcutil hyprsunset hyprlock hypridle hyprpicker wf-recorder
  wl-clipboard cliphist grim slurp libnotify
  kdeconnect poppler ffmpeg mpv
  qt6ct dbus xdg-utils xdg-user-dirs pandoc-cli
)
# Para compilar los plugins de Hyprland con hyprpm.
(( with_plugins )) && official+=(git cmake meson ninja cpio pkgconf gcc make)
# Paquetes del AUR (requieren un ayudante como yay o paru).
# whitesur-icon-theme entra en conflicto con whitesur-icon-theme-git; ese caso se salta abajo.
aur=(mpvpaper adw-gtk-theme whitesur-icon-theme whitesur-cursor-theme-git)

say() { printf '\033[1m==>\033[0m %s\n' "$*"; }
installed() { pacman -Qq "$1" &>/dev/null; }
hypr_running() { command -v hyprctl >/dev/null && hyprctl version >/dev/null 2>&1; }

command -v pacman >/dev/null || { echo "Este instalador necesita pacman (CachyOS o Arch)."; exit 1; }

# ---------------------------------------------------------------------------------------------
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

# ---------------------------------------------------------------------------------------------
# 3. Configuración base de Hyprland, solo si el usuario no tiene ninguna.
if [[ ! -f "$lua" ]]; then
  say "No hay configuración de Hyprland; creo una base mínima en $hypr_dir."
  mkdir -p "$hypr_dir"
  cat > "$lua" <<'LUA'
-- Configuración base creada por scripts/install.sh. Puedes ampliarla.
hl.config({
  general = { gaps_in = 4, gaps_out = 8, border_size = 2 },
})

hl.bind("SUPER + Return", hl.dsp.exec_cmd("kitty"))
hl.bind("SUPER + Q", hl.dsp.window.close())

require("config.hyprintosh")
LUA
fi

# 4. Shell, utilidades, configuración de Hyprland y servicio de usuario. Idempotente:
#    solo cambia lo que difiere del repo y guarda copia de lo que hayas editado.
configure_hyprland() {
  local config="${XDG_CONFIG_HOME:-$HOME/.config}" link f binds auto
  link="$config/quickshell/hyprintosh"

  say "Enlazando la shell y copiando configuración"
  command -v qs >/dev/null || { echo "Falta Quickshell: sudo pacman -S quickshell"; return 1; }
  if [[ -e "$link" && ! -L "$link" ]]; then
    echo "$link ya existe y no es un enlace; no lo toco."
    return 1
  fi
  mkdir -p "$config/quickshell" "$HYP_DIR" "$HOME/.local/bin" "$hypr_dir/config"
  ln -sfn "$repo/shell" "$link"
  sync_file "$repo/scripts/hyprintosh-msg" "$HOME/.local/bin/hyprintosh-msg" 755

  for f in hyprintosh.lua hyprintosh-binds.lua hyprintosh-bars.lua hyprintosh-glass.lua hyprintosh-liquidglass.lua; do
    [[ -f "$repo/hypr/$f" ]] && sync_file "$repo/hypr/$f" "$hypr_dir/config/$f"
  done

  sync_file "$repo/systemd/hyprintosh.service" "$HOME/.config/systemd/user/hyprintosh.service"
  systemctl --user daemon-reload 2>/dev/null || true

  # Atajos de CachyOS: que "noctalia msg" pase por el shim (conserva todos los atajos).
  binds="$hypr_dir/config/binds.lua"
  if [[ -f "$binds" ]] && grep -q '^local noctCall = "noctalia msg "' "$binds"; then
    hyp_backup_hypr
    sed -i "s|^local noctCall = \"noctalia msg \"|local noctCall = \"$HOME/.local/bin/hyprintosh-msg \"|" "$binds"
    echo "  binds.lua: noctalia msg -> hyprintosh-msg"
  fi

  # hyprland.lua: cargar Hyprintosh (una sola vez).
  if ! grep -q 'require("config.hyprintosh")' "$lua"; then
    hyp_backup_hypr
    printf '\nrequire("config.hyprintosh")\n' >> "$lua"
    echo "  hyprland.lua: añadido require(\"config.hyprintosh\")"
  fi

  # Noctalia deja de arrancar con Hyprland (no se desinstala).
  auto="$hypr_dir/config/autostart.lua"
  if [[ -f "$auto" ]] && grep -qE '^[[:space:]]*hl\.exec_cmd\("noctalia"\)' "$auto"; then
    hyp_backup_hypr
    sed -i -E 's|^([[:space:]]*)hl\.exec_cmd\("noctalia"\)|\1-- hl.exec_cmd("noctalia")  -- desactivado por Hyprintosh|' "$auto"
    echo "  autostart.lua: Noctalia desactivado"
  fi

  if (( HYP_CHANGED > 0 )); then
    echo "Cambios aplicados: $HYP_CHANGED archivo(s). Para volver atrás: scripts/rollback-hyprintosh.sh"
  else
    echo "Configuración al día: no había nada que cambiar."
  fi
}

# 5. Iconos y cursor WhiteSur (si están instalados). No cambia el modo oscuro.
configure_icons() {
  local icons_root="${HYP_ICONS_ROOT:-/usr/share/icons}"   # HYP_ICONS_ROOT solo para pruebas
  local icon_theme="" cursor_theme="" t d name idx tmp
  for t in WhiteSur WhiteSur-dark WhiteSur-light; do
    [[ -d "$icons_root/$t" ]] && { icon_theme="$t"; break; }
  done
  for d in "$icons_root"/*WhiteSur*/cursors; do
    [[ -d "$d" ]] && { cursor_theme="$(basename "$(dirname "$d")")"; break; }
  done

  if [[ -z "$icon_theme" && -z "$cursor_theme" ]]; then
    echo "WhiteSur no está instalado (whitesur-icon-theme / whitesur-cursor-theme-git); lo dejo como está."
    return 0
  fi

  # Nombres de icono que usan las apps de Hyprintosh: avisa de los que el tema no trae (la shell dibuja una ficha con inicial).
  if [[ -n "$icon_theme" ]]; then
    for name in system-file-manager accessories-text-editor folder-pictures application-pdf preferences-system utilities-system-monitor folder user-trash; do
      [[ -n "$(find "$icons_root/$icon_theme" -name "$name.*" -print -quit 2>/dev/null)" ]] || echo "  aviso: el tema $icon_theme no trae el icono «$name»"
    done
    if command -v gsettings >/dev/null; then
      gsettings set org.gnome.desktop.interface icon-theme "$icon_theme" 2>/dev/null || true
    fi
    echo "Tema de iconos: $icon_theme"
  fi

  if [[ -n "$cursor_theme" ]]; then
    if command -v gsettings >/dev/null; then
      gsettings set org.gnome.desktop.interface cursor-theme "$cursor_theme" 2>/dev/null || true
    fi
    # Cursor para X11 y apps sin GTK/Qt: ~/.icons/default
    idx="$HOME/.icons/default/index.theme"
    if [[ ! -f "$idx" ]]; then
      mkdir -p "$(dirname "$idx")"
      printf '[Icon Theme]\nName=Default\nInherits=%s\n' "$cursor_theme" > "$idx"
    fi
    # Cursor para Hyprland (variable de entorno al arrancar), generado desde aquí.
    tmp="$(mktemp)"
    cat > "$tmp" <<LUA
-- Generado por scripts/install.sh: cursor WhiteSur para Hyprland.
hl.env("XCURSOR_THEME", "$cursor_theme")
hl.env("XCURSOR_SIZE", "24")
LUA
    sync_file "$tmp" "$hypr_dir/config/hyprintosh-cursor.lua"
    rm -f "$tmp"
    echo "Cursor: $cursor_theme"
  fi
}

# 6. Terminal: kitty con fish, prompt propio y fetch estilo Mac. Copia de cada archivo antes de tocarlo.
configure_terminal() {
  local conf="$HOME/.config/kitty" fishd="$HOME/.config/fish/conf.d" backup rc
  local ff="$HOME/.config/fastfetch/config.jsonc"
  backup="$HYP_BACKUP_DIR/terminal-$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$conf" "$fishd" "$HOME/.local/bin" "$backup"

  [[ -f "$conf/kitty.conf" ]] && cp -a "$conf/kitty.conf" "$backup/kitty.conf"
  [[ -f "$conf/hyprintosh.conf" ]] && cp -a "$conf/hyprintosh.conf" "$backup/hyprintosh.conf"
  install -m 644 "$repo/terminal/hyprintosh.conf" "$conf/hyprintosh.conf"
  touch "$conf/kitty.conf"
  grep -qxF 'include hyprintosh.conf' "$conf/kitty.conf" || printf '\ninclude hyprintosh.conf\n' >> "$conf/kitty.conf"

  sync_file "$repo/terminal/hyprintosh.fish" "$fishd/hyprintosh.fish"
  install -m 755 "$repo/terminal/hyprintosh-fetch" "$HOME/.local/bin/hyprintosh-fetch"

  # fastfetch: si ya tenías una configuración propia, se aparta a la copia la primera vez.
  if [[ -f "$ff" && ! -f "$HYP_DIR/fastfetch-ready" ]] && ! head -n1 "$ff" | grep -qF '// hyprintosh-fetch'; then
    mv "$ff" "$backup/fastfetch-config.jsonc"
  fi
  "$HOME/.local/bin/hyprintosh-fetch" --write
  touch "$HYP_DIR/fastfetch-ready"

  # Las versiones anteriores lanzaban el fetch desde bash/zsh: se retira esa línea.
  for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    [[ -f "$rc" ]] && grep -qF 'hyprintosh-fetch' "$rc" || continue
    cp -a "$rc" "$backup/$(basename "$rc")"
    sed -i '/^# Hyprintosh: mini fetch/d; /hyprintosh-fetch/d' "$rc"
  done

  set_default_shell
  echo "Listo. Copias en $backup."
  case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) echo "  aviso: ~/.local/bin no está en el PATH" ;; esac
}

# fish como shell de inicio. Solo la primera vez: si luego vuelves a otra, no se insiste.
set_default_shell() {
  local user current fish_bin record="$HYP_DIR/previous-shell"
  user="$(id -un)"
  current="$(getent passwd "$user" | cut -d: -f7)"
  fish_bin="$(command -v fish || true)"
  [[ -n "$fish_bin" && ! -f "$record" && "$current" != */fish ]] || return 0
  grep -qxF "$fish_bin" /etc/shells || { echo "  aviso: $fish_bin no está en /etc/shells; no cambio la shell"; return 0; }
  say "Poniendo fish como shell de $user (antes: $current)"
  if sudo chsh -s "$fish_bin" "$user"; then
    echo "$current" > "$record"
    echo "  Se aplica al volver a iniciar sesión (kitty ya usa fish). Deshacer: chsh -s $current"
  else
    echo "  aviso: no pude cambiar la shell; hazlo con: chsh -s $fish_bin"
  fi
}

# 7. Tema para apps GTK, Qt y Electron/Chromium. Copia de cada archivo antes de tocarlo.
configure_theme() {
  local backup="$HYP_BACKUP_DIR/theme-$(date +%Y%m%d-%H%M%S)"
  local gtk_theme="Adwaita" icon_theme="hicolor" v f k kv css qt
  mkdir -p "$backup"

  theme_save() { if [[ -e "$1" ]]; then mkdir -p "$backup/$(dirname "${1#$HOME/}")"; cp -a "$1" "$backup/${1#$HOME/}"; fi; }
  have_theme() { local d; for d in /usr/share/themes "$HOME/.themes" "$HOME/.local/share/themes"; do [[ -d "$d/$1" ]] && return 0; done; return 1; }
  have_icons() { local d; for d in /usr/share/icons "$HOME/.icons" "$HOME/.local/share/icons"; do [[ -d "$d/$1" ]] && return 0; done; return 1; }

  # GTK (3 y 4) y portal de escritorio. adw-gtk3 sigue el esquema claro/oscuro del sistema.
  have_theme adw-gtk3 && gtk_theme="adw-gtk3"
  have_icons WhiteSur && icon_theme="WhiteSur"
  [[ $icon_theme == hicolor ]] && have_icons Adwaita && icon_theme="Adwaita"

  for v in 3.0 4.0; do
    f="$HOME/.config/gtk-$v/settings.ini"
    mkdir -p "$(dirname "$f")"; theme_save "$f"
    [[ -f "$f" ]] || printf '[Settings]\n' > "$f"
    for kv in "gtk-theme-name=$gtk_theme" "gtk-icon-theme-name=$icon_theme" "gtk-font-name=Inter 10"; do
      k="${kv%%=*}"
      if grep -q "^$k=" "$f"; then sed -i "s|^$k=.*|$kv|" "$f"; else sed -i "/^\[Settings\]/a $kv" "$f"; fi
    done
  done

  # libadwaita (GTK4): acento azul de Hyprintosh y esquinas.
  css="$HOME/.config/gtk-4.0/gtk.css"; theme_save "$css"; touch "$css"
  if ! grep -q 'hyprintosh' "$css"; then
    cat >> "$css" <<'CSS'

/* hyprintosh */
@define-color accent_bg_color #0a84ff;
@define-color accent_color #0a84ff;
window, .background { border-radius: 14px; }
CSS
  fi

  if command -v gsettings >/dev/null; then
    gsettings set org.gnome.desktop.interface color-scheme prefer-dark || true
    gsettings set org.gnome.desktop.interface gtk-theme "$gtk_theme" || true
    gsettings set org.gnome.desktop.interface icon-theme "$icon_theme" || true
  fi

  # Electron y Chromium: Wayland nativo.
  for f in "$HOME/.config/electron-flags.conf" "$HOME/.config/chromium-flags.conf" "$HOME/.config/chrome-flags.conf"; do
    theme_save "$f"
    grep -qs -- '--ozone-platform-hint=auto' "$f" || printf '%s\n' '--ozone-platform-hint=auto' '--enable-features=WaylandWindowDecorations' >> "$f"
  done

  # Qt: qt6ct (tema de iconos y estilo).
  qt="$HOME/.config/qt6ct/qt6ct.conf"
  if command -v qt6ct >/dev/null; then
    mkdir -p "$(dirname "$qt")"; theme_save "$qt"; touch "$qt"
    grep -q '^\[Appearance\]' "$qt" || printf '[Appearance]\nstyle=Fusion\n' >> "$qt"
    if grep -q '^icon_theme=' "$qt"; then sed -i "s|^icon_theme=.*|icon_theme=$icon_theme|" "$qt"; else sed -i "/^\[Appearance\]/a icon_theme=$icon_theme" "$qt"; fi
    echo "Qt: configurado qt6ct. Falta exportar QT_QPA_PLATFORMTHEME=qt6ct (ver docs/tema.md)."
  else
    echo "Qt: qt6ct no está instalado (sudo pacman -S qt6ct); sin él las apps Qt no siguen el tema."
  fi

  echo "GTK: tema=$gtk_theme iconos=$icon_theme"
  [[ $gtk_theme == Adwaita ]] && echo "Sugerencia: sudo pacman -S adw-gtk-theme"
  [[ $icon_theme == hicolor || $icon_theme == Adwaita ]] && echo "Sugerencia: instala whitesur-icon-theme desde el AUR"
  echo "Copias en $backup. Reinicia las aplicaciones abiertas para ver el cambio."
}

# 8. Shaders GLSL -> .qsb. Se incluyen ya compilados: solo se compila lo que falte (o todo con --shaders).
build_shaders() {
  local dir="$repo/shell/shaders" qsb f
  [[ -d "$dir" ]] || return 0
  qsb="$(command -v qsb || command -v qsb6 || true)"
  for f in "$dir"/*.vert "$dir"/*.frag; do
    [[ -f "$f" ]] || continue
    if (( ! force_shaders )) && [[ -f "$f.qsb" ]]; then continue; fi
    if [[ -z "$qsb" ]]; then
      echo "  falta qsb para compilar $(basename "$f") (sudo pacman -S qt6-shadertools)"
      continue
    fi
    "$qsb" --qt6 -o "$f.qsb" "$f" && echo "  compilado $(basename "$f")"
  done
}

# 9. Plugins de Hyprland con hyprpm: hyprglass (Liquid Glass real) y hyprbars (botones de ventana).
#    Compilan contra tu Hyprland y necesitan que esté en marcha. Si fallan, Hyprintosh sigue funcionando.
install_plugins() {
  local listed need=0 name
  if ! command -v hyprpm >/dev/null; then echo "hyprpm no está disponible; salto los plugins."; return 0; fi
  if ! hypr_running; then
    echo "Hyprland no está en marcha: ejecuta ./scripts/install.sh desde una sesión de Hyprland para instalar los plugins."
    return 0
  fi
  listed="$(hyprpm list 2>/dev/null || true)"
  for name in hyprglass hyprbars; do
    grep -qi "$name" <<<"$listed" || need=1
  done
  if (( ! need )); then
    echo "Plugins ya instalados."
  else
    hyprpm update || echo "  aviso: hyprpm update falló"
    grep -qi hyprglass <<<"$listed" || hyprpm add https://github.com/hyprnux/hyprglass || echo "  aviso: no pude añadir hyprglass"
    grep -qi hyprbars <<<"$listed" || hyprpm add https://github.com/hyprwm/hyprland-plugins || echo "  aviso: no pude añadir hyprland-plugins"
  fi
  hyprpm enable hyprglass 2>&1 || echo "  aviso: hyprglass no se pudo activar (¿versión de Hyprland?)"
  hyprpm enable hyprbars 2>&1 || echo "  aviso: hyprbars no se pudo activar"
  hyprpm reload -n 2>&1 || true
}

# Comprueba los atajos obligatorios; solo avisa de los que faltan.
check_binds() {
  command -v python3 >/dev/null || return 0
  hyprctl binds -j 2>/dev/null | python3 -c '
import json, sys
try:
    binds = json.load(sys.stdin)
except Exception:
    sys.exit(0)
need = [("SUPER+D (Monocle)", "d"), ("SUPER+F (pantalla completa)", "f"), ("SUPER+Q (cerrar)", "q"),
        ("SUPER+Space (Spotlight)", "space"), ("SUPER+clic izq. (mover)", "mouse:272"),
        ("SUPER+clic der. (redimensionar)", "mouse:273")]
for label, key in need:
    if not [b for b in binds if b["modmask"] == 64 and b["key"].lower() == key]:
        print("  aviso: falta el atajo " + label)
' || true
}

# 10. Aplicar: recarga Hyprland, reinicia la shell y comprueba que arranca sin errores.
apply_changes() {
  local errs since log alive=0 logf=""
  if ! hypr_running; then
    say "Hyprland no está en marcha: cierra sesión y entra en Hyprland para estrenar Hyprintosh."
    return 0
  fi

  say "Recargando Hyprland"
  hyprctl reload >/dev/null || true
  errs="$(hyprctl configerrors 2>/dev/null | sed '/^[[:space:]]*$/d' || true)"
  if [[ -n "$errs" ]]; then
    echo "  Errores en la configuración de Hyprland:"
    sed 's/^/    /' <<<"$errs"
  fi
  check_binds

  say "Reiniciando la shell"
  since="$(date '+%Y-%m-%d %H:%M:%S')"
  if systemctl --user cat hyprintosh.service >/dev/null 2>&1; then
    systemctl --user daemon-reload
    systemctl --user restart hyprintosh.service
    sleep 4
    log="$(journalctl --user -u hyprintosh.service --since "$since" --no-pager -o cat 2>/dev/null || true)"
    systemctl --user is-active --quiet hyprintosh.service && alive=1
  else
    # Sin servicio: arranque directo, guardando el registro para poder revisarlo.
    pkill -f "qs -c hyprintosh" 2>/dev/null || true
    sleep 1
    logf="$(mktemp)"
    setsid -f qs -c hyprintosh >"$logf" 2>&1 || true
    sleep 4
    log="$(cat "$logf")"
    pgrep -f "qs -c hyprintosh" >/dev/null && alive=1
  fi

  if grep -q 'must be rebuilt' <<<"$log"; then
    echo "  AVISO: Quickshell se compiló con otra versión de Qt. Actualízalo (sudo pacman -Syu quickshell; si usas quickshell-git, recompílalo)."
  fi
  if (( alive )) && ! grep -qE '(^|[^A-Za-z])ERROR' <<<"$log"; then
    say "La shell ha arrancado sin errores."
    return 0
  fi

  echo "La shell NO ha arrancado bien. Registro:"
  grep -E 'ERROR|FATAL|WARN' <<<"$log" | sed 's/^/  /' || true
  echo "Registro completo: journalctl --user -u hyprintosh.service -n 50 --no-pager"
  return 1
}

# ---------------------------------------------------------------------------------------------
configure_hyprland
say "Iconos y cursor WhiteSur";            configure_icons
say "Lanzadores de las apps (quitadas: no se vuelven a poner)"
"$repo/scripts/hyprintosh-apps.sh" sync
say "Configurando kitty";                  configure_terminal
if (( update_mode == 0 )); then
  say "Configurando el tema";              configure_theme || echo "  (tema: revisa el aviso anterior)"
fi
say "Shaders";                             build_shaders
if (( with_plugins )); then
  say "Plugins de Hyprland";               install_plugins
fi

if (( apply )); then
  apply_changes
else
  say "Listo (sin aplicar). Para aplicarlo: ./scripts/install.sh"
fi
