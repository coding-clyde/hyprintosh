# Widgets del escritorio

Estado: implementado en código. Solo la lógica de tipos está probada con node. Los QML no se han ejecutado.

## Qué hay

Los cuatro widgets originales (reloj, calendario, multimedia, sistema) siguen igual y en `Settings.options.widgetsOn` / `widgetPositions`.

Se añaden instancias personalizadas en `~/.config/hyprintosh/widgets.json` (`shell/services/WidgetStore.qml`). Cada copia tiene su tipo, posición, escala (75 %, 100 %, 125 %, 150 %), opacidad (40 %, 70 %, 90 %, 100 %) y, en el caso del reloj, su estilo. Máximo 30 instancias.

| Tipo | Archivo | Contenido |
|---|---|---|
| `reloj` | `ClockWidget.qml` | Estilos digital, fecha y minimal |
| `agenda` | `AgendaWidget.qml` | Eventos de hoy (calendarios y propios) |
| `recordatorios` | `ReminderWidget.qml` | Próximos 5 pendientes, con botón de completar |
| `nota` | `NoteWidget.qml` | Nota de texto que se guarda sola |
| `bateria` | `BatteryWidget.qml` | Porcentaje y estado vía UPower |
| `rendimiento` | `StatsWidget.qml` | CPU y memoria con gráfico de los últimos 2 min |

- `WidgetFrame.qml` es el marco arrastrable común. La posición se guarda al soltar.
- `widgetTypes.js` es la lógica pura (lista de tipos, normalización y cambios validados).
- `Ajustes > Widgets` tiene el editor: añadir, quitar, escala, opacidad, estilo y posición X/Y.

## Probado

- `node --test tests/widgets.test.mjs`: 8 pruebas (tipos, archivos QML existentes, normalización de datos corruptos, duplicados, límites de texto y de número de instancias, cambios validados).
- `qmllint`: sin errores de sintaxis en los QML nuevos. Quedan avisos de importación (Quickshell no está disponible para qmllint) y uno de `required property` en `WidgetsLayer.qml` que parece un falso positivo.

## No probado

- Nada de los QML se ha visto en pantalla: ni el arrastre, ni la escala, ni la opacidad, ni el gráfico `Canvas`, ni la batería con hardware real.

## Limitaciones conocidas

- `WidgetsLayer` recrea todas las instancias cuando cambia la lista del store (por ejemplo tras arrastrar uno). Una nota que se esté escribiendo en ese instante puede perder los últimos caracteres. El guardado tiene un retardo de 0,7 s.
- `StatsWidget` activa `SysStats` y no lo desactiva al quitarlo, porque el widget de sistema original también lo usa. Así que el muestreo de `/proc` sigue activo mientras haya un widget de rendimiento añadido, aunque ya no esté en pantalla.
- El historial del gráfico vive solo en memoria: se reinicia al reiniciar la shell.
- La posición X/Y del editor no tiene límites por monitor; se acota a 0-10000.
- Si Quickshell no tiene el módulo `Quickshell.Services.UPower` en esta versión, el widget de batería no cargará.
