# Continuidad: Compartir, Handoff y portapapeles universal

Estado: lógica y `clipsync.sh` probados con node y con un kdeconnect-cli y un wl-paste falsos. La interfaz QML
(ventanas, paneles, servicios Share/Handoff/Clipboard) **no se ha ejecutado**: no hay Quickshell instalado aquí.

## Qué hace

- **Compartir** (`shell/modules/share/ShareWindow.qml`, `shell/services/Share.qml`): elige un dispositivo
  emparejado y alcanzable, añade archivos por ruta absoluta o `file://` y envía. Cada archivo es una orden
  `kdeconnect-cli -d ID --share=RUTA` con argv (sin `sh -c`); el resultado se muestra por archivo.
  Historial en `~/.config/hyprintosh/share.json` (100 entradas). Observa `~/Downloads` cada 4 s con `find`
  y avisa de archivos nuevos (notify-send). **Limitación**: no distingue si llegaron por KDE Connect o por el
  navegador; la etiqueta dice «Nuevo en Descargas».
- **Handoff** (`shell/services/Handoff.qml`): antes de abrir Compartir captura la ventana activa
  (`hyprctl -j activewindow`) y el portapapeles (`wl-paste --no-newline`). Según la app:
  Notas, Visor y Galería envían el archivo que tienen abierto (`AppWindows`); el navegador envía la URL del
  portapapeles; el resto envía el portapapeles (URL o texto con `--share-text=`).
  **Limitaciones**: Finder no expone su selección (solo la carpeta), así que la carpeta se rechaza; Galería y
  Visor envían el último archivo abierto desde la app, no el que estés mirando si has navegado dentro.
- **Portapapeles universal** (`shell/modules/clipboard/ClipboardPanel.qml`,
  `shell/services/Clipboard.qml`):
  - búsqueda con `tipo:texto|imagen|enlace`, `fecha:hoy|ayer|semana|mes|AAAA-MM-DD`, `fijados`, `"frases"`, `-excluir`
    (`continuity.js`, `searchClips`). La fecha es la **primera vez que el panel vio el elemento**: cliphist no guarda hora.
  - fijados (por texto) y snippets persistentes en `~/.config/hyprintosh/clipboard-extra.json`.
  - conmutador de sincronización: arranca `scripts/clipsync.sh watch` como Process y escribe
    `clipsync.devices`. Botón de pausa: crea/quita `clipsync.paused`.
- **Ajustes → Continuidad** (`ContinuityPage.qml`): abre Compartir, activa la observación de Descargas,
  sincronización, pausa y dispositivos.

## Cambios en lo existente

- `scripts/clipsync.sh`: pausa (`CLIPSYNC_PAUSED=1` o fichero `clipsync.paused`); el patrón de contraseña
  `contrase.{1,2}a` pasa a `contrase[^[:space:]]{1,4}a` para que el grep en C locale (bytes) y el JS (unidades)
  coincidan con «contraseña» en NFD. Cabecera de uso actualizada.
- `shell/services/continuity.js`:
  - `handoffPlan`: si los elementos vienen del portapapeles, el `kind` es `other` (antes quedaba `notes`).
  - `dateRange`: usa medianoches locales (no suma 24 h), rechaza fechas inexistentes (`2026-02-30`).
  - `parseQuery`: una comilla sin cerrar hace frase hasta el final (antes quedaba como término literal).
  - `SENSITIVE_PATTERNS`: mismo cambio de contraseña que en `clipsync.sh`.
- `shell/services/KdeConnect.qml`: `sendText` usa `--share-text=TEXTO` (antes el texto iba como argumento
  separado y un texto que empezara por `--` se leía como opción).
- `shell/modules/settings/pages/KdeConnect.qml`: fila «Compartir archivos» (abre Compartir).

## Qué se probó de verdad (`node --test tests/continuity.test.mjs`: 41 ok)

- Lógica pura: validación de ids y rutas, órdenes argv (una ruta con `$(...)` y comillas llega como un único
  argumento), URL y texto, estado de dispositivos, historial, detección de archivos recibidos (dos lecturas
  estables, temporales y ocultos ignorados, re-notificación tras borrar), `find -printf`, plan de Handoff,
  sensibilidad contra `tests/clipboard-sensitive.json`, consultas, fechas y `stampSeen`.
- `scripts/clipsync.sh` con `wl-paste` y `kdeconnect-cli` **falsos en un PATH temporal** y dos equipos simulados
  (A y B, cada uno con su estado y su portapapeles). La entrega entre equipos es asíncrona, como la red real.
  - Sin rebote infinito: una copia de A genera exactamente un envío a B y un eco de B a A, que A descarta por
    hash; esperar más no genera nada. Copias posteriores siguen funcionando en ambos sentidos.
  - Sin contraseñas: contraseña, clave privada y tarjeta no se envían y el registro no contiene el texto.
    `CLIPSYNC_FILTER=0` lo desactiva.
  - Respeta la pausa: `CLIPSYNC_PAUSED=1` y el fichero de pausa no envían nada, y lo copiado en pausa no se
    marca como visto (al volver a copiarlo, sí se envía).
  - Exclusión de apps, tamaño máximo, binarios, duplicados seguidos, pausa de envío (`CLIPSYNC_COOLDOWN`),
    texto con metacaracteres por `--share-text=` (no ejecuta nada: se comprueba que no aparece `pwned`),
    error con mensaje si faltan herramientas.
- `qmllint` sobre los 8 ficheros QML tocados: 0 errores. Los avisos `Singleton was not found` son los mismos
  que dan los singletons existentes en este entorno (no hay qmldir); uno por fichero singleton, como antes.

## Qué NO se probó

- Ninguna ventana, panel ni página se ha renderizado ni pulsado: no hay Quickshell ni Hyprland aquí.
  Los bindings, `Process` con `onExited: (code, status)` y los `FileView` (`onAdapterUpdated`, `onLoadFailed`)
  están escritos siguiendo los patrones del repo, pero no comprobados en ejecución.
- kdeconnect-cli real: no hay dispositivos ni demonio. Los argumentos siguen la forma documentada
  (`-d ID --share=RUTA`, `--share-text=`, `--send-clipboard`), pero no se ha enviado nada de verdad.
- Notificaciones (notify-send) y su aspecto.
- Que `hyprctl -j activewindow` devuelva la clase/título esperados para cada app integrada (se asume el título
  «Finder», «Notas», «Visor», «Galería», como en los `FloatingWindow`).
- El sincronizador con un `wl-paste --watch` real (los eventos de copia se simulan ejecutando `watch` una vez).
- Rendimiento del escaneo de Descargas con carpetas muy grandes (`find` cada 4 s).

## Pendiente o decidido así

- Pausa: el script no tenía pausa; se añadió. Lo que no hace: no vuelve a enviar lo copiado durante la pausa
  (a propósito; si se quiere, el contenido pausado se podría reenviar al reanudar).
- Un contenido distinto copiado dentro de `CLIPSYNC_COOLDOWN` se descarta sin reintento (ya era así en el
  script; el cooldown por defecto es 1 s).
- La detección de sensibilidad es heurística (patrones y Luhn). Puede fallar en ambos sentidos.
