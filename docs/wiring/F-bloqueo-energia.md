# Frente F: bloqueo de pantalla y energía avanzada

Documentos: `docs/bloqueo.md`, `docs/energia.md`. Pruebas: `tests/lock.test.mjs` (7 pruebas), `tests/power.test.mjs` (18 pruebas). Ejecutar cada archivo por separado con `node --test tests/lock.test.mjs` (node 22 no acepta un directorio como argumento).

## Archivos nuevos
- `shell/modules/lock/lock.js`, `shell/modules/lock/LockSurface.qml`
- `shell/services/LockScreen.qml` (singleton), `shell/services/power.js`, `shell/services/Power.qml` (singleton)
- `shell/modules/settings/pages/LockPage.qml`
- `docs/bloqueo.md`, `docs/energia.md`, `docs/ejemplos/hyprintosh-charge-threshold.service.example` (no instalado)

## Archivos modificados
- `shell/modules/settings/pages/BatteryPage.qml`: añadidas las secciones de energía avanzada. La parte original se mantiene.

## Cableado pendiente (lo hace el frente de integración)

1. `shell/shell.qml`, IpcHandler `session`: cambiar
   `function lock(): void { Quickshell.execDetached(["hyprlock"]); }`
   por
   `function lock(): void { LockScreen.lock(); }`
   `LockScreen.lock()` lanza hyprlock mientras el bloqueo propio esté desactivado, así que el comportamiento por defecto no cambia. Requiere que `qs.services` esté importado (ya lo está).
2. `shell/modules/session/SessionMenu.qml`, entrada "lock" del array `actions`: quitar `cmd` y `need`, poner `custom: "lock"`. En `onClicked`, antes de la rama `Quickshell.execDetached`:
   `if (modelData.custom === "lock") { Panels.close(); LockScreen.lock(); return; }`
   Con `enabled` sin `need`, el botón quedaría siempre habilitado; `LockScreen.lock()` ya controla la falta de hyprlock.
3. `shell/modules/settings/SettingsWindow.qml`, array `pages`: añadir `{ title: "Bloqueo de pantalla", file: "LockPage.qml" }`, cerca de "Batería".
4. `shell/shell.qml`: para que el sondeo de energía arranque con la shell (los singletons se crean al primer uso), añadir una referencia, por ejemplo `readonly property bool _powerOn: Power.config.alerts` dentro de `ShellRoot`. Sin ella, los avisos y reglas automáticas solo funcionan con la página de Batería abierta.
5. Atajos Lua: no hay cambios. `mod + L` ya llama a `session lock`.

## Dependencias externas
- `hyprlock` (ya usado), `pkexec` (polkit) para el umbral, `powerprofilesctl` (power-profiles-daemon), `notify-send` (libnotify). Todas se comprueban o avisan en el propio código; `notify-send` lo comprueba `System.tools`.
- Bloqueo propio: `/etc/pam.d/login` (config "login" de PamContext).

## Pruebas
- `lock.test.mjs`: 7 OK. `power.test.mjs`: 18 OK. Lectura sysfs contra árbol falso OK. No probado: ejecución en Wayland (lock), escritura de umbral y perfiles, UI.

## Riesgo de seguridad
Con el bloqueo propio activado, si la shell muere con la sesión bloqueada, el compositor mantiene el bloqueo (ver `docs/bloqueo.md`). Por eso el valor por defecto sigue siendo hyprlock.
