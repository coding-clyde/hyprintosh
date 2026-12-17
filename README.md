# Hyprintosh

Shell de escritorio inspirada en macOS para Hyprland, hecha con Quickshell y QML. Pensada para CachyOS/Arch.

## Instalación

Requisitos: Hyprland 0.55 o superior con configuración en Lua (`~/.config/hypr/hyprland.lua`), y `pacman`.

```bash
git clone https://github.com/coding-clyde/hyprintosh.git ~/hyprintosh
cd ~/hyprintosh
scripts/hyprintosh-install.sh
```

El instalador:

- instala los paquetes oficiales que falten (con `pacman --needed`; los que ya están no se tocan);
- avisa de los paquetes del AUR si no tienes `paru` o `yay`;
- si no tienes `~/.config/hypr/hyprland.lua`, crea una base mínima; si ya lo tienes, no la sustituye;
- enlaza la shell, configura kitty y el tema, y copia la configuración de Hyprland.

Después, cierra sesión y entra en Hyprland. Hyprland arranca la shell con `hyprintosh.service`.

Para ver qué faltaría sin instalar nada: `scripts/hyprintosh-install.sh --check`.

## Actualización

```bash
cd ~/hyprintosh
scripts/update.sh          # actualiza si hay novedades
scripts/update.sh --check  # solo muestra los cambios
```

`update.sh` hace `git pull --ff-only`. Si tienes cambios locales en el repo o el historial ha divergido, se detiene y te lo explica; no borra ni descarta nada. Después:

- instala solo las dependencias que falten; no vuelve a elegir el tema;
- actualiza `config/*.lua`, `hyprintosh-msg`, el servicio y la configuración de kitty;
- conserva tus ajustes (`~/.config/hyprintosh/settings.json`), el Dock, los fondos, los perfiles, las notas y las apps que hayas desinstalado;
- si has editado un archivo instalado, no lo sobrescribe: deja la versión nueva junto al tuyo como `<archivo>.hyprintosh-new` y te avisa;
- reinicia la shell sin dejar dos instancias y recarga Hyprland si cambió su configuración;
- comprueba que la shell ha arrancado; si no, muestra el error y los pasos para volver a la versión anterior.

Si no hay nada nuevo, lo dice y no toca nada.

## Dónde quedan las cosas

- `~/.config/hyprintosh/settings.json`: tus ajustes.
- `~/.config/hyprintosh/manifest`: qué archivos instaló Hyprintosh y con qué contenido (sirve para detectar tus ediciones).
- `~/.config/hyprintosh/backups/`: copias de seguridad antes de cada cambio en `~/.config/hypr`.
- `scripts/rollback-hyprintosh.sh`: vuelve a la configuración original de Hyprland con la copia más antigua. No borra nada: lo retirado se guarda en `removed/`.

## Desinstalar

Ver `scripts/uninstall.sh` (pendiente).
