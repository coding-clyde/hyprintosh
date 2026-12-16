# Hyprintosh: plan por fases

Cada fase se prueba en tu equipo antes de pasar a la siguiente.

| Fase | Contenido | Se da por buena cuando |
|---|---|---|
| 0 | Inspección del sistema (`scripts/inspect.sh`) y documento de todos tus atajos | Sabemos versiones, configuración y dependencias |
| 1 | Arquitectura, arranque, registro y ajustes persistentes | La shell arranca a mano en la máquina virtual |
| 2 | Tema y componentes Liquid Glass, claro y oscuro | El cambio de tema se aplica en vivo |
| 3 | Barra de menús | Reloj, red, audio y batería muestran datos reales |
| 4 | Dock | Lanza, enfoca y reordena aplicaciones |
| 5 | Spotlight | Busca aplicaciones y archivos reales |
| 6 | Centro de control (sin No molestar hasta la fase 10) | Cada control cambia el sistema |
| 7 | Ajustes del sistema | Los cambios sobreviven a un reinicio |
| 8 | Ventanas: atajos, monocle y botones | `SUPER+D`, `SUPER+F` y los botones funcionan |
| 9 | Escritorio con iconos y fondo de pantalla | Opera sobre tu carpeta de Escritorio |
| 10 | Notificaciones, Launchpad y utilidades | Cubre todo lo que daba Noctalia, incluido el bloqueo |
| 11 | Pulido, arranque automático y atajos, con copia de seguridad y vuelta atrás | Arranca sola con la sesión |

## Límites conocidos

- **Menús globales:** muchas aplicaciones Wayland no exportan sus menús. En esos casos habrá un menú genérico de ventana.
- **Botones de ventana:** Hyprland no dibuja barras de título. Hará falta un plugin (candidato: `hyprbars`), que puede romperse al actualizar Hyprland.
- **Monocle:** se probará con el modo maximizado de Hyprland, que no es pantalla completa real.
- **Notificaciones:** sin Noctalia, Hyprintosh tendrá que ser el servidor de notificaciones.

## Estado de las fases

Todas las fases tienen código publicado. Ninguna se ha ejecutado en un Hyprland real durante el desarrollo: solo hay comprobaciones de sintaxis (`qmllint`), pruebas de lógica con node/bash y simulaciones. Los fallos que aparezcan en tu máquina se corrigen en cada fase.

| Fase | Estado |
|---|---|
| 0–9 | Publicadas; fallos corregidos tras tus pruebas (fuente, `font.family`, márgenes) |
| 10 | Publicada: notificaciones (con No molestar e historial), Launchpad, sesión, portapapeles, capturas, calendario, Mission Control, Alt+Tab, multimedia |
| 11 | Publicada: `switch-to-hyprintosh.sh`, `rollback-hyprintosh.sh`, `hyprintosh-msg`, servicio con reinicio; probados en HOME de prueba |

## Ampliaciones (fuera de las fases originales)

Ver `docs/ampliaciones.md`.
