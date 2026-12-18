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

Todo el código está escrito y **cableado** en `shell.qml`, Ajustes y atajos. "Lógica probada" significa tests automáticos pasando (ver README); **ninguna función se ha ejecutado aún dentro de Quickshell/Hyprland**, así que ninguna está "terminada" hasta que se pruebe en tu equipo.

| Función | Lógica probada | Sin probar |
|---|---|---|
| Liquid Glass: shader de controles | Sí: compilado y renderizado con OpenGL | Aspecto en Hyprland |
| Liquid Glass: ventanas y capas (plugin hyprglass) | Config Lua y script | Plugin con tu Hyprland, afinado de presets |
| Snap avanzado | Geometría | Llamada Lua de mover/redimensionar (sondea variantes) |
| Modo juego y presentación | Planes de ejecución | `hyprctl eval`, restauración |
| Perfiles de escritorio | Instantánea y saneado | Disposición de ventanas (no se guarda) |
| Monitor de actividad | Recolector con datos reales | Ventana |
| Shortcuts (automatizaciones) | Validación y disparadores | Editor y ejecución real de acciones |
| Asistente integrado | 39 frases, permisos, confirmación | Panel, búsqueda web real |
| Share y Handoff | Planes y rutas | `kdeconnect-cli` real; Finder no expone su selección |
| Portapapeles universal | `clipsync.sh` con equipos simulados | Sincronización real |
| Centro de aplicaciones | Parsers con muestras | pacman/flatpak/pkexec reales |
| Calendario y recordatorios | Parser en español, ICS, recurrencias | Panel, avisos reales |
| Búsqueda inteligente | Indexador con corpus real | Integración en Spotlight |
| Time Machine | rsync real | Ventana, temporizador, disco externo |
| Salvapantallas | Shader renderizado | `IdleMonitor`, ventanas |
| Sonidos | Selección de archivo y reproducción | Tema freedesktop real |
| Pantalla de bloqueo propia (opt-in) | Contador de fallos | API PAM/WlSessionLock, recuperación (no verificada) |
| Energía y batería | Decisión y lectura sysfs simulada | Umbral con pkexec, UI |
| Widgets personalizables | Modelo de datos | Renderizado y arrastre |
| Integración multidispositivo | Vía KDE Connect (Share, Handoff, portapapeles) | Dispositivos reales |
