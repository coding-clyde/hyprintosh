#!/usr/bin/env bash
# Mide la CPU y la memoria de la shell durante unos segundos, para comparar antes y después de un cambio.
#   scripts/perf-measure.sh [segundos]     por defecto 15
# Mueve el ratón sobre el Dock mientras corre para medir la ampliación.
set -euo pipefail
secs="${1:-15}"
pid="$(pgrep -f 'qs -c hyprintosh' | head -n1 || true)"
[[ -n "$pid" ]] || { echo "La shell no está en marcha (qs -c hyprintosh)."; exit 1; }
echo "Midiendo PID $pid durante ${secs}s (mueve el ratón sobre el Dock)…"
samples=()
for ((i = 0; i < secs; i++)); do
  samples+=("$(ps -o %cpu= -p "$pid" | tr -d ' ')")
  sleep 1
done
rss="$(ps -o rss= -p "$pid" | tr -d ' ')"
printf '%s\n' "${samples[@]}" | awk -v rss="$rss" '{ s += $1; if ($1 > m) m = $1; n++ }
  END { printf "CPU media: %.1f %%  pico: %.1f %%  memoria: %.0f MB\n", s/n, m, rss/1024 }'
