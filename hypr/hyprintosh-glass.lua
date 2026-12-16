-- Aspecto Liquid Glass para todas las ventanas: esquinas redondeadas, desenfoque, sombra suave y bordes finos.
-- Para desactivarlo, quita la línea require("config.hyprintosh-glass") de hyprintosh.lua.
hl.config({
  general = {
    gaps_in = 4,
    gaps_out = 10,
    border_size = 1,
    col = {
      active_border = "rgba(ffffff40)",
      inactive_border = "rgba(ffffff14)",
    },
  },
  decoration = {
    rounding = 14,
    active_opacity = 1.0,
    inactive_opacity = 0.94,
    fullscreen_opacity = 1.0,
    blur = {
      enabled = true,
      size = 10,
      passes = 3,
      vibrancy = 0.25,
      noise = 0.02,
      special = true,
    },
    shadow = {
      enabled = true,
      range = 28,
      render_power = 3,
      color = "rgba(00000066)",
    },
  },
})

-- Las terminales translúcidas usan su propia transparencia (kitty: background_opacity);
-- el vídeo y el navegador no se vuelven translúcidos al perder el foco.
hl.window_rule({ match = { class = "^(firefox|zen|chromium|google-chrome|mpv|vlc|org.kde.haruna)$" }, opacity = "1.0 override" })
