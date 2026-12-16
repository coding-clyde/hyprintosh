-- Liquid Glass a nivel de compositor, con el plugin hyprglass (https://github.com/hyprnux/hyprglass):
-- desenfoque real de lo que hay detrás, refracción y dispersión cromática en el borde, brillo especular,
-- resplandor fresnel y bisel, en ventanas y en todas las superficies de la shell (barra, Dock, menús, Spotlight…).
-- Instálalo con scripts/install-liquidglass.sh. Si el plugin no está cargado, no hace nada y
-- sigue valiendo el desenfoque normal de hyprintosh-glass.lua.
local hg = hl.plugin and hl.plugin.hyprglass
if not hg then
  return
end

-- Tema inicial: lo toma de los ajustes de Hyprintosh (la shell lo cambia en vivo con `hyprctl eval`).
local theme = "dark"
do
  local home = os.getenv("HOME") or ""
  local base = os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")
  local f = io.open(base .. "/hyprintosh/settings.json", "r")
  if f then
    local txt = f:read("*a")
    f:close()
    if txt:match('"darkMode"%s*:%s*false') then
      theme = "light"
    end
  end
end

hg.config({
  default_theme = theme,
  default_preset = "hyprintosh",
  layers = { enabled = true, mask_threshold = 0.12, popups = { enabled = true, preset = "hyprintosh-menu" } },
})

-- Ventanas y paneles grandes: bisel luminoso, refracción visible y vidrio sutilmente esmerilado.
hg.preset("hyprintosh", {
  blur_strength = 2.2,
  blur_iterations = 3,
  noise_strength = 0.05,
  refraction_strength = 0.9,
  chromatic_aberration = 0.35,
  fresnel_strength = 0.55,
  specular_strength = 0.75,
  specular_angle = 330,
  bevel_strength = 0.7,
  bevel_size = 3,
  bevel_angle = 330,
  bevel_shadow = 0.25,
  edge_thickness_px = 14,
  edge_height = 22,
  fresnel_reflection = 0.25,
  focus_light = 0.35,
  glass_opacity = 1.0,
  tint_color = 0x8899aa14,
  adaptive_mode = "uniform",
  adaptive_contrast = 4.5,
  dark = { brightness = 0.9, saturation = 0.95, vibrancy = 0.2 },
  light = { brightness = 1.08, saturation = 1.0, vibrancy = 0.15 },
})

-- Barra de menús y Dock: cristal fino y más claro, borde marcado.
hg.preset("hyprintosh-bar", {
  inherits = "hyprintosh",
  blur_strength = 1.6,
  edge_thickness_px = 8,
  edge_height = 12,
  refraction_strength = 0.6,
  focus_light = 0,
})

hg.preset("hyprintosh-dock", {
  inherits = "hyprintosh",
  blur_strength = 1.8,
  edge_thickness_px = 16,
  edge_height = 26,
  refraction_strength = 1.0,
  fresnel_reflection = 0.4,
  focus_light = 0,
})

-- Menús contextuales y tooltips.
hg.preset("hyprintosh-menu", {
  inherits = "hyprintosh",
  edge_thickness_px = 10,
  edge_height = 14,
  refraction_strength = 0.6,
  focus_light = 0,
})

-- Todas las capas de la shell llevan cristal, salvo el escritorio y el atenuador de brillo.
hg.layer("*")
hg.layer("hyprintosh_desktop", { exclude = true })
hg.layer("hyprintosh_dim", { exclude = true })
hg.layer("hyprintosh-bar", { preset = "hyprintosh-bar", mask_threshold = 0.05 })
hg.layer("hyprintosh-dock", { preset = "hyprintosh-dock", mask_feather = 0.45, mask_threshold = 0.05 })
-- Tarjetas sueltas dentro de una capa grande (notificaciones, Centro de control, Spotlight, Launchpad):
-- cada forma que dibuja la shell recibe su propio borde y refracción.
for _, ns in ipairs({ "hyprintosh-banners", "hyprintosh-controlcenter", "hyprintosh-spotlight", "hyprintosh-launchpad",
                      "hyprintosh-switcher", "hyprintosh-missioncontrol", "hyprintosh-stage" }) do
  hg.layer(ns, { mask_mode = "contour", mask_threshold = 0.12 })
end

-- No se aplica al vídeo ni a lo que va a pantalla completa.
hl.window_rule({ match = { class = "^(mpv|vlc|org.kde.haruna)$" }, tag = "+hyprglass_disabled" })
hl.window_rule({ match = { fullscreen = true }, tag = "+hyprglass_disabled" })
