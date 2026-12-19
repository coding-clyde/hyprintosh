# Integración visual con aplicaciones externas

    scripts/install.sh      # incluye este paso

- **GTK 3/4:** `adw-gtk3` (si está instalado) + iconos WhiteSur, y acento azul y esquinas en `gtk-4.0/gtk.css`. El modo claro/oscuro lo cambia Hyprintosh con `gsettings` (esquema de color), y las apps lo siguen en vivo.
- **Electron y Chromium:** Wayland nativo (`--ozone-platform-hint=auto`).
- **Qt:** hace falta `qt6ct` y exportar `QT_QPA_PLATFORMTHEME=qt6ct` (por ejemplo en `~/.config/uwsm/env` o con `hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")` en tu `hyprland.lua`). Sin eso, las apps Qt no siguen el tema.
- **Ventanas:** `hypr/hyprintosh-glass.lua` pone esquinas redondeadas, desenfoque, sombra y bordes finos a todas las ventanas. Para quitarlo, borra su línea `require` en `hyprintosh.lua`.

Límites: las aplicaciones externas no pueden ser «Liquid Glass» de verdad (cada toolkit dibuja lo suyo); lo que se consigue es coherencia de colores, iconos, esquinas, desenfoque y sombras. Las apps con decoraciones propias (CSD de GTK, Electron) no usan los círculos de cierre/minimizar/monocle, que están en la barra superior (y en hyprbars si lo instalas).
Probado: el script es idempotente y no toca nada fuera de sus copias de seguridad (HOME de prueba). Sin verificar visualmente.
