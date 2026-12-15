-- Desenfoque de las superficies de Hyprintosh.
hl.layer_rule({
  name = "hyprintosh",
  match = { namespace = "^hyprintosh-.+$" },
  ignore_alpha = 0.3,
  blur = true,
  blur_popups = true,
})

-- Atajos de Hyprintosh.
hl.bind("SUPER + Space", hl.dsp.exec_cmd("qs -c hyprintosh ipc call spotlight toggle"))
hl.bind("SUPER + X", hl.dsp.exec_cmd("qs -c hyprintosh ipc call controlcenter toggle"))
hl.bind("SUPER + Z", hl.dsp.exec_cmd("qs -c hyprintosh ipc call settings toggle"))

-- La ventana de ajustes flota; el resto de ventanas siguen en mosaico.
hl.window_rule({ match = { title = "^Ajustes del Sistema$" }, float = true, center = true })

-- Botones de ventana: carga el plugin y recarga la configuración para que lo detecte.
hl.on("hyprland.start", function()
  hl.exec_cmd("sh -c 'hyprpm reload -n && sleep 1 && hyprctl reload'")
end)
require("config.hyprintosh-bars")
