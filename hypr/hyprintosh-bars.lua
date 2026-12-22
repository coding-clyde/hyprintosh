-- Barras de título con botones tipo macOS (plugin hyprbars).
-- Instalar el plugin: scripts/install.sh
-- Sin el plugin cargado, este archivo no hace nada.
-- Con configuración Lua, hyprctl dispatch solo acepta expresiones hl.dsp.*.
-- Los círculos no llevan símbolo: hyprbars no puede mostrarlo solo al pasar el ratón
-- y los glifos de otras fuentes se veían como cuadros. Los iconos (×, –, monocle) están en la barra superior.
if not (hl.plugin and hl.plugin.hyprbars) then
  return
end

-- Las ventanas propias (Finder, Ajustes…) dibujan sus semáforos: sin barra encima, para no repetirlos.
hl.window_rule({ match = { class = "^org\\.quickshell$" }, ["hyprbars:no_bar"] = "true" })

hl.config({
  plugin = {
    hyprbars = {
      bar_height = 28,
      bar_color = "rgba(1e1e22cc)",
      bar_blur = true,
      bar_title_enabled = true,
      bar_text_align = "center",
      bar_buttons_alignment = "left",
      bar_part_of_window = true,
      bar_precedence_over_border = true,
      bar_padding = 10,
      bar_button_padding = 8,
      col = { text = "rgba(f5f5f7ff)" },
      -- Doble clic en la barra: Monocle, igual que el botón verde.
      on_double_click = "hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = 1 })'",
    },
  },
})

-- Rojo: cerrar. Amarillo: minimizar (a "special:minimized", donde el Dock las lista).
-- Verde: Monocle (fullscreen 1 = maximizado en mosaico), nunca pantalla completa real.
hl.plugin.hyprbars.add_button({
  bg_color = "rgb(ff5f57)", fg_color = "rgb(4d0000)", size = 13, icon = "",
  action = "hyprctl dispatch 'hl.dsp.window.close()'",
})
hl.plugin.hyprbars.add_button({
  bg_color = "rgb(febc2e)", fg_color = "rgb(4d3300)", size = 13, icon = "",
  action = "hyprctl dispatch 'hl.dsp.window.move({ workspace = \"special:minimized\", follow = false })'",
})
hl.plugin.hyprbars.add_button({
  bg_color = "rgb(28c840)", fg_color = "rgb(003300)", size = 13, icon = "",
  action = "hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = 1 })'",
})
