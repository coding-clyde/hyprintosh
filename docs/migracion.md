# Cambiar de Noctalia a Hyprintosh (y volver)

    scripts/switch-to-hyprintosh.sh        # --no-service si no quieres el servicio de usuario
    pkill -f noctalia                      # solo puede haber un servidor de notificaciones
    hyprctl reload
    systemctl --user start hyprintosh      # o: qs -c hyprintosh

Qué hace, en este orden:
1. Copia `~/.config/hypr` (y `~/.config/noctalia` si existe) a `~/.config/hyprintosh/backups/<fecha>/`.
2. Enlaza la shell (`install.sh`) e instala `~/.local/bin/hyprintosh-msg`.
3. Copia `hyprintosh*.lua` a `~/.config/hypr/config/` y añade `require("config.hyprintosh")` a `hyprland.lua`.
4. Si existe la línea `local noctCall = "noctalia msg "` en `config/binds.lua`, la apunta a `hyprintosh-msg`: todos los atajos de CachyOS siguen funcionando sin Noctalia.
5. Comenta `hl.exec_cmd("noctalia")` en `config/autostart.lua`. No desinstala nada.
6. Crea `hyprintosh.service` (reinicio automático si la shell se cae, `Restart=on-failure`).

Volver: `scripts/rollback-hyprintosh.sh`. Restaura la copia más antigua (el estado original), aparta los archivos añadidos a `removed/` dentro de esa copia y desactiva el servicio.

## Atajos sobre una configuración base distinta
`hypr/hyprintosh-binds.lua` hace `unbind` + `bind` de cada atajo, así que sirve también con la configuración por defecto de Hyprland (donde `SUPER+Q` abre kitty). Se carga el último: `unbind` solo elimina lo definido antes.

## Verificado
- Cambio, segunda ejecución (idempotente) y vuelta atrás probados en un HOME de prueba con el árbol de CachyOS: tras el rollback, `diff -r` con el original no muestra diferencias.
- `hyprintosh-msg` probado con un `qs` simulado contra los 22 comandos `noctalia msg` de `binds.lua`.
## No verificado
- Arranque real con Hyprland y Quickshell (no hay entorno gráfico en el desarrollo): hay que probarlo en tu máquina.
