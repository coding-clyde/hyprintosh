# Ventanas (fase 8)

## Atajos obligatorios
Los de CachyOS ya los cubren, así que Hyprintosh **no los redefine** (duplicarlos haría que un alternador se anulara a sí mismo):

| Atajo | Acción | Origen |
|---|---|---|
| SUPER+D | Monocle (`fullscreen 1`: la ventana sigue en mosaico y ocupa el espacio de trabajo) | CachyOS |
| SUPER+F | Pantalla completa | CachyOS |
| SUPER+Q | Cerrar ventana | CachyOS |
| SUPER+clic izq. / der. y arrastrar | Mover / redimensionar | CachyOS |
| SUPER+Space | Spotlight | Hyprintosh (`hypr/hyprintosh.lua`) |

Comprobación: `scripts/install.sh` avisa de los atajos obligatorios que falten.

## Botones de ventana
Hyprland no dibuja barras de título; se usa el plugin **hyprbars** (`hypr/hyprintosh-bars.lua`):
rojo cierra, amarillo minimiza (envía la ventana a `special:minimized`, donde la lista el Dock) y verde activa Monocle, no pantalla completa. El doble clic en la barra también.

1. `scripts/install.sh` instala el plugin con hyprpm (compila) y copia `hypr/hyprintosh-bars.lua` junto a `hyprintosh.lua` (`~/.config/hypr/config/`).
2. Si hace falta, reinicia Hyprland.

## Límites
- Los plugins se recompilan contra cada versión de Hyprland; tras actualizarlo puede fallar hasta ejecutar `hyprpm update`.
- Si usas gestión de permisos de Hyprland, permite a hyprpm cargar plugins: `hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")`.
- Los colores de la barra son fijos (oscuros); aún no siguen el modo claro.
- La API Lua de hyprbars se tomó de su documentación; los nombres de las opciones de la barra no se han podido verificar sin Hyprland.
