# Energía avanzada (frente F, tarea 2)

Estado: la lógica pura está probada con node. La lectura sysfs está probada con un árbol falso. La parte de escritura (pkexec, perfiles, notificaciones) y la UI NO se han ejecutado en un sistema real.

## Qué hay

- `shell/services/power.js`: lógica pura. Salud (`energy_full / energy_full_design`), potencia (`power_now`), estimaciones de tiempo, avisos al 20/10/5 % con histéresis de 3 puntos, reglas automáticas (ahorro al bajar de X %, rendimiento al enchufar, una vez por transición), acción crítica (una vez, re-armada con histéresis), validación de umbral (40-100), ruta de umbral (solo `/sys/class/power_supply/<X>/charge_control_end_threshold`), historial con ventana y tamaño máximo.
- `shell/services/Power.qml` (singleton): sondea sysfs cada 30 s con `Process` y un script fijo (`P.SCRIPT`) que recibe la ruta como `$1`. Guarda historial cada 5 min en `~/.config/hyprintosh/power.json` (24 h). Perfil con `powerprofilesctl get/set` (argv). Avisos con `notify-send` (argv). Umbral con `pkexec sh -c 'printf "%s" "$1" > "$2"' sh VALOR RUTA`: el valor y la ruta son parámetros posicionales, nunca texto concatenado.
- `shell/modules/settings/pages/BatteryPage.qml`: la página original (carga, tiempo, modo de energía) más salud, ciclos, potencia, límite de carga, reglas, historial (Canvas) y procesos (`ActivityMonitor.procs`, solo mientras el monitor está abierto).
- `docs/ejemplos/hyprintosh-charge-threshold.service.example`: ejemplo de unidad systemd para reaplicar el umbral al arranque. NO instalado.

## Qué se probó de verdad

- `node --test tests/power.test.mjs`: 18 pruebas de la lógica pura (salud, normalización µWh/µAh, estimaciones, avisos con histéresis, reglas de perfil, acción crítica, validación, historial, puntos del gráfico) y una prueba que ejecuta `P.SCRIPT` con `sh` contra un árbol falso creado en el sistema de archivos temporal, comprobando lectura de BAT0, salud (90 %) y AC.
- Árbol falso en el scratchpad (`.../scratchpad/sysfs-fake`, BAT0 + ADP1): el script devuelve los campos esperados; `battery()` da percent 44, nowWh 20, fullWh 45, designWh 50, salud 90 %, potencia 15 W, 321 ciclos.
- `/sys/class/power_supply` del equipo de desarrollo: no hay fuentes (salida vacía). La lectura contra sysfs real NO está probada.
- qmllint sobre Power.qml y BatteryPage.qml: sin errores (solo avisos de importación, como el resto de archivos del repo).

## Qué NO se probó

- Ninguna escritura real: ni `pkexec` (ni prompt de polkit), ni el umbral en hardware, ni `powerprofilesctl`, ni `notify-send`.
- Ningún comportamiento de UI en la shell (Canvas, Choice, procesos) en ejecución. No hay quickshell instalado aquí.
- Comportamiento en portátiles reales: no todos exponen `charge_control_end_threshold` ni `energy_full_design`. La UI lo indica, pero no lo comprobé en un equipo con esos campos.
- Acción crítica "suspend"/"poweroff": no ejecutada.

## Riesgos y decisiones

- La acción crítica por defecto es solo avisar. Suspender o apagar automáticamente hay que activarlo a mano.
- Tras escribir el umbral, la página no verifica el valor leído salvo en la siguiente lectura (30 s). El `notice` dice que se verifica en la siguiente lectura.
- Las reglas de perfil no revierten solas al desenchufar (el usuario elige). Solo cambian en las transiciones.
- Los avisos de batería baja no se repiten hasta re-armarse (cargar o subir 3 puntos por encima del nivel).
