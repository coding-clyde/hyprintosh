# Calendario y recordatorios

Estado: implementado en código, parte probada con node. La parte QML no se ha ejecutado dentro de Quickshell.

## Qué hay

- **Recordatorios en lenguaje natural** (`shell/modules/calendar/remind.js`): análisis en español ("mañana a las 9 llamar a Ana", "cada lunes 8:30 gimnasio", "en 2 horas sacar la pizza", "el 31 de enero pagar", "urgente", "!!"), recurrencias (diaria, semanal con días, mensual, anual, intervalos), posponer, completar y motor de avisos.
- **Servicio de recordatorios** (`shell/services/Reminders.qml`): guarda en `~/.config/hyprintosh/reminders.json`. Comprueba vencimientos cada 30 s y al iniciar. Notifica con `notify-send` usando argumentos separados (nunca `sh -c` con texto del usuario). Los avisos perdidos al iniciar se resumen en una sola notificación. Pide el sonido con `qs -c hyprintosh ipc call sound play reminder`, ignorando errores.
- **Parser ICS** (`shell/modules/calendar/ics.js`): DTSTART, DTEND, DURATION, SUMMARY, LOCATION, DESCRIPTION, STATUS=CANCELLED, eventos de todo el día, UTC, RRULE (DAILY, WEEKLY, MONTHLY, YEARLY con INTERVAL, BYDAY incluido con ordinal, BYMONTHDAY, BYMONTH, COUNT, UNTIL), EXDATE y modificaciones por RECURRENCE-ID.
- **Calendarios** (`shell/services/CalendarEvents.qml`): lee todos los `.ics` de `~/.local/share/hyprintosh/calendar/` (solo lectura). Los eventos propios se guardan en `propios.ics` de esa carpeta como ICS válido. Solo se pueden crear eventos puntuales.
- **Panel** `RemindersPanel.qml` (nombre `reminders`): entrada de texto natural con vista previa, pendientes (vencidos, hoy, próximos 7 días) y agenda de hoy.
- **Ajustes**: `shell/modules/settings/pages/RemindersPage.qml` (posposición por defecto, sonido, borrar completados, recargar calendarios).
- **Calendario del escritorio**: `CalendarPopup.qml` marca los días con eventos o recordatorios, incluidas las repeticiones.

## Probado

- `node --test tests/remind.test.mjs`: 67 pruebas, pasan con TZ=Europe/Madrid, UTC, America/New_York y Australia/Sydney. Cubren cambio de mes y de año, años bisiestos, hora ya pasada, las frases del encargo, recurrencias, cambio de hora (DST) y avisos.
- `node --test tests/ics.test.mjs`: 34 pruebas. Cubren plegado de líneas, escapes, UTC, todo el día, RRULE, EXDATE, RECURRENCE-ID, agenda y ida y vuelta (escribir y leer de nuevo).
- Errores encontrados y corregidos al probar:
  - Al posponer y avisar, el recordatorio volvía a sonar en bucle (`fired()` guardaba la hora de posposición como clave).
  - "fin de semana" no se reconocía.
  - Un 29 de febrero inválido no avisaba.
  - Posponer 0 minutos daba 15.
  - Un escape `\\n` en ICS se leía como salto de línea.
- `qmllint` sobre los QML nuevos: sin errores de sintaxis. Quedan avisos de importación de Quickshell (qmllint no tiene el módulo) del mismo tipo que los de los archivos existentes.

## No probado

- Ningún QML se ha ejecutado dentro de Quickshell: no se han visto paneles, ni el calendario con marcas, ni las notificaciones reales, ni el sonido.
- `notify-send` y el IPC `sound play reminder` no se han llamado. En este repo no existe el target IPC `sound` en `shell.qml`, así que hoy la llamada fallará en silencio (es lo que pide el encargo).
- Zonas horarias: un `TZID=` se interpreta como hora local. Es correcto si el equipo está en la zona del evento, pero no hay base de zonas horarias.
- ICS: BYSETPOS, BYWEEKNO, BYYEARDAY, BYHOUR y BYMINUTE no se aplican (se avisa en `warnings`). Los calendarios grandes (miles de eventos recurrentes) no se han medido.
- Recordatorios: no se ha probado el arranque real con `reminders.json` corrupto ni el cierre mientras hay aviso pendiente.
- Los eventos propios solo son puntuales: no hay UI para repetirlos ni para editarlos.

## Cómo probar

```
node --test tests/remind.test.mjs tests/ics.test.mjs
TZ=Europe/Madrid node --test tests/remind.test.mjs tests/ics.test.mjs
```

Cableado pendiente (ver `docs/wiring/D-calendario-widgets.md`).
