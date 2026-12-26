# Plan de pruebas de Hyprintosh

Banco de pruebas: Ubuntu 26.04 en chroot, Quickshell 0.3.2, Sway sin pantalla (1440×900), ratón virtual
y un simulador del socket IPC de Hyprland. **No** cubre lo que hace el compositor real: desenfoque,
hyprglass, redondeo de ventanas, hyprbars, mosaico ni el cierre de menús al hacer clic fuera.

| ID | Flujo | Caso | Resultado |
|---|---|---|---|
| F01-H1 | Dock | Izquierda → abajo → derecha desde Ajustes | Falló, arreglado (B01) |
| F01-E1 | Dock | 45 + 30 cambios de lado seguidos | Pasa |
| F02-H1 | Ajustes | Abrir las 23 páginas | Pasa |
| F02-E1 | Ajustes | ~670 clics y arrastres por página en todos los controles | Sin caídas |
| F03-H1 | Paneles | Centro de control, notificaciones, calendario, sesión, portapapeles, captura, Launchpad, Mission Control | Abren |
| F04-H1 | Apps propias | Finder, Galería, Notas, Atajos, Calculadora, Reloj, Emoji, Fuentes, Discos, Fondos, Visor, Actividad | Abren |
| F05-E1 | Calculadora | Resultado enorme y reutilizarlo; dividir entre 0 | Falló, arreglado (B02) |
| F06-E1 | Finder | Carpeta vacía en vista de lista | Falló, arreglado (B03) |
| F07-E1 | Notificaciones | Texto muy largo, URL sin espacios, emoji, urgente | Pasa |
| F08-H1 | Escritorio | Arrastrar un icono y que se guarde | Pasa |
| F09-H1 | Spotlight | Buscar «finder» | Pasa |
| F10-H1 | Menú Apple | «Apagar equipo…» pide confirmación (no se ejecutó) | Pasa |
| F11-H1 | Modo claro | Centro de control, Ajustes, Finder | Pasa |

Sin probar: Wi-Fi, Bluetooth, audio, batería, KDE Connect (el banco no tiene ese hardware), Stage Manager,
selector de ventanas, minimizar, bloqueo, captura real, varios monitores.

Automatizado en el repo: `node tests/calc.test.js`.
