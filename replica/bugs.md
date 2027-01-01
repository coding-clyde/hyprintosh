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
| B17 | S2 | Vista rápida de un archivo de texto | Tamaño y contenido / «0 B» y vacía | Arreglado |
| B18 | S3 | Vista previa de HTML (archivo, portapapeles, título de aviso) | Se ve como texto / se interpretaba | Arreglado |
| B19 | S2 | Llega un aviso con otros en pantalla | Los anteriores siguen igual / se recreaban y reiniciaban su caducidad | Arreglado |
| B20 | S3 | Antigüedad de un aviso | Avanza / se quedaba en «ahora» | Arreglado |
| B21 | S2 | Termina el temporizador | Avisa / no hacía nada | Arreglado |
| B22 | S3 | Galería: borrar o pasar de foto | Va a la siguiente imagen / abría el vídeo o seguía en la borrada | Arreglado |
| B23 | S3 | Spotlight sin fd | Busca corchetes; omite papelera y ocultos / no encontraba `[1]` y listaba la papelera | Arreglado |
| B24 | S4 | Spotlight, último resultado | Con margen / pegado al borde | Arreglado |
| B25 | S3 | Restaurar o ver la papelera con XDG_DATA_HOME | Usa esa ruta / usaba ~/.local/share | Arreglado |
| B26 | S3 | Nombres con # en fondo, miniaturas e iconos | La imagen se ve / ruta mal formada | Arreglado |
| B27 | S3 | Dos capturas en el mismo segundo | Dos archivos / la segunda pisaba la primera | Arreglado |
| B28 | S3 | Ampliación del Dock | El icono bajo el cursor es el mayor / quedaba corrida hacia la derecha | Arreglado |
| B29 | S2 | Abrir una carpeta desde el Dock o el Escritorio | El Finder va a ella / tras cerrarlo, o si ya la había pedido, se quedaba en otra | Arreglado |
| B30 | S2 | Abrir una app propia minimizada desde Spotlight o Launchpad | Vuelve / no pasaba nada | Arreglado |
| B31 | S2 | Clic en la papelera del Dock | Abre la Papelera del Finder / lanzaba otro gestor de archivos | Arreglado |
| B32 | S3 | Papelera abierta en una cuenta sin papelera todavía | Se actualiza / seguía «vacía» | Arreglado |
| B33 | S3 | F2 o Ctrl+V dentro de la papelera | No hacen nada / rompían «Restaurar» | Arreglado |
| B34 | S3 | Pulsar la carpeta actual mientras se busca | Sale de la búsqueda / no hacía nada | Arreglado |
| B35 | S3 | Instalar una app anclada con el Dock abierto | Aparece / no salía hasta abrir una ventana | Arreglado |
| B36 | S4 | «1 elementos», «1 seleccionados» | Singular / plural | Arreglado |
| B37 | S1 | Cambiar dos ajustes seguidos (aplicar un perfil, restaurar, anclar en el Dock) | Se guardan los dos / uno se deshacía solo | Arreglado: escritura inmediata de los ajustes |
| B38 | S2 | Calculadora: teclear 1,5+1 | 2.5 / 16 (la coma se ignoraba) | Arreglado |
| B39 | S3 | Calculadora: 5+7 = y después 3 | Resultado en grande y 3 empieza de cero / «12» en pequeño y «123» | Arreglado |
| B40 | S3 | Reloj de la barra y fecha de Notas | En español / «Mon 28 Dec» | Arreglado |
| B41 | S3 | Reloj de 12 horas con segundos | «1:46:12 p. m.» / «1:46 PM:12» | Arreglado |
| B42 | S3 | Abrir el calendario pasada la medianoche | Marca hoy / seguía marcando el día anterior | Arreglado |
| B43 | S3 | Pulsar un hueco del Launchpad | Se cierra / no pasaba nada, y la rejilla quedaba descentrada | Arreglado |
| B44 | S3 | Arrancar con el tema automático activado | Tema según la hora / se quedaba el anterior | Arreglado: los ajustes se cargan antes de usarse |
| B45 | S3 | Dock en el primer arranque | Aplicaciones de serie ancladas / vacío, y aparecían al anclar la primera | Arreglado |
| B46 | S3 | Minimizar la última ventana o quedarse en un escritorio vacío | Barra sin aplicación y sin semáforos / seguían el nombre y los botones de la anterior | Arreglado |
| B47 | S4 | Escribir en Spotlight | Solo resultados de lo escrito / quedaban archivos de la búsqueda anterior | Arreglado |
| B48 | S2 | Red: poner mal la contraseña de una Wi-Fi | Avisa / no pasaba nada | Arreglado |
| B49 | S3 | Red con «:» en el nombre | Nombre tal cual / aparecía cortado, con «\» | Arreglado |
| B50 | S3 | Teclado: arrastrar los controles de repetición | Se aplica una vez / un `hyprctl reload` por cada paso (10 en un arrastre) | Arreglado |
| B51 | S3 | Teclado: distribución «es, us» o un código mal escrito | Se aplica o avisa / se guardaba y no hacía nada | Arreglado |
| B52 | S4 | Batería: tiempo restante y modo de energía | «2 h 0 min», sin «Rendimiento» si el equipo no lo tiene / podía salir «1 h 60 min» y un modo que no hacía nada | Arreglado (sin probar con batería real) |
| B53 | S1 | Importar ajustes con el archivo roto | Se conservan los actuales / los sustituía sin copia | Arreglado: valida y deja `settings.json.bak` |
| B54 | S3 | Fondo: escribir «~/…» como carpeta o vídeo | Carpeta personal / se guardaba «~» tal cual y no se veía nada | Arreglado |
| B55 | S3 | Carpeta de fondos con «#» en el nombre | Se ven las imágenes / rejilla vacía en Ajustes | Arreglado |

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
