# Frente E: búsqueda por contenido, salvapantallas y sonidos (cableado)

Ficheros nuevos y modificados por este frente. Lo que está aquí **no está conectado** a `shell.qml` ni a Ajustes: eso lo hace quien integre.

| Fichero | Estado |
|---|---|
| `scripts/hyprintosh-index.py` | nuevo: indexador SQLite FTS5 |
| `shell/services/SmartSearch.qml` | nuevo |
| `shell/services/Spotlight.qml` | modificado (integración `?texto`) |
| `shell/modules/settings/pages/SmartSearchPage.qml` | nuevo |
| `tests/search_index_test.py` | nuevo |
| `shell/services/ScreenSaver.qml` | nuevo |
| `shell/modules/screensaver/ScreenSaverWindow.qml`, `ClockStyle.qml`, `PhotosStyle.qml`, `AuroraStyle.qml` | nuevos |
| `shell/modules/settings/pages/ScreenSaverPage.qml` | nuevo |
| `shell/shaders/aurora.vert`, `aurora.frag` (+ `.qsb`) | nuevos |
| `shell/services/sounds.js`, `shell/services/Sounds.qml` | nuevos |
| `shell/modules/settings/pages/SoundsPage.qml` | nuevo |
| `tests/sounds.test.mjs` | nuevo |
| `docs/smart-search.md`, `docs/salvapantallas.md`, `docs/sonidos.md` | nuevos |

## 1. `shell/shell.qml`

Imports (`qs.modules.screensaver` no estaba):

```qml
import qs.modules.screensaver
```

Instancias (una ventana por monitor, en `ShellRoot`, junto a `SpotlightWindow`):

```qml
Variants { model: Quickshell.screens; ScreenSaverWindow {} }
```

Arranque de Sounds: un singleton solo existe cuando alguien lo referencia. Para que el sonido de `login` suene al arrancar y funcione el IPC, referenciarlo en el arranque:

```qml
Component.onCompleted: {
    console.info("[hyprintosh] shell iniciada");
    void Sounds.config;   // instancia el servicio (sonido de inicio de sesión)
}
```

`ScreenSaver` ya queda instanciado por `ScreenSaverWindow` (su `visible` lo referencia). `SmartSearch` lo arranca `Spotlight` (ver sección 3).

IpcHandler (formato de los existentes):

```qml
IpcHandler {
    target: "screensaver"

    function show(): void { ScreenSaver.show(); }
    function hide(): void { ScreenSaver.hide(); }
    function toggle(): void { ScreenSaver.active ? ScreenSaver.hide() : ScreenSaver.show(); }
}

IpcHandler {
    target: "sound"

    function play(name: string): void { Sounds.play(name, false); }
}
```

Uso: `qs -c hyprintosh ipc call screensaver toggle` · `qs -c hyprintosh ipc call sound play trash`.

Búsqueda por contenido no necesita IPC: se usa desde Spotlight con `?`.

## 2. Ajustes (`shell/modules/settings/SettingsWindow.qml`, lista `pages`)

```qml
{ title: "Búsqueda", file: "SmartSearchPage.qml" },
{ title: "Salvapantallas", file: "ScreenSaverPage.qml" },
{ title: "Sonidos", file: "SoundsPage.qml" },
```

Colocar después de «Modos, perfiles y Snap» o donde convenga. Los tres ficheros de página ya existen.

## 3. Cómo se cablea Spotlight con SmartSearch

Ya hecho en `Spotlight.qml` (no hay que tocarlo):

1. `readonly property bool contentMode` es true si la consulta empieza por `?`.
2. Con `?`, `onQueryChanged` no lanza la búsqueda de archivos: arranca `contentDebounce` (220 ms) que llama a `SmartSearch.search(texto sin ?)`.
3. `results` devuelve `SmartSearch.hits` convertidos por `contentResult` (sección «Contenido de documentos», título = nombre, subtítulo = fragmento en texto plano + carpeta, `Enter` = `Files.open`). Si la búsqueda está desactivada en Ajustes, muestra una fila que lo indica.
4. `Component.onCompleted: SmartSearch.refreshStatus()` instancia `SmartSearch`, que a los 20 s lanza el primer reindexado y luego cada N minutos (`intervalMin`).

Lo que **falta** y es opcional, en `shell/modules/spotlight/SpotlightWindow.qml` (no tocado aquí): pintar `snippetHtml` (con `<b>` para lo encontrado) en lugar del subtítulo de texto plano. Usar `Text { textFormat: Text.StyledText; text: row.modelData.snippet }` para esa fila; el HTML ya viene escapado.

## 4. Atajos Lua propuestos (`hypr/hyprintosh-binds.lua`, sin cambios aquí)

Atajos ocupados comprobados: `SUPER+Q/D/F/E/Return/Escape/Print`, `SUPER+ALT+` (snap: flechas y letras E R T U I J K C Return; actividad en Escape; modos en P y M; `ALT+Space` flotante), `SUPER+SHIFT+Print`.

| Atajo | Acción | Comentario |
|---|---|---|
| `SUPER+ALT+S` | `ipc(mod .. " + ALT + S", "screensaver toggle")` | Libre. Salvapantallas al momento |

Búsqueda y sonidos no necesitan atajo propio. Si se quiere, proponer uno tras comprobar choques con el fichero de atajos.

## 5. Eventos de sonido: quién llama a `Sounds.play`

Ningún servicio existente se ha tocado. Cada uno llama cuando corresponda (`Sounds.play(nombre, false)`):

| Evento | Dónde disparar |
|---|---|
| `notification` | al llegar una notificación (`services/Notifications.qml`) |
| `screenshot` | al terminar una captura (`services/Screenshot.qml`) |
| `trash` | al enviar a la papelera (`services/Files.qml`, función `trash`) |
| `battery-low` | una vez al cruzar el umbral de batería baja (servicio de batería/System) |
| `device` | al conectar un dispositivo (KDE Connect o USB) |
| `reminder` | al dispararse un recordatorio (calendario) |
| `volume` | al cambiar el volumen (`services/Audio.qml`; desactivado por defecto) |
| `lock` | al bloquear desde `IpcHandler session.lock` de `shell.qml` |
| `error` | en fallos que el usuario debe ver |

## 6. Dependencias externas

| Dependencia | Para qué | Si falta |
|---|---|---|
| `python3` con SQLite FTS5 | indexador | Ajustes > Búsqueda lo indica (`pythonOk`) |
| `pdftotext` (poppler) | PDF con contenido | PDF solo por nombre; aviso en Ajustes |
| `hyprlock` | bloquear al salir del salvapantallas | aviso con `notify-send` si existe |
| `notify-send` | aviso de falta de hyprlock | opcional |
| `pw-play` / `paplay` / `ffplay` | reproducir sonidos (uno basta) | aviso en Ajustes > Sonidos |
| `sound-theme-freedesktop` | archivos `.oga` | aviso con el archivo que falta |
| Quickshell con `Quickshell.Wayland` (`IdleMonitor`) | inactividad del salvapantallas | comprobar la versión instalada |

## Pruebas (resumen; detalle en `docs/smart-search.md`, `docs/salvapantallas.md`, `docs/sonidos.md`)

- Indexador: `python3 tests/search_index_test.py`, 38 pruebas pasan; dos mutaciones se detectan.
- Sonidos: `node --test tests/sounds.test.mjs`, 13 pruebas pasan; una mutación se detecta.
- Shader aurora: compilado con `qsb` y renderizado con OpenGL offscreen (`docs/img/aurora-render.png`).
- qmllint sobre los QML nuevos y modificados: sin errores de sintaxis.
- **No probado en Quickshell**: ningún componente de la shell se ha ejecutado en Hyprland ni en Quickshell. Eso incluye IdleMonitor, las ventanas, el foco del teclado, las páginas de Ajustes y los sonidos reales del tema.
