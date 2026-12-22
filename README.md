# Hyprintosh

Shell de escritorio inspirada en macOS para Hyprland, hecha con Quickshell y QML. Pensada para CachyOS/Arch.

## Instalación

Requisitos: Hyprland 0.55 o superior con configuración en Lua (`~/.config/hypr/hyprland.lua`), y `pacman`.

```bash
git clone https://github.com/coding-clyde/hyprintosh.git ~/hyprintosh
cd ~/hyprintosh
scripts/install.sh
```

El instalador:

- instala los paquetes oficiales que falten (con `pacman --needed`; los que ya están no se tocan);
- avisa de los paquetes del AUR si no tienes `paru` o `yay`;
- si no tienes `~/.config/hypr/hyprland.lua`, crea una base mínima; si ya lo tienes, no la sustituye;
- instala desde el AUR el tema de iconos `whitesur-icon-theme` y el cursor `whitesur-cursor-theme-git` (con `paru` o `yay`); si ya tienes la variante `-git` del icono, no instala la estable porque entran en conflicto;
- aplica el icono y el cursor WhiteSur (gsettings, `~/.icons/default` y `XCURSOR_THEME` para Hyprland) sin tocar el modo oscuro;
- enlaza la shell, configura kitty y el tema, y copia la configuración de Hyprland;
- instala `fish` y `fastfetch`, pone fish como shell de inicio (te pedirá la contraseña) con un prompt propio, y muestra un fetch como el de un Mac.
- instala Darling (`darling-bin` del AUR) para probar apps de macOS. Si no lo quieres, usa `scripts/install.sh --no-darling`. Darling es experimental: las apps de línea de comandos funcionan mejor que las gráficas.

Después, cierra sesión y entra en Hyprland. Hyprland arranca la shell con `hyprintosh.service`.

Para ver qué faltaría sin instalar nada: `scripts/install.sh --check`.

Scripts principales: `install.sh` (lo hace todo: paquetes, configuración, tema, plugins, recarga Hyprland, reinicia la shell y comprueba que arranca; repetible), `update.sh` (actualiza sin perder ajustes), `uninstall.sh` (retira la shell y sus enlaces; no borra paquetes ni la carpeta de configuración).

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

## Apps de Hyprintosh

Finder, Notas, Galería, Visor, Ajustes y Monitor de actividad tienen lanzador (`desktop/*.desktop`), así que salen en Launchpad y en Spotlight.

```bash
scripts/hyprintosh-apps.sh list              # cuáles están instaladas
scripts/hyprintosh-apps.sh remove notes      # quita una (su lanzador se guarda en backups/apps)
scripts/hyprintosh-apps.sh install notes     # vuelve a ponerla
```

Las que quites no vuelven a aparecer con `update.sh` ni con el instalador. Si borras un lanzador a mano, también cuenta como quitado.

## Desinstalar Hyprintosh

```bash
scripts/uninstall.sh          # muestra qué retiraría
scripts/uninstall.sh --yes    # lo retira
```

Mueve (no borra) el servicio, la integración con Hyprland, los lanzadores, el enlace de la shell y la línea de kitty, y vuelve a arrancar Noctalia. Se quedan tus ajustes, notas y copias en `~/.config/hyprintosh`, y los paquetes instalados.
