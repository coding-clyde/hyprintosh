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
    rounding = 16,
    active_opacity = 1.0,
    inactive_opacity = 0.94,
    fullscreen_opacity = 1.0,
    blur = {
      enabled = true,
      size = 9,
      passes = 4,
      -- Como el material del kit: desenfoque amplio que conserva y aviva el color de detrás.
      vibrancy = 0.6,
      vibrancy_darkness = 0.4,
      contrast = 1.0,
      brightness = 1.0,
      noise = 0.008,
      popups = true,
      special = true,
    },
    shadow = {
      enabled = true,
      -- macOS 27: la ventana activa destaca con una sombra más profunda que las demás.
      range = 40,
      render_power = 3,
      color = "rgba(0000008c)",
      color_inactive = "rgba(00000038)",
    },
  },
})

-- Las terminales translúcidas usan su propia transparencia (kitty: background_opacity);
-- el vídeo y el navegador no se vuelven translúcidos al perder el foco.
hl.window_rule({ match = { class = "^(firefox|zen|chromium|google-chrome|mpv|vlc|org.kde.haruna)$" }, opacity = "1.0 override" })
