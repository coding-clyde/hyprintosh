-- Atajos de Hyprintosh. Funciona sobre cualquier configuración base (la de Hyprland por
-- defecto o la de CachyOS): cada atajo se libera primero (unbind) y se vuelve a asignar,
-- así los que ya existían con otro significado (p. ej. SUPER+Q = abrir kitty) se sustituyen.
-- Este archivo debe cargarse DESPUÉS de los atajos base: "unbind" solo elimina los previos.

local mod = "SUPER"
local qs = "qs -c hyprintosh ipc call "

local function bind(keys, dispatcher, opts)
  pcall(hl.unbind, keys)
  if opts then hl.bind(keys, dispatcher, opts) else hl.bind(keys, dispatcher) end
end

local function ipc(keys, call, opts)
  bind(keys, hl.dsp.exec_cmd(qs .. call), opts)
end

-- Ventanas
bind(mod .. " + Q", hl.dsp.window.close())
bind(mod .. " + D", hl.dsp.window.fullscreen({ mode = 1 }))   -- monocle (no pantalla completa)
bind(mod .. " + F", hl.dsp.window.fullscreen())               -- pantalla completa
bind(mod .. " + ALT + Space", hl.dsp.window.float({ action = "toggle" }))
bind(mod .. " + Escape", hl.dsp.exec_cmd("hyprctl kill"))

-- Mover / redimensionar con el ratón
bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Foco y movimiento con el teclado
for key, dir in pairs({ Left = "left", Right = "right", Up = "up", Down = "down" }) do
  bind(mod .. " + " .. key, hl.dsp.focus({ direction = dir }))
  bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = dir:sub(1, 1) }))
end

-- Interfaz de Hyprintosh
ipc(mod .. " + Space", "spotlight toggle")
ipc(mod .. " + period", "spotlight toggle")
ipc(mod .. " + X", "controlcenter toggle")
ipc(mod .. " + Z", "settings toggle")
ipc(mod .. " + A", "panel toggle notifications")
ipc(mod .. " + V", "panel toggle clipboard")
ipc(mod .. " + ALT + C", "panel toggle session")
ipc(mod .. " + L", "session lock")
ipc(mod .. " + SHIFT + W", "settings show Wallpaper.qml")
ipc(mod .. " + Tab", "windowswitcher next")
ipc("ALT + Tab", "windowswitcher next")
ipc("ALT + SHIFT + Tab", "windowswitcher previous")
ipc(mod .. " + CONTROL + Up", "panel toggle missioncontrol")
ipc(mod .. " + G", "panel toggle launchpad")


-- Snap avanzado de ventanas (SUPER+ALT): mitades (repetir = dos tercios, tercio), cuartos, tercios, centrar, maximizar
for key, name in pairs({ Left = "left", Right = "right", Up = "top", Down = "bottom",
                         U = "top-left", I = "top-right", J = "bottom-left", K = "bottom-right",
                         E = "third-left", R = "third-center", T = "third-right",
                         C = "center", Return = "maximize" }) do
  ipc(mod .. " + ALT + " .. key, "snap window " .. name)
end
ipc(mod .. " + ALT + Escape", "activity toggle")
ipc(mod .. " + ALT + P", "mode toggle presentation")
ipc(mod .. " + ALT + M", "mode toggle game")
ipc(mod .. " + ALT + A", "assistant toggle")
ipc(mod .. " + ALT + S", "screensaver toggle")
ipc(mod .. " + SHIFT + S", "share toggle")
ipc(mod .. " + SHIFT + T", "timemachine toggle")
ipc(mod .. " + SHIFT + A", "appcenter toggle")
ipc(mod .. " + R", "reminders toggle")

-- Capturas
ipc("Print", "screenshot capture region")
ipc(mod .. " + Print", "screenshot capture screen")
ipc(mod .. " + SHIFT + Print", "panel toggle screenshot")

-- Teclas multimedia
ipc("XF86AudioRaiseVolume", "audio volumeUp", { locked = true, repeating = true })
ipc("XF86AudioLowerVolume", "audio volumeDown", { locked = true, repeating = true })
ipc("XF86AudioMute", "audio mute", { locked = true })
ipc("XF86AudioMicMute", "audio micMute", { locked = true })
ipc("XF86AudioPlay", "media toggle", { locked = true })
ipc("XF86AudioPause", "media pause", { locked = true })
ipc("XF86AudioNext", "media next", { locked = true })
ipc("XF86AudioPrev", "media previous", { locked = true })
ipc("XF86MonBrightnessUp", "brightness up", { locked = true, repeating = true })
ipc("XF86MonBrightnessDown", "brightness down", { locked = true, repeating = true })

-- Aplicaciones
bind(mod .. " + Return", hl.dsp.exec_cmd("kitty"))
bind(mod .. " + E", hl.dsp.exec_cmd("xdg-open " .. (os.getenv("HOME") or "~")))
