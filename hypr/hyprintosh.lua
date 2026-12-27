-- Desenfoque de las superficies de Hyprintosh.
hl.layer_rule({
  name = "hyprintosh",
  match = { namespace = "^hyprintosh-.+$" },
  ignore_alpha = 0.12,  -- el cristal es muy translúcido: con 0.3 se quedaba sin desenfoque
  blur = true,
  blur_popups = true,
})

-- La barra de menús es transparente: sin desenfoque de capa (sus menús lo conservan).
hl.layer_rule({
  name = "hyprintosh-bar-clear",
  match = { namespace = "^hyprintosh-bar$" },
  blur = false,
})

-- La ventana de ajustes flota; el resto de ventanas siguen en mosaico.
hl.window_rule({ match = { title = "^Ajustes$" }, float = true, center = true })

-- Botones de ventana (plugin hyprbars, opcional): carga el plugin y recarga la configuración.
hl.on("hyprland.start", function()
  hl.exec_cmd("sh -c 'hyprpm reload -n && sleep 1 && hyprctl reload'")
  -- Arranque de la shell: el servicio pone el entorno gráfico y "restart" evita dos instancias.
  hl.exec_cmd("sh -c 'dbus-update-activation-environment --systemd WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP; systemctl --user restart hyprintosh.service'")
  -- Bloqueo por inactividad (config en ~/.config/hypridle, la escribe Ajustes > General).
  hl.exec_cmd("sh -c 'pgrep -x hypridle >/dev/null || hypridle'")
end)
require("config.hyprintosh-bars")

-- Cursor (generado por scripts/install.sh si WhiteSur está instalado).
pcall(require, "config.hyprintosh-cursor")

-- Teclado y ratón (generado por Ajustes > Teclado y ratón).
pcall(require, "config.hyprintosh-input")

-- Aspecto Liquid Glass de las ventanas (bordes, desenfoque, sombras).
require("config.hyprintosh-glass")

-- Liquid Glass real (plugin hyprglass): se activa solo si el plugin está instalado y cargado.
require("config.hyprintosh-liquidglass")

-- Atajos: va el último para poder sustituir los de la configuración base.
require("config.hyprintosh-binds")

-- Atajos creados en la app Atajos (generado por Hyprintosh; se carga después de los fijos).
pcall(require, "config.hyprintosh-shortcuts")
