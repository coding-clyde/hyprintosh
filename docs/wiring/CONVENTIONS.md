# Convenciones para añadir funciones a Hyprintosh (leer antes de escribir código)

Repo: /home/claude/hyprintosh, rama `liquid-glass-y-ampliaciones`. Shell en `shell/` (Quickshell/QML). NO hagas commit/push.

## Reglas
1. Crea archivos nuevos. NO edites `shell/shell.qml`, `shell/services/Settings.qml`, `shell/modules/settings/SettingsWindow.qml`, `hypr/hyprintosh-binds.lua` ni ficheros existentes salvo los que tu tarea permita. Del cableado se encarga otro: déjalo descrito en `docs/wiring/<tu-frente>.md`.
2. Estado propio: tu JSON en `~/.config/hyprintosh/<feature>.json` con `FileView` + `JsonAdapter` (ejemplo: `shell/services/Settings.qml`).
3. Lógica pura en `.js` con `.pragma library`, probada con node. Test en `tests/<feature>.test.mjs` (cárgalo con `new Function(fs.readFileSync(..).replace(".pragma library",""))`, ejemplo en tests/ o en el patrón de `shell/services/snap.js`). Ejecútalo de verdad. Debe poder fallar.
4. Nunca pongas texto de usuario dentro de `sh -c "..."`. Usa argv (`Process{command:[...]}`) o parámetros posicionales (`sh -c '... "$1"' sh VALOR`).
5. Herramientas opcionales: `command -v`, y mensaje claro si faltan. Nada falla en silencio.
6. UI en español. Componentes: `Label`, `GlassButton{text,enabled,onClicked}`, `GlassField{placeholder,text,onAccepted,onEscaped,focusInput()}`, `GlassSwitch{checked,onToggled}`, `Choice{model:[{value,text}],current,onPicked}`, `SettingsGroup`, `SettingsRow{title,subtitle; hijos = controles a la derecha}`, `PanelCard{name,place,cardWidth,exclusive}` (paneles; se abre con `Panels.toggle("nombre")`), `FloatingWindow` para ventanas, `Theme.*` (windowColor, windowBg, sidebarColor, card, text, textSecondary, accent, highlight, glassBorder, dark, animationMs). Ejemplos a copiar: `shell/services/ActivityMonitor.qml` (servicio), `shell/modules/activity/ActivityWindow.qml` (ventana), `shell/modules/settings/pages/ModesProfiles.qml` (página de Ajustes), `shell/modules/clipboard/ClipboardPanel.qml` (panel).
7. Lint: `LC_ALL=C.UTF-8 /usr/local/lib/python3.13/dist-packages/PySide6/qmllint <archivos.qml>`. Hay 2 errores preexistentes ("Singleton was not found"); no añadas más. Los avisos "Unqualified access" son ruido normal.
8. Shaders: `/usr/local/lib/python3.13/dist-packages/PySide6/qsb --qt6 -o x.frag.qsb x.frag`. Render de prueba: `xvfb-run -a -s "-screen 0 1024x768x24"` con `QT_QPA_PLATFORM=xcb QSG_RHI_BACKEND=opengl LIBGL_ALWAYS_SOFTWARE=1` y PySide6 (QQuickView, grabWindow).
9. Sé honesto: en `docs/<feature>.md` di qué probaste de verdad y qué no. No marques nada como hecho sin ejecutarlo.
10. Al acabar, escribe `docs/wiring/<frente>.md` con: líneas `import` e instancias para shell.qml, `IpcHandler` (formato: ver shell.qml, p. ej. target "snap"), entradas de página para Ajustes (`{ title: "...", file: "X.qml" }`), atajos Lua propuestos sin choque con los existentes (mira hypr/hyprintosh-binds.lua), dependencias externas. Responde con un resumen CORTO: qué funciona (probado), qué no, qué falta.
