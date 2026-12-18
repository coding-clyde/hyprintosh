# Time Machine

Copias de seguridad incrementales con `rsync --link-dest`. Cada copia es una carpeta completa, pero los archivos que no han cambiado son enlaces duros a la copia anterior, así que cada nueva copia ocupa solo lo que cambió.

## Cómo funciona

- **Destino**: `<destino>/hyprintosh-backup/`. Cada pasada escribe primero en `.inprogress` y, si termina bien, la renombra a `AAAA-MM-DD_HHMMSS`. Un enlace `latest` apunta a la más reciente.
- **Estructura dentro de cada copia**: la ruta absoluta del origen, sin la barra inicial (`home/u/proj/a.txt`). Se consigue con el marcador `/./` de rsync, que es lo que hace que la copia sea restaurable en su sitio.
- **Incremental**: la copia nueva usa la anterior como `--link-dest`. Lo idéntico se enlaza; lo distinto se copia.
- **Orígenes**: por defecto, tu carpeta personal (`$HOME`). Se pueden añadir o quitar.
- **Exclusiones**: por defecto solo cachés y papeleras: `.cache`, `node_modules`, `*.tmp`, `.thumbnails`, `**/.local/share/Trash`, `**/.var/app/*/cache`, `**/.npm/_cacache`. Descargas y bibliotecas de juegos **se copian** por defecto; quítalas en Ajustes si no quieres que se respalden. Las exclusiones con `/` van ancladas a la raíz de la copia: por eso llevan `**/` delante.
- **Programación**: cada N horas (1, 4, 12 o 24), **solo si el destino está montado en otro disco**. Un temporizador mira cada 5 minutos. Las copias automáticas no empiezan si el destino está en el disco del sistema.
- **Retención**: se conservan las últimas 24 copias horarias, 14 diarias, 8 semanales y 12 mensuales. Una misma copia puede contar en varios tramos. La más reciente nunca se borra. La lógica está en `retain()` de `shell/services/timemachine.js`.
- **Comprobaciones antes de copiar**: el destino debe ser una ruta absoluta; no puede estar **dentro de un origen** (habría una copia que se copia a sí misma); no puede estar en un origen de copias; el sistema de archivos debe admitir enlaces duros (ext4, btrfs, xfs; no vfat, exfat, ntfs); y debe haber espacio libre mínimo (configurable, 2 GiB por defecto).
- **Restaurar**: se elige una copia en la línea de tiempo, se navega o busca el archivo o carpeta, y se pulsa «Restaurar…». Hay que confirmar, y se elige entre:
  - **Sin pisar lo existente** (`rsync --ignore-existing`): lo que ya existe se deja como está.
  - **Sobrescribir**: lo que hay ahora se renombra a `nombre.pre-restore-AAAA-MM-DD_HHMMSS` antes de reemplazarlo.
  La restauración devuelve el elemento a su ruta original.
- **Cambios desde una copia**: compara el contenido de la copia con el estado actual del origen (`rsync -c`). Muestra lo nuevo desde esa copia, lo borrado y lo modificado.

## Archivos

| Archivo | Qué es |
|---|---|
| `shell/services/timemachine.js` | Lógica pura: nombres, retención, validación, argv de rsync, analizadores. |
| `shell/services/TimeMachine.qml` | Servicio: `Process` que ejecuta los pasos en cadena, temporizador, configuración en `~/.config/hyprintosh/timemachine.json`. |
| `shell/modules/timemachine/TimeMachineWindow.qml` | Ventana: línea de tiempo, examinador, búsqueda, cambios, restaurar con confirmación, copiar ahora. |
| `shell/modules/settings/pages/TimeMachinePage.qml` | Página de Ajustes: destino, discos detectados, orígenes, exclusiones, frecuencia, espacio mínimo. |
| `tests/timemachine.test.mjs` | 28 pruebas: lógica pura y pruebas de verdad con rsync real. |

Todo lo que ejecuta comandos usa listas argv (`Process{command:[...]}` o `spawn` sin shell). El texto del usuario nunca pasa por `sh -c`. La única orden con `sh -c` es la sonda del destino, que no recibe texto del usuario: las rutas viajan como parámetros posicionales (`sh -c SCRIPT sh DEST ORIGEN...`).

## Pruebas

```
node --test tests/timemachine.test.mjs
```

Lo que se ha probado **de verdad** (rsync 3.2.8, directorio temporal, en este contenedor):

- Primera copia: layout `hyprintosh-backup/<sello>/<ruta>`, `latest`, `.inprogress` renombrado.
- Exclusiones: `.cache`, `node_modules`, papelera, caché de flatpak, quedan fuera; `Downloads` se copia.
- Segunda copia incremental: el archivo sin cambios **comparte inodo** con la copia anterior y tiene enlaces duros; el archivo modificado tiene inodo nuevo y la copia antigua no cambia.
- Diff real: detecta borrado, modificado y nuevo, con el mismo tamaño y mismo segundo de mtime (solo `-c` lo detecta).
- Restauración: archivo borrado recuperado en modo «sin pisar»; archivo distinto **no** se pisa en ese modo; en modo «sobrescribir» se reemplaza y lo anterior queda con sufijo; carpeta de otra copia restaurada en otro destino.
- Poda real: se borran las copias sobrantes con `rm`, las conservadas siguen íntegras y `latest` sigue apuntando a la buena.
- Sonda real (`df`, `findmnt`, `ls -A`): detecta `.inprogress` huérfano, espacio libre y sistema de archivos.
- Destino dentro del origen: rechazado con la sonda real.

Lo que **no** se ha probado:

- **La interfaz**: no hay Quickshell en este contenedor. Los QML se han revisado con `qmllint` (solo errores de sintaxis; el resto son avisos por tipos de Quickshell que qmllint no conoce, igual que en los archivos existentes), pero nunca se han cargado.
- **Un disco externo de verdad**: el montaje, la desconexión a mitad y `findmnt` sobre un disco extraíble no se han probado. Solo `lsblk` real (sin discos extraíbles en este equipo).
- **El temporizador** y las copias programadas.
- **Corte de energía o desconexión durante la copia**: el diseño deja `.inprogress` y lo borra la siguiente pasada, pero no se ha forzado.
- **Rendimiento** con un `$HOME` grande. El diff con `-c` lee todo el contenido de ambos lados.
- **`pkexec`**: no se usa en Time Machine.

## Limitaciones conocidas

- **Sin cifrado**: el disco de copias guarda los datos en claro. Si hace falta, cifra el disco (LUKS) antes de usarlo como destino.
- **Borrar del origen** elimina el archivo de las copias nuevas, pero sigue en las antiguas hasta que la retención las borre. Es lo esperado.
- **Cambiar exclusiones** no borra nada de las copias ya hechas.
- **La restauración «sobrescribir»** no tiene vista previa: lo que se restaura reemplaza lo actual (con copia de seguridad al lado).
- **Los enlaces simbólicos** se copian como enlaces (`-a`); los ACL y atributos extendidos no se preservan explícitamente.
- **El cálculo de tramos de retención** cuenta horas y días con los que hay; si hay huecos largos, los tramos cubren menos tiempo.
- **El servicio se carga al primer uso**: `shell.qml` tiene que tocar `TimeMachine` al arrancar para que el temporizador exista (ver `docs/wiring/C-apps-timemachine.md`).
