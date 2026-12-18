# Bloqueo de pantalla (frente F)

Estado: lógica probada con node (`tests/lock.test.mjs`). La pantalla de bloqueo propia (`LockScreen.qml`, `LockSurface.qml`) está escrita pero NO se ha ejecutado en una sesión Wayland real: no hay quickshell instalado en el entorno de desarrollo. Por defecto sigue valiendo hyprlock.

## API de Quickshell usada

Versión de referencia: documentación de Quickshell v0.3.2 (quickshell.org/docs/v0.3.2). Las páginas de la v0.2.1 y master se intentaron leer; la v0.3.2 fue la que se pudo leer completa. Hay que fijar la misma versión que la instalada en el equipo (`qs --version`).

`Quickshell.Wayland` - `WlSessionLock`:
- `locked: bool` (escribible). Solo un WlSessionLock puede estar bloqueado a la vez.
- `secure: bool` (solo lectura). Pasa a true cuando el compositor confirma que todas las pantallas están cubiertas.
- `surface: Component` (propiedad por defecto). Se instancia una vez por pantalla y debe crear un `WlSessionLockSurface`.
- Según la documentación: si el WlSessionLock se destruye o Quickshell sale sin poner `locked` a false, los compositores conformes mantienen la pantalla bloqueada con un color sólido.

`Quickshell.Wayland` - `WlSessionLockSurface`:
- `screen: ShellScreen` (solo lectura), `width`, `height`, `visible`, `contentItem`, `data`.
- `color: color` (por defecto blanco; se usa "black").

`Quickshell.Services.Pam` - `PamContext`:
- `config: string` (por defecto "login"; busca /etc/pam.d/<config>), `configDirectory` (por defecto /etc/pam.d), `user: string`.
- Lectura: `message`, `messageIsError`, `responseRequired`, `responseVisible`, `active`.
- Funciones: `start(): bool`, `respond(response: string)`, `abort()`.
- Señales: `pamMessage()`, `completed(result: PamResult)`, `error(error: PamError)`.
- No pude leer la página de `PamResult`/`PamError` (el permiso de la URL fue denegado). Por eso el código solo compara `result === PamResult.Success` y trata cualquier otro valor como fallo. Los nombres de los demás valores NO están verificados.

Fuentes: https://quickshell.org/docs/v0.3.2/types/Quickshell.Wayland/WlSessionLock , .../WlSessionLockSurface , https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Pam/PamContext

## Cómo funciona

- `shell/services/LockScreen.qml` (singleton). `lock()` lanza `hyprlock` si `custom` está desactivado; si está activado (en `~/.config/hyprintosh/lock.json`, `{"custom": true}`), bloquea con su propia pantalla. `startTest()` bloquea 10 s y se desbloquea solo. La contraseña vive solo en memoria durante la llamada a PAM. Tras 5 fallos se aplica la espera de `lock.js` (30 s, 60 s... tope 15 min).
- `shell/modules/lock/LockSurface.qml`: una por monitor; fondo del fondo de pantalla (`Wallpapers.pathFor`) desenfocado con MultiEffect, reloj, fecha, campo de contraseña con sacudida, batería.

## Recuperación si la shell se cuelga con la sesión bloqueada

Riesgo: con ext-session-lock, si el proceso que sostiene el bloqueo muere, el compositor mantiene la pantalla bloqueada. Quickshell lo documenta así. Por tanto matar la shell NO desbloquea.

Pasos, de menos a más drásticos:
1. Esperar: el bloqueo propio nunca se cuelga por fallos de contraseña (solo hay esperas).
2. Desde otra TTY (Ctrl+Alt+F2 o F3), sin mover la sesión gráfica: `loginctl list-sessions` para ver el id de la sesión y `loginctl unlock-session <id>`. ATENCIÓN: NO está verificado que esto libere un bloqueo ext-session-lock. `unlock-session` envía la señal Unlock de logind, y solo sirve si el cliente de bloqueo la escucha. Quickshell no la escucha por defecto (no lo comprobé en la documentación). Tratar esta vía como "probablemente no funciona" hasta probarla.
3. Desde otra TTY: `pkill -f quickshell` no libera el bloqueo (ver arriba), pero permite reiniciar la shell para que vuelva a registrar el estado.
4. Si nada funciona: salir de Hyprland desde otra TTY (`hyprctl dispatch exit` si hay socket accesible, o matar el proceso de Hyprland de tu usuario con `pkill -u $USER Hyprland`), con pérdida de trabajo no guardado. Confirmar antes en la documentación de Hyprland.
5. Último recurso: SSH desde otro equipo o SysRq (REISUB).

Antes de activar el bloqueo propio en el equipo real: probar el modo prueba (10 s) y comprobar que hyprlock sigue disponible como vía de salida.

## Reemplazos para el cableado (lo aplica el frente de integración)

- `shell.qml`, IpcHandler `session`: cambiar `function lock(): void { Quickshell.execDetached(["hyprlock"]); }` por `function lock(): void { LockScreen.lock(); }` y añadir `import qs.services` (ya existe). Con el bloqueo propio desactivado, el comportamiento es idéntico (lanza hyprlock).
- `shell/modules/session/SessionMenu.qml`, entrada "lock": quitar `cmd` y `need`, poner `custom: "lock"`, y en `onClicked` antes de `execDetached`: `if (modelData.custom === "lock") { Panels.close(); LockScreen.lock(); return; }`. `LockScreen.lock()` decide: hyprlock si el bloqueo propio está desactivado, pantalla propia si está activado.
- Ajustes: en `shell/modules/settings/SettingsWindow.qml`, añadir `{ title: "Bloqueo de pantalla", file: "LockPage.qml" }` (no lo hice: no se puede editar ese archivo).
- Atajo: `hypr/hyprintosh-binds.lua` ya tiene `mod + L` -> `session lock`; no cambia.
