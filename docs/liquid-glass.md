# Liquid Glass: cómo funciona de verdad

Hyprland pinta el desenfoque en el compositor y Qt no puede ver lo que hay detrás de otras ventanas, así que el cristal se reparte en **dos capas**, cada una con lo que técnicamente puede hacer:

| Capa | Qué hace | Dónde |
|---|---|---|
| **Compositor: plugin `hyprglass`** | Desenfoque real y dinámico de lo que hay detrás, refracción del borde, aberración cromática, brillo especular, resplandor fresnel, bisel, luz de foco, adaptación claro/oscuro, contraste adaptativo | Ventanas (Ajustes, Finder, Notas, kitty…), barra, Dock, menús, Spotlight, Launchpad, Centro de control, notificaciones |
| **Shell: `GlassLens` (shader Qt propio)** | Lente convexa con refracción real, dispersión, desenfoque y especular sobre el contenido de la propia shell | Pomo del interruptor y del deslizador (y cualquier control nuevo) |

## Instalación

    scripts/install.sh                  # incluye hyprpm add/enable hyprglass (compila contra tu Hyprland)
    scripts/install.sh --shaders        # solo si cambias shell/shaders/*.frag (se incluyen ya compilados)

`hypr/hyprintosh-liquidglass.lua` se carga desde `hyprintosh.lua` y **no hace nada si el plugin no está cargado**: sin él quedan el desenfoque normal de `hyprintosh-glass.lua` y los controles con shader.

Ajustes > Apariencia > *Liquid Glass en ventanas* hace las ventanas translúcidas (barras laterales sobre el cristal, contenido opaco). El cambio claro/oscuro también cambia el tema de hyprglass en vivo (`hyprctl eval`).

## Ajuste fino

Los presets (`hyprintosh`, `hyprintosh-bar`, `hyprintosh-dock`, `hyprintosh-menu`) están en `hypr/hyprintosh-liquidglass.lua`. Para probar valores sin recargar:

    hyprctl eval 'hl.plugin.hyprglass.config({ edge_height = 30, refraction_strength = 1.2 })'
    hyprctl configerrors
    hyprctl hyprglass status

## Qué está comprobado y qué no

- **Comprobado:** el shader `glasslens` compila con `qsb` y se **renderizó con OpenGL (Mesa llvmpipe)**: ver `docs/img/glasslens-render.png` y `docs/img/switch-slider-render.png`. De ahí salieron dos correcciones (artefactos en esquinas con bisel mayor que el radio; texto espejado por refracción demasiado profunda). Los componentes `GlassSwitch`/`GlassSlider` también se renderizaron tal cual están en el repo. La sintaxis Lua se comprobó y `hyprintosh-liquidglass.lua` se ejecutó contra un `hl` simulado, con y sin plugin.
- **Sin comprobar (necesita tu Hyprland):** el plugin `hyprglass` en sí (instalación con hyprpm, que coincida con tu 0.56.2), los valores de los presets (son un punto de partida basado en su documentación, hay que afinarlos a ojo contra las imágenes de referencia), y cómo se ve cada ventana de la shell con él.
- **Límites reales:** las aplicaciones externas (GTK, Electron…) reciben el cristal del compositor si su ventana es translúcida (kitty lo es), pero dibujan sus propios controles. El plugin engancha funciones internas de Hyprland, así que puede pausarse tras una actualización de Hyprland hasta que salga su versión nueva.

## Acabado y física de los controles (UI Kit macOS 27)

Los valores salen del kit de Figma «macOS 27 (Community)» (páginas Examples, Materials y Windows) y están centralizados en `shell/services/Theme.qml`:

| Token | Valor del kit |
|---|---|
| `materialBlur` | desenfoque de fondo de 60 px (lo aplica el compositor) |
| `matUltraThick` … `matUltraThin` | claro `#f6f6f6` al 72 / 60 / 48 / 36 % (Ultra Thick `#ececec` al 88 %); oscuro negro al 50 / 40 / 29 / 20 / 10 % |
| `glass` / `sidebarColor` | material Thick (paneles) y Medium (barra lateral de Ajustes) |
| `radiusWindow` | 16 (ventana y diálogo); `hypr/hyprintosh-glass.lua` usa el mismo `rounding` |
| `radiusGlassLarge` | 34 (paneles flotantes: Centro de control, Spotlight, tarjetas); sustituye al antiguo `radiusPanel` (24, valor propio) |
| `windowStroke` | trazo interior blanco al 20 % (oscuro) |
| `rimBright` / `rimDim` / `rimFar` / `innerGlow` | reflejo especular del borde y brillo interior superior e inferior |

Componentes nuevos: `GlassRim` (anillo especular diagonal, efecto de capa: solo en superficies grandes), `Squish` (squash & stretch con `SpringAnimation`) y `ScrollEdge` (desenfoque del contenido que pasa bajo la cabecera). `GlassSurface`, `GlassButton`, `Choice`, `GlassSwitch`, `GlassSlider`, `GlassField`, `SettingsGroup`, `ToggleTile` y la ventana de Ajustes los usan. El muelle se ajusta en `Theme.springStiffness`, `springDamping` y `springMass` (menos amortiguación = más rebote). Con *Reducir movimiento* (Accesibilidad) no se anima nada.

Requiere Qt 6.7 o superior (`RectangularShadow`).

**Comprobado:** los componentes y la ventana de Ajustes se cargaron y renderizaron con Qt 6.12 (OpenGL por software, claro y oscuro) con servicios simulados, y la respuesta del muelle se midió (rebote al pulsar, al soltar y al arrastrar). **Sin comprobar:** el aspecto con `hyprglass` detrás y con Quickshell real; en el banco de pruebas la barra lateral translúcida se pinta gris (pasa igual con el código anterior), así que no sirve para juzgar su transparencia.

## Dock (pieza 1 del rediseño 1:1)

Medidas del kit con icono de 36 px: margen 8, hueco entre iconos 9, lado pegado al borde 11 (alto total 55; ahí va el punto de «app abierta», 4 px `#707070`), radio 15. `Dock.qml` las escala con `dockSize` (`k = dockSize / 36`), así que a 52 px conserva las proporciones del kit.

Cristal: `Theme.dockFill` / `dockEdge` / `dockInnerGlow` / `dockSpecular`. Los modos de fusión de Figma (LUMINOSITY, LINEAR_DODGE, LINEAR_BURN) no existen en QML: cada pila de capas se ha sustituido por un color plano calculado con alfa normal. **Son aproximaciones propias, no valores de Figma**, y hay que ajustarlas a ojo sobre Hyprland real (el desenfoque lo pone hyprglass).

`GlassSurface` gana `specular` (línea de 1,5 px en los cantos superior e inferior), `glowColor`, `glowTop` y `glowBottom`.

Sin leer en Figma (error 429 persistente): página Colors (colores de texto y paleta de acento), Menus (menús contextuales) y Buttons.

## Finder (pieza 2)

- Barra lateral: 240 de ancho, zona de semáforos de 52, filas de 212 (margen 14), tamaño «Large» del kit (alto 36, radio 8), cabeceras de 43. Selección `sidebarSelection` (activa) y `sidebarSelectionInactive` (ventana sin foco).
- Barra de herramientas de 52: cápsulas `ToolbarGroup` (36 px, radio de cápsula), `ToolbarButton` (28 px) y `ToolbarSegmented` (el indicador viaja con muelle y se estira).
- `Stoplights` (círculos de 14 px) actúan sobre la ventana activa de Hyprland (`killactive`, `special:minimized`, `fullscreen 1`), igual que los de la barra de menús. Relleno clásico: los tonos del kit (#fa9891, #ffda66, #ade392) se usan solo en el brillo, pendientes de confirmar contra la otra variante.
- Aproximaciones propias (no valores de Figma): relleno y borde de las cápsulas (MULTIPLY no existe en QML), indicador del segmentado, símbolo desactivado en claro y separación de 6 px entre semáforos.
- `terminal.svg` tenía el trazo negro y no se veía en oscuro; ahora es blanco como el resto de iconos.

## Ajustes (pieza 3)

Barra lateral con las medidas del Finder: 240 de ancho, semáforos en la zona de 52, filas Large (36, radio 8) y selección en gris del kit (`sidebarSelection`, atenuada si la ventana pierde el foco). La píldora conserva el muelle y el estiramiento al cambiar de página. La cabecera de contenido sigue en 64 px (decisión propia; el kit usa 52 en la barra de herramientas).

## Canto de cristal y botones elásticos

- `GlassRim` usa `shaders/glassedge.frag` (línea de luz, resplandor interior y grosor) en lugar de degradados; lo llevan paneles, menús, avisos, Dock y cápsulas. El material es más translúcido y el compositor aviva el color de detrás (`vibrancy`, `ignore_alpha = 0.12`).
- `Elastic` estira las cápsulas de Finder al arrastrarlas. La ventana solo se mueve desde la zona libre de la barra.
- **Comprobado** con Qt 6.12 y un fondo de las capturas desenfocado en la propia prueba. **Sin comprobar** en Hyprland con hyprglass.
