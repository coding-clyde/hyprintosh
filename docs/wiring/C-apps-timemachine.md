# Frente C: Time Machine y Centro de aplicaciones (cableado pendiente)

Archivos nuevos del frente (no se ha tocado ningún archivo existente salvo lo indicado abajo):

- Time Machine: `shell/services/timemachine.js`, `shell/services/TimeMachine.qml`, `shell/modules/timemachine/TimeMachineWindow.qml`, `shell/modules/settings/pages/TimeMachinePage.qml`, `tests/timemachine.test.mjs`, `docs/timemachine.md`.
- Centro de aplicaciones: `shell/services/appcenter.js`, `shell/services/AppCenter.qml`, `shell/modules/appcenter/AppCenterWindow.qml`, `tests/appcenter.test.mjs`, `docs/appcenter.md`.

## 1. `shell/shell.qml`: imports

```qml
import qs.modules.timemachine
import qs.modules.appcenter
```

Los módulos no tienen qmldir; se importan igual que el resto (`qs.modules.activity`, etc.).

## 2. `shell/shell.qml`: instancias

Junto a `ActivityWindow {}` y `NotesWindow {}`:

```qml
TimeMachineWindow {}
AppCenterWindow {}
```

Además, **hace falta que la shell toque el servicio al arrancar**. Quickshell crea los singleton al primer uso, y el temporizador de copias automáticas vive dentro de `TimeMachine`. Si nada lo referencia, las copias programadas nunca se ejecutan. En la raíz de `shell.qml`, por ejemplo junto al `Component.onCompleted` que ya existe:

```qml
Component.onCompleted: {
    console.info("[hyprintosh] shell iniciada");
    TimeMachine.options.enabled;   // carga la configuración y arranca el temporizador
}
```

## 3. `shell/shell.qml`: IpcHandler

Después del bloque `target: "snap"`:

```qml
IpcHandler {
    target: "timemachine"

    function toggle(): void { TimeMachine.toggle(); }
    function copy(): void { TimeMachine.copyNow(false); }
}

IpcHandler {
    target: "appcenter"

    function toggle(): void { AppCenter.toggle(); }
}
```

## 4. Ajustes: entrada de página

En `shell/modules/settings/SettingsWindow.qml`, en la lista de páginas (después de "Modos, perfiles y Snap"):

```qml
{ title: "Time Machine", file: "TimeMachinePage.qml" }
```

El Centro de aplicaciones no tiene página de Ajustes; se abre por atajo o IPC.

## 5. Atajos Lua propuestos (`hypr/hyprintosh-binds.lua`)

Revisados contra los atajos existentes: `SUPER+SHIFT+T` y `SUPER+SHIFT+A` no están usados (los de `SUPER+SHIFT` son W, Print y las flechas para mover ventanas).

```lua
ipc(mod .. " + SHIFT + T", "timemachine toggle")
ipc(mod .. " + SHIFT + A", "appcenter toggle")
```

Opcional, para copiar sin abrir la ventana: `ipc(mod .. " + SHIFT + CONTROL + T", "timemachine copy")`. No he comprobado que `SUPER+SHIFT+CONTROL+T` esté libre en CachyOS; conviene mirar `hyprctl binds` antes.

## 6. Dependencias externas

| Dependencia | Para qué | Obligatoria |
|---|---|---|
| `rsync` (3.2 o posterior) | Time Machine: copias y restauración | Sí, para Time Machine |
| `util-linux` (`findmnt`, `lsblk`) y `coreutils` (`df`, `realpath`, `cp`, `mv`, `ln`) | Sondas del destino y restauración | Sí (vienen con el sistema) |
| `kitty` | Terminal para AUR y actualizar todo | Para AUR y «Actualizar todo» |
| `polkit` (`pkexec`) y un agente gráfico | Instalar y desinstalar con pacman; desinstalar flatpak de sistema | Para pacman |
| `pacman` | Centro de aplicaciones (Arch y derivados) | Opcional (sin él, el centro avisa) |
| `yay` o `paru` | Buscar, instalar y actualizar AUR | Opcional |
| `flatpak` | Buscar, instalar, actualizar y desinstalar flatpak | Opcional |
| `pacman-contrib` (`checkupdates`) | Comprobar actualizaciones sin tocar la base local | Opcional |

## 7. Configuración que crea el frente

- `~/.config/hyprintosh/timemachine.json`: destino, orígenes, exclusiones, frecuencia, espacio mínimo. Se crea sola al primer uso.
- Ninguna otra configuración. El centro de aplicaciones no guarda estado.

## Lo que hay que comprobar al cablear

- Que el arranque de `shell.qml` efectivamente crea el servicio (punto 2). Con las copias automáticas activadas, el temporizador debe disparar `_tick()` cada 5 minutos; si no hay copias programadas después de la hora prevista, es que el servicio no se creó.
- `shell.qml` no se ha modificado: no hay ninguna comprobación de que el cableado compile. Los QML se han revisado con `qmllint` pero no se han cargado en Quickshell.

## Estado de las pruebas (resumen)

- `node --test tests/timemachine.test.mjs`: 28 pruebas, todas pasan. Con rsync real en un directorio temporal.
- `node --test tests/appcenter.test.mjs`: 25 pruebas, todas pasan. Con muestras de formato; sin pacman, flatpak ni kitty reales.
- Detalle y límites en `docs/timemachine.md` y `docs/appcenter.md`.
