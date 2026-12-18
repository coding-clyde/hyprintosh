# Shortcuts y automatizaciones (frente A)

## Qué hay
- `shell/services/actions.js`: vocabulario de acciones (22 tipos), validación, condiciones, `shellSplit` sin shell. Js puro.
- `shell/services/Actions.qml`: ejecutor secuencial y asíncrono. Un paso cada vez; `wait` con Timer; `if` salta pasos; `automation` sustituye el paso por las acciones de otra automatización (tope de 200 pasos contra ciclos). Herramientas externas comprobadas con `command -v` antes de usarlas. Un fallo para la secuencia y se muestra en `status`.
- `shell/services/automations.js`: modelo, validación y decisión de disparo (js puro).
- `shell/services/Automations.qml`: guarda en `~/.config/hyprintosh/automations.json` y sondea: cargador (UPower), Wi-Fi (`nmcli -t -f ACTIVE,SSID dev wifi`, cada 15 s), ventanas (`hyprctl -j clients`, cada 5 s), dispositivos KDE Connect (cambios de `KdeConnect.devices`), hora (evaluación cada 20 s). Tras arrancar espera 15 s para tomar una lectura base; así no dispara por lo que ya estaba conectado.
- `shell/modules/settings/pages/AutomationsPage.qml`: lista, Probar, subir/bajar, borrar; editor con disparador, acciones (añadir, reordenar, quitar) y parámetros.

## Tipos de acción
openApp, openUrl, openFile, panel, snap, notify, volume, brightness, dnd, mode, theme, profile, wallpaper, media, sound, power, lock, kdeText, command, automation, wait, if.

Riesgo: sólo `command` es `danger`. `kdeText` es `medium`. El resto, `low`.

## Qué se probó (node, `node --test tests/actions.test.mjs tests/automations.test.mjs`)
- 19 pruebas de `actions.js`: catálogo, validación (incluidos casos límite), comillas en `shellSplit`, condiciones (cruce de medianoche), dispositivos.
- 18 pruebas de `automations.js`: cada tipo de disparador, dedupe por minuto, primera lectura sin disparo, parseo de `nmcli` y `hyprctl`, reordenar y quitar acciones.
- Los dos últimos fallos encontrados en la revisión de `actions.js` están corregidos: `""`/`null` contaban como 0 en los campos numéricos; `25:00` pasaba como hora; `''` pasaba como comando; `pickDevice` fallaba sin nombre.

## Qué NO se probó
- Ningún QML se ha ejecutado: no hay Quickshell aquí. `qmllint` sólo confirma sintaxis; los miembros de singletons no se resuelven sin `qmldir` (mismo aviso que en los archivos existentes).
- Ejecución real de comandos, `wpctl`, `brightnessctl`, `notify-send`, KDE Connect, Hyprland.
- El Timer de 20 s, los sondeos y el editor visual en pantalla.

## Decisiones a revisar
- `command` con `shell: true` pasa el texto del usuario a `sh -c` (única excepción a la regla de argv). En el asistente siempre se confirma. En una **automatización** se ejecuta sin confirmar al dispararse: revisar si se quiere exigir confirmación al guardar.
- Los comandos sin `wait` se lanzan con `execDetached`: un fallo no se ve.
- `lock` llama a `qs -c hyprintosh ipc call session lock`.
