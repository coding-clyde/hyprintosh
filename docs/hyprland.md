# Conectar Hyprintosh con Hyprland

Con la configuración de CachyOS (Lua), copia `hypr/hyprintosh.lua` a `~/.config/hypr/config/hyprintosh.lua` y añade esta línea a `~/.config/hypr/hyprland.lua`:

    require("config.hyprintosh")

Sin Noctalia, `SUPER+Space` ya queda libre. Si Noctalia sigue activo, quita antes su atajo en `config/binds.lua` (la línea `panel-toggle launcher`) para evitar que ambos respondan.

Para probar sin tocar la configuración: `qs -c hyprintosh ipc call spotlight toggle`.
