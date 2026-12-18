# Asistente (frente A)

## Qué hay
- `shell/services/assistant.js`: intérprete de órdenes en español e inglés. Devuelve un plan; no ejecuta nada. `check(plan, permisos)` decide si se permite y si hace falta confirmar.
- `shell/services/Assistant.qml`: ejecuta el plan. Acciones con `Actions.run`, recordatorios con `Reminders.addText`, búsqueda de archivos abriendo Spotlight con `?consulta`, búsqueda web con `curl` (URL por argumento posicional de `sh`, consulta con `encodeURIComponent`, API `api.duckduckgo.com` en formato json). Historial en `~/.config/hyprintosh/assistant.json` (100 entradas) y permisos en el mismo archivo.
- `shell/modules/assistant/AssistantPanel.qml`: PanelCard `assistant` (centro, exclusivo). Campo, respuesta, Confirmar/Cancelar, abrir resultado web, historial.
- `shell/modules/settings/pages/AssistantPage.qml`: un interruptor por categoría y borrar historial.

## Reglas
- Categorías: system, apps, windows, devices, reminders, search, commands. Por defecto todas activas excepto `commands`.
- Confirmación obligatoria: apagar, reiniciar, instalar paquetes (en una terminal, `kitty -- sudo pacman -S <paquete>`, nombre validado) y ejecutar comandos.
- Órdenes sin dato no se adivinan: «pon el brillo» pide el porcentaje.

## Qué se probó (node, `node --test tests/assistant.test.mjs`)
- 53 pruebas: 39 frases de muestra (incluidas las del encargo: "abre firefox", "pon el volumen al 40", "activa no molestar", "modo juego", "recuérdame mañana a las 9 llamar a Ana", "busca archivos sobre facturas", "qué es un agujero negro", "captura de pantalla", "apaga"/"reinicia"), permisos y confirmación, parseo de la respuesta de DuckDuckGo, codificación de URLs.
- Cada acción producida pasa `validateList` de `actions.js` (la misma validación que usa el ejecutor).

## Qué NO se probó
- Ninguna llamada real a la API de DuckDuckGo ni a `curl` (sin red de prueba en este entorno).
- El panel, la página de permisos y el historial en pantalla. `Reminders.addText` con la frase real (sólo se comprobó que el plan llega como `reminder` con el texto correcto).
- Números escritos con letras («al cuarenta») no se reconocen.
- El intérprete es de reglas, no de lenguaje natural: cualquier frase fuera de los patrones da «No he entendido».
