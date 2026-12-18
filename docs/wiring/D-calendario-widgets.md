# Frente D: calendario, recordatorios y widgets (cableado)

Archivo de referencia: este documento (el encargo pedía `docs/wiring/D-calendario-widgets.md`, que no existía; se creó aquí).

## Archivos nuevos

- `shell/modules/calendar/remind.js`, `ics.js`, `RemindersPanel.qml`
- `shell/services/Reminders.qml`, `CalendarEvents.qml`, `WidgetStore.qml`
- `shell/modules/settings/pages/RemindersPage.qml`
- `shell/modules/widgets/widgetTypes.js`, `WidgetFrame.qml`, `ClockWidget.qml`, `AgendaWidget.qml`, `ReminderWidget.qml`, `NoteWidget.qml`, `BatteryWidget.qml`, `StatsWidget.qml`
- `tests/remind.test.mjs`, `tests/ics.test.mjs`, `tests/widgets.test.mjs`

## Archivos modificados (permitidos por el encargo)

- `shell/modules/calendar/CalendarPopup.qml`: marcas de días (importa `remind.js`, usa `CalendarEvents` y `Reminders`).
- `shell/modules/widgets/WidgetsLayer.qml`: añade un `Repeater` sobre `WidgetStore.instances` al final.
- `shell/modules/settings/pages/Widgets.qml`: editor de widgets personalizados.

## Cableado pendiente (shell.qml y otros, no tocados aquí)

1. **Imports**: ninguno nuevo. Los singletons se usan con `import qs.services` (ya presente en shell.qml).

2. **Instanciar los singletons al arrancar.** Quickshell crea un singleton la primera vez que se usa. Sin esto, `Reminders` no avisa hasta que alguien abra el panel, y `WidgetStore` no carga `widgets.json` hasta abrir Ajustes. En `shell.qml`, dentro de `ShellRoot`:
   ```qml
   Component.onCompleted: {
       Reminders.tick();
       CalendarEvents.refresh();
       WidgetStore.instances;
   }
   ```
   (o un `Item` con `Reminders` y `CalendarEvents` en sus propiedades).

3. **Panel de recordatorios**: `RemindersPanel` ya es un `PanelCard` con `name: "reminders"`. Añadir en shell.qml, junto a los demás paneles, la línea que lo instancie para cada pantalla. Hoy los paneles se declaran así (ver `ClipboardPanel`, `CalendarPopup`): `Variants { model: Quickshell.screens; RemindersPanel {} }`.

4. **IpcHandler** (formato de shell.qml, como el de `snap`):
   ```qml
   IpcHandler {
       target: "reminders"

       function add(text: string): void { Reminders.addText(text); }
       function toggle(): void { Panels.toggle("reminders"); }
   }
   ```
   Sin el IPC, el atajo de abajo abre el panel a través de `panel toggle`, que ya existe.

5. **Página de Ajustes**: en `SettingsWindow.qml` (no tocado), añadir `{ title: "Recordatorios", file: "RemindersPage.qml" }`. La página de widgets ya está en la lista existente.

6. **Atajo Lua propuesto** (en `hypr/hyprintosh-binds.lua`, no tocado): `SUPER + R` -> `qs -c hyprintosh ipc call panel toggle reminders`. Esa tecla no está usada en el archivo de binds actual.

7. **Dependencias externas**:
   - `notify-send` (paquete libnotify). `Reminders` avisa en `Reminders.notice` si falta.
   - Sonido: `qs -c hyprintosh ipc call sound play reminder`. **No existe el target IPC `sound` en shell.qml**: la llamada fallará en silencio hasta que se añada (el encargo pidió ignorar errores). Conviene añadir `IpcHandler { target: "sound"; function play(name: string): void { Sounds.play(name); } }`.
   - `mkdir` y `sh` (estándar).
   - Calendarios: `.ics` en `~/.local/share/hyprintosh/calendar/`.

## Estado de los datos

- `~/.config/hyprintosh/reminders.json`: `{ items: [...], snoozeMinutes: 15, sound: true }`.
- `~/.config/hyprintosh/widgets.json`: `{ instances: [...] }`.
- `~/.local/share/hyprintosh/calendar/propios.ics`: eventos propios (generado por la app).
- Los widgets originales siguen en `Settings.options.widgetsOn` y `widgetPositions` (sin cambios).

## Pruebas

`node --test tests/remind.test.mjs tests/ics.test.mjs tests/widgets.test.mjs` (109 pruebas en total). Ver `docs/calendario.md` y `docs/widgets.md` para qué se probó y qué no.
