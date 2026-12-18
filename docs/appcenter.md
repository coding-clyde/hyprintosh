# Centro de aplicaciones

Una sola ventana para buscar, instalar, desinstalar y actualizar aplicaciones de **pacman**, **AUR** (yay o paru) y **flatpak**.

## Qué hace

- **Descubrir**: busca en pacman, en AUR (si hay yay o paru) y en flatpak a la vez. Marca lo que ya está instalado.
- **Instaladas**: lo instalado explícitamente con pacman (`pacman -Qe`) y las aplicaciones de flatpak.
- **Actualizaciones**: pacman (`checkupdates`, o `pacman -Qu` si falta), AUR (`-Qua`) y flatpak (`remote-ls --updates`).
- **Registro**: la salida de cada comando, en vivo.

Nada se ejecuta sin una acción explícita:

- **Instalar**: pide confirmación en la ventana.
- **Desinstalar**: antes muestra la vista previa. Con pacman, es `pacman -Rns --print <paquete>`, que no requiere privilegios. Solo si el comando termina bien se ofrece el botón «Desinstalar».
- **Actualizar**: las de flatpak se actualizan una a una. Las de pacman y AUR se actualizan **todas juntas** en una terminal (ver decisiones).

## Cómo se ejecuta cada cosa

| Acción | Fuente | Comando |
|---|---|---|
| Buscar | pacman | `pacman -Ss <texto>` |
| Buscar | AUR | `yay -Ssa <texto>` / `paru -Ssa <texto>` |
| Buscar | flatpak | `flatpak search --columns=… <texto>` |
| Instalar | pacman | `pkexec pacman -S --needed --noconfirm <paquete>` |
| Instalar | AUR | `kitty --hold -e <helper> -S --needed <paquete>` |
| Instalar | flatpak | `flatpak install --user -y --noninteractive <remoto> <id>` |
| Ver qué se quita | pacman | `pacman -Rns --print <paquete>` |
| Desinstalar | pacman | `pkexec pacman -Rns --noconfirm <paquete>` |
| Desinstalar | flatpak | `flatpak uninstall --user\|--system -y --noninteractive <id>` (con pkexec si es de sistema) |
| Actualizar todo | pacman | `kitty --hold -e sudo pacman -Syu` |
| Actualizar todo | AUR | `kitty --hold -e <helper> -Sua` |
| Actualizar una | flatpak | `flatpak update --user\|--system -y --noninteractive <id>` |

Todo va en argv, sin `sh -c` con texto del usuario. Antes de construir cada argv, el texto se valida: las consultas solo admiten letras, números, espacios y `@.+:/-` (y no empiezan por «-»); los nombres de paquete, `[A-Za-z0-9@._+-]` sin guion inicial; los identificadores de flatpak tienen forma `org.dominio.App`. Lo que no pasa la validación no llega a ejecutarse.

## Archivos

| Archivo | Qué es |
|---|---|
| `shell/services/appcenter.js` | Analizadores puros (pacman, AUR, flatpak), validadores y constructores de argv. |
| `shell/services/AppCenter.qml` | Servicio: detecta gestores, encadena comandos, expone resultados y registro. |
| `shell/modules/appcenter/AppCenterWindow.qml` | Ventana: pestañas, búsqueda, confirmaciones y registro. |
| `tests/appcenter.test.mjs` | 25 pruebas con muestras con el formato de cada herramienta. |

## Pruebas

```
node --test tests/appcenter.test.mjs
```

**Estas pruebas no ejecutan pacman, flatpak ni yay.** Este contenedor no tiene pacman ni flatpak (ni kitty ni pkexec), así que los analizadores se han probado solo con muestras escritas según el formato de salida de cada herramienta. Las muestras son:

- `pacman -Ss`: cabecera `repo/nombre versión [installed]` o `[installed: X]`, descripción con cuatro espacios, entradas de AUR con `(+votos popularidad)`.
- `pacman -Qe` y `pacman -Qu` / `checkupdates`: `nombre versión` y `nombre antigua -> nueva [ignored]`.
- `flatpak` con `--columns`: salida en TSV, con y sin cabecera.

Lo que se comprueba: detección de helper (paru antes que yay), instalado y versión instalada, cabeceras de flatpak, deduplicación, unión de fuentes, validación de entradas hostiles (ninguna llega a un argv de `sh -c`), y los argv de cada acción.

## Supuestos sin verificar en un sistema real

Conviene comprobarlos en Arch con flatpak instalado antes de dar la app por buena:

- **Columnas de flatpak**: los nombres de `--columns` (`application`, `name`, `description`, `version`, `branch`, `remotes`, `origin`, `installation`) y si la cabecera aparece. El analizador acepta ambas cosas, pero los nombres de columna no se han probado contra flatpak real.
- **`pacman -Rns --print`**: no sé con certeza si lista también las dependencias que se borrarían en cascada. La vista previa muestra lo que imprima pacman; si no lista las dependencias, la ventana no lo oculta, pero no lo garantiza.
- **Códigos de salida**: se trata como correcto el 1 de `pacman -Ss`/`-Qe`/`-Qu` (sin resultados) y el 2 de `checkupdates` (sin actualizaciones).
- **`--noninteractive`** y **`-y`** de flatpak, y **`--hold`** de kitty.
- **`pkexec`** necesita un agente de polkit en el escritorio. Sin agente, la orden falla y el registro lo dice.

## Decisiones

- **`pacman -S/-Rns` con `--noconfirm`**: no hay terminal que responda a las preguntas de pacman, y dejarlo esperando colgaría la orden. La confirmación la da el usuario en la ventana, y `--needed` evita reinstalar lo que ya está. Un conflicto de paquetes se resuelve como pacman lo haga, sin preguntar: por eso la instalación con pacman va en un paso aparte y se nota en el texto de confirmación.
- **Actualizar todo con `sudo` en kitty, no con `pkexec`**: pacman pregunta cosas durante `-Syu` (reemplazos, avisos de noticias). Con pkexec no hay forma de responder. Se desvía del encargo original, que pedía pkexec para actualizar, por eso. Para instalar y desinstalar sí se usa pkexec.
- **Ninguna actualización por paquete de pacman o AUR**: `pacman -S paquete` sin sincronizar y sin actualizar el resto da actualizaciones parciales. Solo se actualiza todo junto. Las de flatpak sí son individuales porque no tienen ese problema.
- **Sin sincronización automática**: `pacman -Qu` usa la base local, que puede estar vieja. Si no está `checkupdates`, la ventana lo avisa.
- **AUR siempre en terminal**: el helper compila y pregunta; no es algo que la ventana pueda responder.
- **Instalar flatpak siempre para el usuario**: no necesita privilegios. Las de sistema se pueden actualizar y quitar con pkexec.

## Lo que no se ha probado

- Ninguna orden real de pacman, flatpak, yay, paru, kitty o pkexec.
- La interfaz: sin Quickshell aquí. Los QML se han revisado con `qmllint` (sin errores de sintaxis), pero no se han cargado.
- Los tiempos de búsqueda en AUR, que pueden ser lentos.
