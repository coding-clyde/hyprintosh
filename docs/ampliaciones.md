# Ampliaciones: estado

Leyenda: hecho = código publicado y comprobado solo en sintaxis/lógica; pendiente = no empezado.

| Función | Estado |
|---|---|
| Atajos obligatorios sobre cualquier config base | hecho (`hypr/hyprintosh-binds.lua`) |
| Iconos sin "sin textura" (`AppIcon` con ficha de respaldo) | hecho |
| Barra con iconos propios y luces cerrar/minimizar/monocle | hecho |
| Brillo universal (panel, ddcutil, software) | hecho (`docs/brillo.md`); analizadores probados con ejemplos, sin hardware real |
| Terminal Kitty Liquid Glass + mini fetch | hecho (`scripts/install-terminal.sh`); instalación probada en HOME de prueba, aspecto sin ver en pantalla |
| Finder (iconos/lista, búsqueda, papelera, copiar/cortar/pegar, renombrar) | hecho (`modules/finder`) |
| Quick Look (Espacio) | hecho en Finder; en el Escritorio vía menú |
| Notas (Markdown, autoguardado, formato, búsqueda) | hecho (`modules/notes`, carpeta Documentos/Notas) |
| Galería (imágenes y vídeos) | hecho; los vídeos se reproducen con mpv (o la app del sistema) |
| Visor de PDF y documentos | hecho con poppler; Office/ODF vía LibreOffice si está instalado |
| Stage Manager | pendiente |
| KDE Connect | pendiente |
| Fondos dinámicos | pendiente |
| Widgets | pendiente |

## Auditoría

| Hallazgo | Corrección |
|---|---|
| Con config Lua (Hyprland >= 0.55) `hyprctl dispatch killactive` y similares fallan | `services/Hypr.qml` traduce dispatchers a `hl.dsp.*` (`hypr.js`, probado con node); barra, luces, Dock, menús, sesión y Mission Control lo usan; hyprbars usa expresiones Lua |
| Iconos "sin textura" | `AppIcon` dibuja una ficha con inicial si el tema no trae el icono. Instala un tema para verlos reales: `sudo pacman -S papirus-icon-theme` y `gsettings set org.gnome.desktop.interface icon-theme Papirus` |
| `SUPER+Q` abría kitty (config base de Hyprland) | `hyprintosh-binds.lua` hace unbind+bind |
