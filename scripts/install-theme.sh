#!/usr/bin/env bash
# Integración visual con aplicaciones GTK, Qt y Electron/Chromium. Hace copia de cada archivo antes de tocarlo.
# No instala ni desinstala nada: usa lo que ya haya (adw-gtk3, WhiteSur, qt6ct) y avisa de lo que falta.
set -euo pipefail

home="$HOME"
backup="$home/.config/hyprintosh/backups/theme-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$backup"

save() { [[ -e "$1" ]] && { mkdir -p "$backup/$(dirname "${1#$home/}")"; cp -a "$1" "$backup/${1#$home/}"; } || true; }
have_theme() { for d in /usr/share/themes "$home/.themes" "$home/.local/share/themes"; do [[ -d "$d/$1" ]] && return 0; done; return 1; }
have_icons() { for d in /usr/share/icons "$home/.icons" "$home/.local/share/icons"; do [[ -d "$d/$1" ]] && return 0; done; return 1; }

# --- GTK (3 y 4) y portal de escritorio ---
# adw-gtk3 sigue el esquema claro/oscuro del sistema (lo cambia Hyprintosh con gsettings)
gtk_theme="Adwaita"; have_theme adw-gtk3 && gtk_theme="adw-gtk3"
icon_theme="hicolor"; have_icons WhiteSur && icon_theme="WhiteSur"
[[ $icon_theme == hicolor ]] && have_icons Adwaita && icon_theme="Adwaita"

for v in 3.0 4.0; do
  f="$home/.config/gtk-$v/settings.ini"
  mkdir -p "$(dirname "$f")"; save "$f"
  [[ -f "$f" ]] || printf '[Settings]\n' > "$f"
  for kv in "gtk-theme-name=$gtk_theme" "gtk-icon-theme-name=$icon_theme" "gtk-font-name=Inter 10"; do
    k="${kv%%=*}"
    if grep -q "^$k=" "$f"; then sed -i "s|^$k=.*|$kv|" "$f"; else sed -i "/^\[Settings\]/a $kv" "$f"; fi
  done
done

# libadwaita (GTK4): acento azul de Hyprintosh y esquinas
css="$home/.config/gtk-4.0/gtk.css"; save "$css"; touch "$css"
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

# --- Electron y Chromium: Wayland nativo y tema oscuro ---
for f in "$home/.config/electron-flags.conf" "$home/.config/chromium-flags.conf" "$home/.config/chrome-flags.conf"; do
  save "$f"
  grep -qs -- '--ozone-platform-hint=auto' "$f" || printf '%s\n' '--ozone-platform-hint=auto' '--enable-features=WaylandWindowDecorations' >> "$f"
done

# --- Qt: qt6ct (tema de iconos y estilo) ---
qt="$home/.config/qt6ct/qt6ct.conf"
if command -v qt6ct >/dev/null; then
  mkdir -p "$(dirname "$qt")"; save "$qt"; touch "$qt"
  grep -q '^\[Appearance\]' "$qt" || printf '[Appearance]\nstyle=Fusion\n' >> "$qt"
  grep -q '^icon_theme=' "$qt" && sed -i "s|^icon_theme=.*|icon_theme=$icon_theme|" "$qt" || sed -i "/^\[Appearance\]/a icon_theme=$icon_theme" "$qt"
  echo "Qt: configurado qt6ct. Falta exportar QT_QPA_PLATFORMTHEME=qt6ct (ver docs/tema.md)."
else
  echo "Qt: qt6ct no está instalado (sudo pacman -S qt6ct); sin él las apps Qt no siguen el tema."
fi

echo "GTK: tema=$gtk_theme iconos=$icon_theme"
[[ $gtk_theme == Adwaita ]] && echo "Sugerencia: sudo pacman -S adw-gtk-theme"
[[ $icon_theme == hicolor || $icon_theme == Adwaita ]] && echo "Sugerencia: instala whitesur-icon-theme desde el AUR"
echo "Copias en $backup. Reinicia las aplicaciones abiertas para ver el cambio."
