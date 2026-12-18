# Sonidos del sistema

Sonidos de eventos con el tema freedesktop (`/usr/share/sounds/freedesktop/stereo/*.oga`). Respeta «No molestar»: solo suenan los errores y la batería baja. No se solapan: un sonido a la vez, y un error o aviso de batería puede interrumpir al que suena.

## Eventos

| Evento | Archivo del tema | Cuándo debería sonar |
|---|---|---|
| `login` | `desktop-login.oga` | Al arrancar la shell (inicio de sesión) |
| `notification` | `message-new-instant.oga` | Notificación nueva |
| `volume` | `audio-volume-change.oga` | Cambio de volumen (desactivado por defecto) |
| `screenshot` | `camera-shutter.oga` | Captura hecha |
| `trash` | `trash-empty.oga` | Envío a la papelera |
| `error` | `dialog-error.oga` | Error (prioritario) |
| `reminder` | `alarm-clock-elapsed.oga` | Recordatorio |
| `device` | `device-added.oga` | Dispositivo conectado |
| `battery-low` | `battery-low.oga` | Batería baja (prioritario) |
| `lock` | `service-logout.oga` | Bloqueo de sesión (el tema no trae sonido de bloqueo) |

## Uso

- Ajustes > Sonidos: activación general, volumen, un interruptor por evento y «Probar» en cada uno.
- IPC: `qs -c hyprintosh ipc call sound play <evento>`. Respeta la activación y «No molestar».

## Reproductor y configuración

Se usa el primero que haya en este orden: `pw-play` (pipewire), `paplay` (pulseaudio-utils), `ffplay` (ffmpeg). La orden se pasa como argv, sin shell.

`~/.config/hyprintosh/sounds.json`: `enabled`, `volume` (0 a 1) y `events` (un booleano por evento).

## Piezas

| Pieza | Función |
|---|---|
| `shell/services/sounds.js` | Lógica pura: eventos, reproductor, orden de reproducción, anti-solapado |
| `shell/services/Sounds.qml` | Servicio: configuración, búsqueda del archivo, reproducción |
| `shell/modules/settings/pages/SoundsPage.qml` | Página de Ajustes |
| `tests/sounds.test.mjs` | Pruebas de `sounds.js` (`node --test tests/`) |

Anti-solapado: el mismo evento no se repite en menos de 300 ms; con otro sonido en curso, lo normal se descarta y lo urgente interrumpe.

## Dependencias

- Tema freedesktop: en Arch, el paquete `sound-theme-freedesktop`. Sin él, el evento avisa en Ajustes de qué archivo falta.
- Un reproductor: `pipewire` (`pw-play`), `pulseaudio-utils` (`paplay`) o `ffmpeg` (`ffplay`).

## Pruebas

**Probado:**

- `node --test tests/sounds.test.mjs`: 13 pruebas (mapa de eventos, No molestar, rutas, elección de reproductor, órdenes con volumen limitado, anti-solapado). Con la pausa de anti-solapado cambiada a 0, una prueba falla.
- Búsqueda del archivo en el tema: un archivo presente en la segunda carpeta (con espacios en la ruta) se encuentra y uno ausente devuelve código 1.
- Reproducción real con `ffplay` sobre un `.oga` generado con ffmpeg: termina con código 0 usando un controlador de audio ficticio (`SDL_AUDIODRIVER=dummy`). No se oyó nada.
- `qmllint` sobre `Sounds.qml` y `SoundsPage.qml`: sin errores de sintaxis.

**No probado:**

- Ningún sonido real del tema freedesktop: no está instalado en esta máquina y tampoco hay `pw-play` ni `paplay`. Los nombres de archivo siguen el estándar de freedesktop, pero hay que comprobarlos en tu tema.
- Que suene por la tarjeta de audio, el volumen efectivo y la interrupción de un sonido en curso.
- El disparo de los eventos desde los servicios reales (notificaciones, capturas, papelera, batería...): eso queda en el cableado.
- El sonido de `login` al arrancar la sesión.
