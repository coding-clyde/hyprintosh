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
| Stage Manager (grupos por aplicación, franja animada, espacio `special:stage`) | hecho; lógica sobre ventanas reales, sin probar en Hyprland |
| KDE Connect (dispositivos, batería, pareado, portapapeles, texto, ping, envío de archivos desde Finder; notificaciones y multimedia por los servicios propios) | hecho; consulta probada con `kdeconnect-cli`/`busctl` simulados |
| Fondos dinámicos (por monitor, por hora, con tema, tema oscuro nocturno, vídeo con mpvpaper) | hecho; selección de fondo probada con node |
| Widgets (reloj, calendario, multimedia, sistema; arrastrables) | hecho |
| Liquid Glass en ventanas y apps externas | hecho (`hypr/hyprintosh-glass.lua`, `scripts/install-theme.sh`, `docs/tema.md`) |
| Centro de notificaciones agrupado, historial y No molestar | hecho |

## Segunda tanda (esta rama)

Estados: **probado** = comprobado de verdad aquí; **parcial** = código escrito, parte sin poder comprobar; **pendiente** = no empezado.

| Función | Estado |
|---|---|
| Liquid Glass: shader de refracción para controles (`GlassLens`, pomos de interruptor y deslizador) | probado (compilado y renderizado con OpenGL; `docs/liquid-glass.md`) |
| Liquid Glass: ventanas, barra, Dock, menús, Spotlight, Launchpad, Centro de control y notificaciones vía plugin hyprglass | parcial: configuración y scripts listos, falta probarlo en Hyprland y afinar a las imágenes de referencia |
| Liquid Glass en Gallery, visor PDF y Quick Look | pendiente: se dejan opacos a propósito (visores de contenido) hasta decidir |
| Snap avanzado (mitades, tercios, cuartos, cuadrículas, centrar; repetir = dos tercios/tercio) | parcial: geometría probada con node (monitores con escala y zonas reservadas); el envío usa la API Lua de Hyprland, cuya firma de mover/redimensionar no pude verificar: sondea variantes y avisa en Ajustes si ninguna responde |
| Modo juego y modo presentación | parcial: lógica probada; la restauración al salir usa `hyprctl reload` y no se ha ejecutado en Hyprland |
| Perfiles de escritorio (tema, fondos, Dock, widgets, fuente, barra) | parcial: instantánea y saneado probados con node; falta guardar la disposición de ventanas |
| Monitor de actividad (procesos, CPU por núcleo, memoria, GPU, sensores, cerrar/forzar) | parcial: el recolector se ejecutó contra datos reales del sistema; la ventana solo pasó `qmllint` |
| Hyprintosh Shortcuts (acciones encadenadas y combinaciones de teclas) | hecho en código (`modules/shortcuts`, `services/Workflows.qml`); sin probar en Hyprland |
| Hyprintosh Share, Handoff | pendiente (partirán de los servicios de KDE Connect ya existentes) |
| Portapapeles universal (búsqueda y sincronización) | pendiente: existe historial local (`ClipboardPanel`) y envío por KDE Connect |
| Centro de aplicaciones | pendiente |
| Calendario y recordatorios | pendiente: existe el calendario emergente |
| Búsqueda inteligente por contenido | pendiente |
| Asistente integrado | pendiente |
| Time Machine para Linux | pendiente |
| Salvapantallas y sonidos del sistema | pendiente |
| Pantalla de bloqueo personalizada | pendiente (ahora se usa `hyprlock`) |
| Energía y batería avanzadas | pendiente: existe la página básica |
| Widgets personalizables | parcial: ya hay 4 arrastrables; falta un editor |
| Integración multidispositivo | parcial: KDE Connect ya integrado (ver arriba) |

## Auditoría

| Hallazgo | Corrección |
|---|---|
| Con config Lua (Hyprland >= 0.55) `hyprctl dispatch killactive` y similares fallan | `services/Hypr.qml` traduce dispatchers a `hl.dsp.*` (`hypr.js`, probado con node); barra, luces, Dock, menús, sesión y Mission Control lo usan; hyprbars usa expresiones Lua |
| Iconos "sin textura" | `AppIcon` dibuja una ficha con inicial si el tema no trae el icono. Instala el tema para verlos reales: `whitesur-icon-theme` (AUR); `scripts/install-icons.sh` lo aplica |
| `SUPER+Q` abría kitty (config base de Hyprland) | `hyprintosh-binds.lua` hace unbind+bind |
