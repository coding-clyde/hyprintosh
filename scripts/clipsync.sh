#!/usr/bin/env bash
# Portapapeles universal: envía lo que copias a tus dispositivos de KDE Connect.
#
#   clipsync.sh watch     vigila el portapapeles (wl-paste --watch) y sincroniza cada cambio
#   clipsync.sh handle    lee un contenido por stdin y lo sincroniza (lo invoca `watch`)
#   clipsync.sh check     lee stdin; sale con 0 si parece sensible (contraseña, clave, token, tarjeta)
#
# Evita bucles entre equipos con un hash del último contenido visto o enviado: si el mismo contenido
# vuelve (porque el otro equipo lo copió al recibirlo), no se reenvía. Como mucho hay un eco.
# Nunca se escribe el contenido en el registro, solo hashes cortos.
#
# Variables (todas opcionales):
#   CLIPSYNC_DEVICES       ids de dispositivos separados por espacios (si no, ~/.config/hyprintosh/clipsync.devices, uno por línea)
#   CLIPSYNC_METHOD        clipboard (por defecto: kdeconnect-cli --send-clipboard) | text (--share-text)
#   CLIPSYNC_FILTER        1 (por defecto) no sincroniza contenido sensible; 0 lo desactiva
#   CLIPSYNC_EXCLUDE_APPS  clases de ventana excluidas, separadas por comas o saltos de línea
#   CLIPSYNC_MAX_BYTES     tamaño máximo (por defecto 262144)
#   CLIPSYNC_COOLDOWN      segundos mínimos entre envíos (por defecto 1)
#   CLIPSYNC_PAUSED        1 = pausa: no envía nada (las copias hechas durante la pausa se descartan)
#   PAUSA DEL USUARIO      existe ${XDG_CONFIG_HOME:-~/.config}/hyprintosh/clipsync.paused = pausa (la activa/quita el panel)
#   CLIPSYNC_STATE_DIR     carpeta de estado (por defecto $XDG_RUNTIME_DIR/hyprintosh-clipsync)
#   CLIPSYNC_APP           clase de la ventana activa (solo para pruebas; si no, se pregunta a hyprctl)
#   KDECONNECT_CLI, WL_PASTE   rutas de los programas (para pruebas)
set -u
export LC_ALL=C

self="$(readlink -f "$0")"
CLI="${KDECONNECT_CLI:-kdeconnect-cli}"
WLP="${WL_PASTE:-wl-paste}"
STATE="${CLIPSYNC_STATE_DIR:-${XDG_RUNTIME_DIR:-/tmp}/hyprintosh-clipsync-$(id -u)}"
MAXB="${CLIPSYNC_MAX_BYTES:-262144}"
COOL="${CLIPSYNC_COOLDOWN:-1}"
METHOD="${CLIPSYNC_METHOD:-clipboard}"
FILTER="${CLIPSYNC_FILTER:-1}"

log() { printf '%s %s\n' "$(date +%s)" "$*" >>"$STATE/log" 2>/dev/null; }

# ── Detección de contenido sensible (mismos patrones que shell/services/continuity.js) ──
is_sensitive() {  # $1 = archivo
  local f="$1"
  grep -Eq -e '-----BEGIN [A-Z ]*PRIVATE KEY-----' \
           -e '(^|[^A-Za-z0-9])(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}' \
           -e 'github_pat_[A-Za-z0-9_]{20,}' \
           -e '(^|[^A-Za-z0-9])sk-[A-Za-z0-9_-]{20,}' \
           -e 'xox[abprs]-[A-Za-z0-9-]{10,}' \
           -e 'AKIA[0-9A-Z]{16}' \
           -e 'eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{5,}' "$f" && return 0
  grep -Eiq -e '(password|passwd|contrase[^[:space:]]{1,4}a|pwd|secret|token|api[_-]?key|apikey)[ 	]*[:=][ 	]*[^ 	]{4,}' "$f" && return 0
  awk '
    function luhn(d,   i, n, sum, alt) {
      sum = 0; alt = 0
      for (i = length(d); i >= 1; i--) { n = substr(d, i, 1) + 0; if (alt) { n *= 2; if (n > 9) n -= 9 } sum += n; alt = !alt }
      return sum % 10 == 0
    }
    function isdig(c) { return c ~ /^[0-9]$/ }
    function card(s,   i, j, c, nd, ds, k, prev) {
      for (i = 1; i <= length(s); i++) {
        if (!isdig(substr(s, i, 1))) continue
        if (i > 1 && isdig(substr(s, i - 1, 1))) continue
        ds = ""; nd = 0; j = i
        while (j <= length(s)) {
          c = substr(s, j, 1)
          if (isdig(c)) {
            ds = ds c; nd++
            if (nd >= 13 && nd <= 19 && !isdig(substr(s, j + 1, 1)) && luhn(ds)) return 1
            j++
          } else if ((c == " " || c == "-") && nd > 0 && isdig(substr(s, j + 1, 1))) { j++ }
          else break
        }
      }
      return 0
    }
    { all = all (NR > 1 ? "\n" : "") $0; last = $0 }
    END {
      if (card(all)) exit 0
      if (NR != 1) exit 1
      t = last; n = length(t)
      if (n < 8 || n > 64) exit 1
      if (t ~ /[ \t\r]/) exit 1
      if (t ~ /^(https?:\/\/|\/|~|\.\/)/) exit 1
      if (t ~ /^[^@ ]+@[^@ ]+\.[A-Za-z][A-Za-z]+$/) exit 1
      if (split(t, u, "-") == 5 && length(u[1]) == 8 && length(u[2]) == 4 && length(u[3]) == 4 && length(u[4]) == 4 && length(u[5]) == 12 && t ~ /^[0-9a-fA-F-]+$/) exit 1
      c = 0
      if (t ~ /[a-z]/) c++
      if (t ~ /[A-Z]/) c++
      if (t ~ /[0-9]/) c++
      if (t ~ /[^A-Za-z0-9]/) c++
      exit (c >= 3 ? 0 : 1)
    }' "$f" && return 0
  return 1
}

active_app() {
  if [ -n "${CLIPSYNC_APP+x}" ]; then printf '%s' "$CLIPSYNC_APP"; return; fi
  command -v hyprctl >/dev/null 2>&1 || return 0
  hyprctl activewindow 2>/dev/null | awk -F': ' '/^[ \t]*class:/ { print $2; exit }'
}

app_excluded() {  # $1 = clase
  [ -n "$1" ] || return 1
  local want have
  want="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
  while IFS= read -r have; do
    have="$(printf '%s' "$have" | tr '[:upper:]' '[:lower:]' | sed 's/^[ \t]*//; s/[ \t]*$//')"
    [ -n "$have" ] && [ "$have" = "$want" ] && return 0
  done <<EOF2
$(printf '%s' "${CLIPSYNC_EXCLUDE_APPS:-}" | tr ',' '\n')
EOF2
  return 1
}

devices() {
  if [ -n "${CLIPSYNC_DEVICES:-}" ]; then printf '%s\n' $CLIPSYNC_DEVICES; return; fi
  local f="${XDG_CONFIG_HOME:-$HOME/.config}/hyprintosh/clipsync.devices"
  [ -r "$f" ] && grep -E '^[A-Za-z0-9_]{4,64}$' "$f"
}

# Pausa: variable CLIPSYNC_PAUSED=1 o fichero de pausa del usuario. Nada se envía ni se anota como visto.
paused() {
  [ "${CLIPSYNC_PAUSED:-0}" = "1" ] && return 0
  [ -e "${XDG_CONFIG_HOME:-$HOME/.config}/hyprintosh/clipsync.paused" ]
}

handle() {
  mkdir -p "$STATE" 2>/dev/null && chmod 700 "$STATE" 2>/dev/null
  if paused; then log "skip paused"; cat >/dev/null; exit 0; fi
  local tmp; tmp="$(mktemp "$STATE/in.XXXXXX")" || exit 1
  trap 'rm -f "$tmp"' EXIT
  head -c "$((MAXB + 1))" >"$tmp"
  local size; size="$(wc -c <"$tmp")"
  [ "$size" -gt 0 ] || exit 0
  if [ "$size" -gt "$MAXB" ]; then log "skip big"; exit 0; fi
  if [ "$(tr -d '\0' <"$tmp" | wc -c)" -ne "$size" ]; then log "skip binary"; exit 0; fi

  exec 9>"$STATE/lock"
  command -v flock >/dev/null 2>&1 && flock 9

  local h; h="$(sha256sum <"$tmp" | cut -c1-64)"
  local last=""; [ -r "$STATE/last" ] && last="$(cat "$STATE/last")"
  if [ "$h" = "$last" ]; then log "dup ${h:0:8}"; exit 0; fi
  printf '%s' "$h" >"$STATE/last"           # se anota antes de decidir: un eco no se evalúa dos veces

  local app; app="$(active_app)"
  if app_excluded "$app"; then log "skip app ${h:0:8}"; exit 0; fi
  if [ "$FILTER" != "0" ] && is_sensitive "$tmp"; then log "skip sensitive ${h:0:8}"; exit 0; fi

  local now lastsend=0; now="$(date +%s)"
  [ -r "$STATE/lastsend" ] && lastsend="$(cat "$STATE/lastsend")"
  if [ $((now - lastsend)) -lt "$COOL" ] 2>/dev/null; then log "skip cooldown ${h:0:8}"; exit 0; fi

  local sent=0 id
  while IFS= read -r id; do
    [ -n "$id" ] || continue
    if [ "$METHOD" = "text" ]; then
      "$CLI" -d "$id" "--share-text=$(cat "$tmp")" >/dev/null 2>&1 && sent=$((sent + 1))
    else
      "$CLI" -d "$id" --send-clipboard >/dev/null 2>&1 && sent=$((sent + 1))
    fi
  done <<EOF3
$(devices)
EOF3
  printf '%s' "$now" >"$STATE/lastsend"
  log "sent ${h:0:8} to=$sent"
}

case "${1:-}" in
  watch)  command -v "$WLP" >/dev/null 2>&1 || { echo "Falta wl-clipboard (wl-paste)" >&2; exit 1; }
          command -v "$CLI" >/dev/null 2>&1 || { echo "Falta kdeconnect-cli (paquete kdeconnect)" >&2; exit 1; }
          exec "$WLP" --type text --watch "$self" handle ;;
  handle) handle ;;
  check)  t="$(mktemp)"; trap 'rm -f "$t"' EXIT; cat >"$t"; is_sensitive "$t" ;;
  *)      sed -n '2,23p' "$self" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
