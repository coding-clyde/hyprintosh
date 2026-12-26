# Bugs

| ID | Sev. | Pasos | Esperado / obtenido | Estado |
|---|---|---|---|---|
| B01 | S3 | Ajustes → Escritorio y Dock → Izquierda → Abajo | Placa alrededor de los iconos / placa cuadrada y descolocada | Arreglado: x/y en vez de anclajes condicionales |
| B02 | S3 | Calculadora: 999999999999×999999999999 = ; 1/0 | Resultado reutilizable y aviso / la notación 1e+23 no se podía reutilizar; 1/0 no mostraba nada | Arreglado, con prueba |
| B03 | S4 | Finder → carpeta vacía → vista de lista | «Carpeta vacía» legible / tapado por las franjas | Arreglado |
| B04 | S3 | Instalación sin fuente de emojis → app Emoji | Emojis / cuadros vacíos | Arreglado: `noto-fonts-emoji` en el instalador |
| B05 | S4 | Ajustes → Acerca de | Título de cada fila / un valor largo lo tapaba | Arreglado |
| B06 | S4 | Calendario con sistema no español | Mes en español, como el resto / en inglés | Arreglado |
| B07 | S4 | Launchpad y otros buscadores con el foco puesto | «Buscar» visible como en macOS / campo en blanco | Arreglado |

## Por comprobar en Hyprland real
- Menús: que se cierren al hacer clic fuera (dependen de `HyprlandFocusGrab`, que el banco no tiene).
- Legibilidad de los paneles con el desenfoque activo.

## Diferencias con macOS pendientes
- Centro de control: baldosas rectangulares en lugar de botones redondos y deslizadores en módulos propios.
- Barra de menús con banda teñida (macOS 26 la trae transparente).
- «Sesión» es un panel aparte que macOS no tiene.
- El menú del Dock pisa un poco el icono ampliado.
