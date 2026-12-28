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
| B08 | S4 | Clic derecho en un icono ampliado del Dock | Menú por encima del icono / lo pisaba | Arreglado |
| B09 | S1 | Renombrar con el nombre de una carpeta que existe | Se rechaza / el archivo acababa dentro de la carpeta | Arreglado |
| B10 | S2 | Pegar o soltar sobre un nombre repetido | «nombre copia» / mezclaba carpetas, dejaba copias `.~1~` o no hacía nada | Arreglado |
| B11 | S2 | Restaurar cuando ya hay algo en la ruta original | Se restaura al lado / no hacía nada | Arreglado |
| B12 | S2 | Buscar en el Finder | Carpetas como carpetas, también bajo rutas ocultas / salían como archivos o nada | Arreglado |
| B13 | S3 | Teclado del Finder después de buscar | Supr, Ctrl+C… actúan sobre la lista / seguían en el campo | Arreglado |
| B14 | S3 | Resultados tras borrar, o campo al cambiar de carpeta | Se actualizan / quedaban viejos | Arreglado |
| B15 | S2 | Dos notas nuevas en el mismo segundo, o duplicar dos veces | Archivos distintos / la segunda pisaba la primera | Arreglado |
| B16 | S3 | Barra de Notas | Botones sin encimarse / se solapaban | Arreglado |

## Por comprobar en Hyprland real
- Menús: que se cierren al hacer clic fuera (dependen de `HyprlandFocusGrab`, que el banco no tiene).
- Legibilidad de los paneles con el desenfoque activo.
- Barra transparente: sin desenfoque ni cristal en la banda, y los menús que salen de ella conservan el suyo.
- Centro de control: cada módulo con su propio desenfoque y borde; controles multimedia con un reproductor abierto.

- Sombra de ventana activa e inactiva (`hypr/hyprintosh-glass.lua`).

## Diferencias con macOS resueltas
- Centro de control por módulos sueltos, botones redondos y deslizadores en cápsula.
- Barra de menús transparente; el texto pasa a negro sobre fondos claros.
- Sin panel «Sesión»: SUPER+ALT+C abre el menú del sistema.
- Menús con las medidas del kit y más esmerilados; barras laterales menos translúcidas.
- Control «Liquid Glass» de transparente a tintado, como en macOS 27.
