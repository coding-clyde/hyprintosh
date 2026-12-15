#!/usr/bin/env bash
# Solo lectura: comprueba que los atajos obligatorios existen en Hyprland.
command -v hyprctl >/dev/null || { echo "hyprctl no encontrado"; exit 1; }

hyprctl binds -j | python3 -c '
import json, sys
binds = json.load(sys.stdin)
SUPER = 64
need = [
    ("SUPER+D  (Monocle)", "d"), ("SUPER+F  (pantalla completa)", "f"),
    ("SUPER+Q  (cerrar)", "q"), ("SUPER+Space  (Spotlight)", "space"),
    ("SUPER+clic izq.  (mover)", "mouse:272"), ("SUPER+clic der.  (redimensionar)", "mouse:273"),
]
bad = 0
for label, key in need:
    hits = [b for b in binds if b["modmask"] == SUPER and b["key"].lower() == key]
    print(("OK      " if hits else "FALTA   ") + label)
    bad += not hits
    if len(hits) > 1:
        print("        aviso: definido %d veces; se anularía solo si es un alternador" % len(hits))
sys.exit(1 if bad else 0)
'
