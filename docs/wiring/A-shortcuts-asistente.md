# Frente A: Shortcuts y Asistente (cableado)

Estado: archivos nuevos escritos; ningún QML ejecutado (sin Quickshell). No hay commit.

## Archivos nuevos
- `shell/services/actions.js`, `Actions.qml`
- `shell/services/automations.js`, `Automations.qml`
- `shell/services/assistant.js`, `Assistant.qml`
- `shell/modules/settings/pages/AutomationsPage.qml`, `AssistantPage.qml`
- `shell/modules/assistant/AssistantPanel.qml`
- `tests/actions.test.mjs`, `tests/automations.test.mjs`, `tests/assistant.test.mjs`
- `docs/shortcuts.md`, `docs/asistente.md`

Ejecutar pruebas: `node --test tests/actions.test.mjs tests/automations.test.mjs tests/assistant.test.mjs` (90 pruebas en total: 19 de actions, 18 de automations, 53 del asistente).

## Cableado pendiente (shell.qml y otros, no tocados)
1. **Instanciar los singletons al arrancar.** Si no, las automatizaciones no disparan hasta que alguien abre Ajustes:
   ```qml
   Component.onCompleted: { Automations.loaded; Assistant.history; }
   ```
2. **IpcHandler** (formato de shell.qml):
   ```qml
   IpcHandler {
       target: "assistant"
       function toggle(): void { Panels.toggle("assistant"); }
       function ask(text: string): void { Assistant.ask(text); }
   }
   IpcHandler {
       target: "automation"
       function run(name: string): void { const a = Automations.byName(name); if (a) Automations.runNow(a.id); }
   }
   ```
3. **Panel**: `AssistantPanel` es un PanelCard. Instanciarlo como los demás: `Variants { model: Quickshell.screens; AssistantPanel {} }`.
4. **Ajustes** (SettingsWindow.qml, no tocado): añadir
   - `{ title: "Automatizaciones", file: "AutomationsPage.qml" }`
   - `{ title: "Asistente", file: "AssistantPage.qml" }`
5. **Atajo Lua propuesto** (hypr/hyprintosh-binds.lua, no tocado): `SUPER + ALT + A` → `qs -c hyprintosh ipc call panel toggle assistant`. Revisado: en el archivo de binds no hay `SUPER+ALT+A`. Ninguno para automatizaciones.
6. **Dependencias externas** (todas comprobadas con `command -v` antes de usarse, salvo nmcli/hyprctl en los sondeos):
   - `wpctl` (wireplumber), `brightnessctl`, `notify-send` (libnotify), `xdg-open` (xdg-utils), `gtk-launch` (gtk3), `powerprofilesctl` (power-profiles-daemon)
   - `nmcli` (networkmanager), `hyprctl` (hyprland), `curl` (búsqueda web), `kitty` (instalar paquetes), `systemctl`
   - `qs` (quickshell, para bloquear)
7. **Ficheros de usuario**: `~/.config/hyprintosh/automations.json` y `~/.config/hyprintosh/assistant.json`.

## Puntos para revisar antes de integrar
- Automatización con `command` + `shell: true`: se ejecuta sin confirmación al dispararse.
- La página de automatizaciones usa `import "../../../services/actions.js"` (import relativo de js): confirmar en el build real.
- Riesgos de datos: la búsqueda web envía la consulta a DuckDuckGo (sólo cuando el usuario la pide).
