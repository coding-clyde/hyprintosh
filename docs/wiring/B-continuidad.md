# Frente B: Compartir, Handoff y portapapeles universal (cableado pendiente)

Archivos nuevos o reescritos del frente (detalle y pruebas en `docs/continuidad.md`):

- Lógica pura: `shell/services/continuity.js` (ya existía; corregido).
- Servicios: `shell/services/Share.qml`, `shell/services/Handoff.qml`; reescritos: `shell/services/Clipboard.qml`, `shell/services/KdeConnect.qml` (solo `sendText`).
- Ventana: `shell/modules/share/ShareWindow.qml`.
- Paneles y Ajustes: `shell/modules/clipboard/ClipboardPanel.qml` (reescrito), `shell/modules/settings/pages/ContinuityPage.qml` (nuevo), `shell/modules/settings/pages/KdeConnect.qml` (una fila más).
- Script: `scripts/clipsync.sh` (corregido; pausa añadida).
- Pruebas: `tests/continuity.test.mjs`, fixture `tests/clipboard-sensitive.json`.

## 1. `shell/shell.qml`: imports

```qml
import qs.modules.share
```

Los módulos no tienen qmldir; se importan igual que el resto.

## 2. `shell/shell.qml`: instancias

Junto a `ActivityWindow {}` y `NotesWindow {}`:

```qml
ShareWindow {}
```

Esta instancia también hace arrancar `Share` (observa Descargas y guarda el historial).

## 3. `shell/shell.qml`: IpcHandler

Después del bloque `target: "panel"`:

```qml
IpcHandler {
    target: "share"

    function toggle(): void { Share.toggle(); }
}
```

## 4. Ajustes: entrada de página

En `shell/modules/settings/SettingsWindow.qml`, en `pages`, después de la línea de "KDE Connect":

```qml
{ title: "Continuidad", file: "ContinuityPage.qml" }
```

## 5. Atajos Lua propuestos (`hypr/hyprintosh-binds.lua`)

Sin choque con los existentes (SUPER+V ya es el portapapeles, SUPER+X el centro de control):

```lua
ipc(mod .. " + SHIFT + S", "share toggle")
```

## 6. Dependencias externas

- `kdeconnect` (kdeconnect-cli y el demonio con D-Bus): envío y dispositivos. Sin él, Compartir lo dice.
- `wl-clipboard` (wl-paste, wl-copy): portapapeles, Handoff del texto y `clipsync.sh`.
- `cliphist`: historial (ya existía).
- `libnotify` (notify-send): avisos de archivos nuevos. Sin él, no hay aviso (la ventana lo indica).
- `hyprctl`: ventana activa para Handoff (ya se usa en Snap).
- Rutas: `clipsync.sh` se localiza con `Quickshell.shellDir + "/../scripts/clipsync.sh"` (como `SmartSearch`), así que el repo debe quedar en su sitio.

## 7. Ficheros que escriben los servicios (no hace falta crearlos)

- `~/.config/hyprintosh/share.json`: historial y opción de observar Descargas.
- `~/.config/hyprintosh/clipboard-extra.json`: fijados, snippets, hora de primera vista, sincronización.
- `~/.config/hyprintosh/clipsync.devices`: dispositivos a los que sincronizar (lo lee `clipsync.sh` en cada copia).
- `~/.config/hyprintosh/clipsync.paused`: existe mientras está en pausa (lo respeta `clipsync.sh`).
