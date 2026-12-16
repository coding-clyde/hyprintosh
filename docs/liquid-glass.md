# Liquid Glass: cómo funciona de verdad

Hyprland pinta el desenfoque en el compositor y Qt no puede ver lo que hay detrás de otras ventanas, así que el cristal se reparte en **dos capas**, cada una con lo que técnicamente puede hacer:

| Capa | Qué hace | Dónde |
|---|---|---|
| **Compositor: plugin `hyprglass`** | Desenfoque real y dinámico de lo que hay detrás, refracción del borde, aberración cromática, brillo especular, resplandor fresnel, bisel, luz de foco, adaptación claro/oscuro, contraste adaptativo | Ventanas (Ajustes, Finder, Notas, kitty…), barra, Dock, menús, Spotlight, Launchpad, Centro de control, notificaciones |
| **Shell: `GlassLens` (shader Qt propio)** | Lente convexa con refracción real, dispersión, desenfoque y especular sobre el contenido de la propia shell | Pomo del interruptor y del deslizador (y cualquier control nuevo) |

## Instalación

    scripts/install-liquidglass.sh      # hyprpm add/enable hyprglass (compila contra tu Hyprland)
    scripts/build-shaders.sh            # solo si cambias shell/shaders/*.frag (se incluyen ya compilados)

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
