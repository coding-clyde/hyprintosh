#!/usr/bin/env bash
# Actualiza Hyprintosh con un solo comando, sin perder ajustes, notas, Dock, fondos ni apps desinstaladas.
#   scripts/update.sh           actualiza si hay novedades
#   scripts/update.sh --check   solo muestra qué cambiaría
# No hace reset --hard ni borra nada. Si tienes cambios locales en el repo o el historial
# ha divergido, se detiene y lo explica.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
check_only=0
[[ "${1:-}" == "--check" ]] && check_only=1
cd "$repo"

say() { printf '\033[1m==>\033[0m %s\n' "$*"; }
die() { printf 'No actualizo: %s\n' "$*" >&2; exit 1; }

git rev-parse --git-dir >/dev/null 2>&1 || die "$repo no es un repositorio git."

if [[ -n "$(git status --porcelain --untracked-files=no)" ]]; then
  git status --short --untracked-files=no
  die "hay cambios locales en el repo (listados arriba). Guárdalos con git stash o confírmalos y vuelve a ejecutar."
fi

before="$(git rev-parse HEAD)"
say "Buscando novedades (git pull --ff-only)"
git fetch -q origin || die "no pude conectar con origin."
remote="$(git rev-parse '@{u}' 2>/dev/null)" || die "la rama actual no tiene rama remota configurada."
if [[ "$before" == "$remote" ]]; then
  echo "Ya tienes la última versión ($(git rev-parse --short HEAD)). No he tocado nada."
  exit 0
fi
if ! git merge-base --is-ancestor "$before" "$remote"; then
  die "tu historial ha divergido del remoto. Revisa con: git log --oneline --graph HEAD $remote"
fi

if (( check_only )); then
  say "Se actualizaría de $(git rev-parse --short "$before") a $(git rev-parse --short "$remote"):"
  git log --oneline "$before..$remote"
  git diff --stat "$before" "$remote" | tail -n 1
  exit 0
fi

git pull -q --ff-only || die "git pull --ff-only no pudo avanzar. No he cambiado nada."
after="$(git rev-parse HEAD)"
changed="$(git diff --name-only "$before" "$after")"
say "Actualizado a $(git rev-parse --short HEAD)"

# Instalador nuevo, en modo actualización (sin tema). Solo instala lo que falte.
say "Instalando dependencias que falten y actualizando la configuración"
"$repo/scripts/hyprintosh-install.sh" --update

# Reinicio de la shell: una sola instancia.
restart_shell() {
  if systemctl --user cat hyprintosh.service >/dev/null 2>&1; then
    systemctl --user restart hyprintosh.service
  else
    pkill -f "qs -c hyprintosh" 2>/dev/null || true
    sleep 1
    setsid -f qs -c hyprintosh >/dev/null 2>&1 || true
  fi
}

if grep -q '^hypr/' <<<"$changed" && command -v hyprctl >/dev/null && hyprctl version >/dev/null 2>&1; then
  say "Recargando Hyprland"
  hyprctl reload >/dev/null || true
fi

say "Reiniciando la shell"
restart_shell
sleep 4

if pgrep -f "qs -c hyprintosh" >/dev/null && ! systemctl --user is-failed --quiet hyprintosh.service 2>/dev/null; then
  echo "La shell ha arrancado. Versión: $(git rev-parse --short HEAD) (antes: $(git rev-parse --short "$before"))."
else
  echo "La shell NO ha arrancado. Último registro:"
  journalctl --user -u hyprintosh.service -n 20 --no-pager 2>/dev/null || echo "(sin registro de systemd; prueba: qs -c hyprintosh)"
  cat <<MSG

Para volver a la versión anterior:
  git -C "$repo" checkout -q $before
  "$repo/scripts/hyprintosh-install.sh" --update
  systemctl --user restart hyprintosh.service
Luego vuelve a main con: git -C "$repo" checkout -q main
MSG
  exit 1
fi
