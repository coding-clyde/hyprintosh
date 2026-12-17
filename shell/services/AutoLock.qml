pragma Singleton

import QtQuick

// Bloqueo por inactividad: escribe ~/.config/hypridle/hypridle.conf y reinicia hypridle.
// El argumento $1 son los minutos (0 = sin bloqueo automático, solo lock antes de suspender).
QtObject {
    readonly property string script: `d="$HOME/.config/hypridle"; mkdir -p "$d"; m="$1"; {
  echo "general {"; echo "  lock_cmd = pidof hyprlock || hyprlock"; echo "  before_sleep_cmd = loginctl lock-session"; echo "}";
  if [ "$m" -gt 0 ] 2>/dev/null; then echo "listener {"; echo "  timeout = $((m * 60))"; echo "  on-timeout = loginctl lock-session"; echo "}"; fi
} > "$d/hypridle.conf"; pkill -x hypridle 2>/dev/null; sleep 0.2; setsid -f hypridle >/dev/null 2>&1 || true`
}
