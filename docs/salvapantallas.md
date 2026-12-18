# Salvapantallas

Pantalla completa, una ventana por monitor (capa Overlay de Wayland). Cualquier tecla, clic, rueda o movimiento real del ratón lo cierra. No se activa con el modo juego ni con el modo presentación.

## Activación

- **Por inactividad:** tras 5, 10, 30 o 60 minutos sin actividad (`IdleMonitor` de Quickshell). No vigila mientras el salvapantallas está abierto.
- **Por IPC:** `screensaver show`, `screensaver hide`, `screensaver toggle`.
- **Vista previa:** botón «Probar» en Ajustes > Salvapantallas.

## Estilos

| Estilo | Qué muestra |
|---|---|
| Reloj | Hora grande y fecha, con deriva lenta de posición para no quemar la pantalla |
| Fotos | Imágenes de la carpeta (por defecto `Imágenes`), barajadas, con fundido cruzado cada 8 s y zoom lento. Sin fotos, muestra el reloj |
| Aurora | Aurora boreal procedural con shader propio (`shell/shaders/aurora.frag` y `.vert`) |

![Aurora renderizada offscreen](img/aurora-render.png)

## Configuración

`~/.config/hyprintosh/screensaver.json`, editable desde Ajustes > Salvapantallas:

| Clave | Por defecto | Significado |
|---|---|---|
| `enabled` | `true` | Activación por inactividad |
| `minutes` | `10` | Minutos sin actividad |
| `style` | `"clock"` | `clock`, `photos` o `aurora` |
| `photosFolder` | `""` | Carpeta de fotos (vacío = Imágenes) |
| `lockOnExit` | `false` | Bloquear la sesión (hyprlock) al cerrar el salvapantallas |

## Piezas

| Pieza | Función |
|---|---|
| `shell/services/ScreenSaver.qml` | Estado, IdleMonitor, carpeta de fotos y bloqueo |
| `shell/modules/screensaver/ScreenSaverWindow.qml` | Ventana por monitor, entrada y cierre |
| `shell/modules/screensaver/ClockStyle.qml`, `PhotosStyle.qml`, `AuroraStyle.qml` | Los tres estilos |
| `shell/modules/settings/pages/ScreenSaverPage.qml` | Página de Ajustes |
| `shell/shaders/aurora.vert`, `aurora.frag` (+ `.qsb`) | Shader. Compilar: `qsb --qt6 -o aurora.frag.qsb aurora.frag` |

El nombre de la ventana es `ScreenSaverWindow` y no `ScreenSaver`: el servicio ya se llama `ScreenSaver` y dos tipos con el mismo nombre chocan en `shell.qml`.

## Dependencias

- Quickshell con `Quickshell.Wayland` (`IdleMonitor`). Comprobar que tu versión lo trae.
- `hyprlock` para bloquear. Si falta, aparece un aviso (`notify-send`, si existe) en vez de no hacer nada.

## Pruebas

**Probado:**

- El shader `aurora` compila con `qsb --qt6` y se renderiza con OpenGL offscreen (Xvfb + llvmpipe, `QQuickView.grabWindow`). Imagen: `docs/img/aurora-render.png`. Se ajustaron las vetas (demasiado periódicas) y la paleta (faltaba el violeta) mirando el resultado.
- `qmllint` sobre el servicio, la ventana, los tres estilos y la página de Ajustes: sin errores de sintaxis.

**No probado:**

- Nada de la ventana en Hyprland: aparición sobre cada monitor, foco exclusivo del teclado, que el movimiento de arranque no la cierre, y el cierre con tecla o ratón.
- `IdleMonitor` y el tiempo de inactividad real (la unidad de `timeout` y el comportamiento con inhibidores de Wayland no están verificados contra tu versión de Quickshell).
- El aspecto del reloj y de las fotos en pantalla real, y el consumo de GPU de la aurora con varios monitores.
- Que `hyprlock` bloquee al salir.
