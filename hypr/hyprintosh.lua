-- Desenfoque de las superficies de Hyprintosh.
hl.layer_rule({
  name = "hyprintosh",
  match = { namespace = "^hyprintosh-.+$" },
  ignore_alpha = 0.3,
  blur = true,
  blur_popups = true,
})

-- La ventana de ajustes flota; el resto de ventanas siguen en mosaico.
hl.window_rule({ match = { title = "^Ajustes del Sistema$" }, float = true, center = true })

-- Botones de ventana (plugin hyprbars, opcional): carga el plugin y recarga la configuración.
hl.on("hyprland.start", function()
  hl.exec_cmd("sh -c 'hyprpm reload -n && sleep 1 && hyprctl reload'")
end)
require("config.hyprintosh-bars")

-- Aspecto Liquid Glass de las ventanas (bordes, desenfoque, sombras).
require("config.hyprintosh-glass")

-- Liquid Glass real (plugin hyprglass): se activa solo si el plugin está instalado y cargado.
require("config.hyprintosh-liquidglass")

-- Atajos: va el último para poder sustituir los de la configuración base.
require("config.hyprintosh-binds")
