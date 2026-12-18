# Hyprintosh

Un escritorio Linux inspirado en macOS, hecho con [Quickshell](https://quickshell.org) sobre Hyprland: barra de menús, Dock, Spotlight, Launchpad, Centro de control, Ajustes, Finder, Notas, Galería y un diseño **Liquid Glass** (cristal con desenfoque, refracción y reflejos).

> **Estado, sin adornos.** Todo el código está escrito y su lógica está probada con tests automáticos (ver *Pruebas*). Lo que **no** se ha podido probar es la ejecución dentro de Quickshell y Hyprland, porque el entorno de desarrollo no los tiene: ninguna ventana, panel ni plugin se ha visto funcionando en un escritorio real. Espera ajustes al estrenarlo. `PLAN.md` conserva las fases originales y no se ha modificado.

## Requisitos

- Hyprland (config Lua, 0.55 o posterior; desarrollado para 0.56) y Quickshell
- Qt 6 con `qt6-shadertools` (solo si recompilas shaders)
- Opcionales según la función: `kdeconnect`, `wl-clipboard`, `cliphist`, `rsync`, `kitty`, `polkit`, `libnotify`, `power-profiles-daemon`, `hyprlock`, `pacman-contrib`, `flatpak`, `yay`/`paru`, `poppler` (pdftotext), `pipewire`/`pulseaudio` (sonidos), `nmcli`, `brightnessctl`. Cada función comprueba lo que necesita y avisa si falta.

## Instalación

    scripts/install.sh                 # enlaza la shell en ~/.config/quickshell/hyprintosh
    qs -c hyprintosh                   # prueba a mano
    scripts/switch-to-hyprintosh.sh    # arranque con la sesión (con copia de seguridad)
    scripts/rollback-hyprintosh.sh     # vuelta atrás
    scripts/install-liquidglass.sh     # plugin hyprglass: cristal real en ventanas y paneles

## Liquid Glass

Dos capas, cada una con lo que técnicamente puede hacer (detalle en `docs/liquid-glass.md`):

- **Compositor (plugin `hyprglass`):** desenfoque dinámico real, refracción y dispersión cromática del borde, brillo especular, bisel y adaptación claro/oscuro en ventanas, barra, Dock, menús, Spotlight, Launchpad, Centro de control y notificaciones. Configuración en `hypr/hyprintosh-liquidglass.lua`. Sin el plugin, la shell sigue funcionando con el desenfoque normal.
- **Shell (shader propio `GlassLens`):** lente convexa con refracción real sobre el contenido de la propia shell (pomos del interruptor y del deslizador). Está compilado con `qsb` y renderizado con OpenGL (`docs/img/`).

Los valores de los presets son un punto de partida y hay que afinarlos a ojo contra las imágenes de referencia.

## Funciones

| Función | Dónde | Atajo |
|---|---|---|
| Spotlight (apps, archivos, cálculo; `?texto` busca por contenido) | `shell/modules/spotlight` | `SUPER+Espacio` |
| Centro de control, Ajustes, Notificaciones, Portapapeles | `shell/modules/*` | `SUPER+X`, `Z`, `A`, `V` |
| Launchpad, Mission Control, cambio de ventana | `shell/modules/*` | `SUPER+G`, `SUPER+CTRL+↑`, `ALT+Tab` |
| Snap: mitades, tercios, cuartos, centrar, maximizar | `Snap.qml`, `snap.js` | `SUPER+ALT+` flechas / `U I J K` / `E R T` / `C` / `Enter` |
| Monitor de actividad (procesos, CPU, RAM, GPU, sensores) | `modules/activity` | `SUPER+ALT+Esc` |
| Modo juego y modo presentación | `GameMode.qml` | `SUPER+ALT+M` / `P` |
| Perfiles de escritorio | `Profiles.qml` | Ajustes |
| Shortcuts: automatizaciones visuales con disparadores | `Automations.qml`, `Actions.qml` | Ajustes |
| Asistente integrado (acciones con permisos y confirmación) | `Assistant.qml` | `SUPER+ALT+A` |
| Share (archivos por KDE Connect) y Handoff | `Share.qml`, `Handoff.qml` | `SUPER+SHIFT+S` |
| Portapapeles universal (búsqueda, fijados, sincronización) | `Clipboard.qml`, `scripts/clipsync.sh` | `SUPER+V` |
| Centro de aplicaciones (pacman, AUR, Flatpak) | `AppCenter.qml` | `SUPER+SHIFT+A` |
| Calendario y recordatorios (lenguaje natural, `.ics`) | `Reminders.qml`, `CalendarEvents.qml` | `SUPER+R` |
| Búsqueda inteligente por contenido (SQLite FTS5) | `scripts/hyprintosh-index.py` | `?` en Spotlight |
| Time Machine (copias incrementales con rsync) | `TimeMachine.qml` | `SUPER+SHIFT+T` |
| Salvapantallas (reloj, fotos, aurora con shader) | `ScreenSaver.qml` | `SUPER+ALT+S` |
| Sonidos del sistema | `Sounds.qml` | Ajustes |
| Pantalla de bloqueo propia (opt-in) | `LockScreen.qml` | `SUPER+L` |
| Energía y batería avanzadas | `Power.qml`, `BatteryPage.qml` | Ajustes |
| Widgets personalizables | `WidgetStore.qml`, `modules/widgets` | Ajustes |

Todas las funciones se pueden lanzar también por IPC: `qs -c hyprintosh ipc call <objetivo> <función>` (por ejemplo `ipc call snap window left`, `ipc call mode toggle game`, `ipc call sound play trash`).

## Seguridad y datos

- **Bloqueo propio:** viene **desactivado**; por defecto se usa `hyprlock`. Con el bloqueo propio activo, si la shell muere con la sesión bloqueada el compositor mantiene el bloqueo y matar la shell no lo libera. Lee `docs/bloqueo.md` antes de activarlo.
- **Asistente y automatizaciones:** una automatización con comando de shell se ejecuta sin confirmación al dispararse; el asistente pide confirmación para lo destructivo, instalar, ejecutar comandos o apagar.
- **Portapapeles:** el historial se guarda en disco. La sincronización entre equipos no envía lo que parece una contraseña, clave o tarjeta, y tiene pausa.
- **Privacidad:** la búsqueda web del asistente envía la consulta a DuckDuckGo solo cuando se pide.
- Todo el estado propio va a `~/.config/hyprintosh/*.json`; los índices, a `~/.cache/hyprintosh/`.

## Pruebas

    for t in tests/*.test.mjs; do node --test "$t"; done     # lógica pura (node 22)
    python3 tests/search_index_test.py                       # indexador, con corpus real
    python3 tests/check_refs.py                              # cada Servicio.miembro usado existe

Qué cubren de verdad: rsync real (copia incremental con hardlinks, poda, restauración), el indexador con documentos reales (txt, md, docx, odt, xlsx, pdf), parsers de pacman/flatpak con muestras de formato, parser de recordatorios y de ICS en varias zonas horarias, `clipsync.sh` con `kdeconnect-cli` y `wl-paste` simulados, lectura de batería contra un sysfs simulado, y el shader renderizado con OpenGL por software.

Qué **no** cubren: la ejecución en Quickshell/Hyprland, `pacman`/`flatpak`/`pkexec` reales, dispositivos KDE Connect reales, sonidos reales del tema freedesktop, el plugin `hyprglass` y la pantalla de bloqueo en Wayland. El estado función a función está en `docs/ampliaciones.md`.

## Estructura

    shell/            shell Quickshell: components/, services/, modules/, shaders/
    hypr/             configuración Lua de Hyprland (atajos, cristal, reglas)
    scripts/          instalación, plugin de cristal, indexador, sincronización
    docs/             una página por función; docs/wiring/ explica el cableado
    tests/            tests automáticos
    PLAN.md           fases originales (no se modifica)
