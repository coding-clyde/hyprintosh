#!/bin/sh
# Pruebas de shell/services/transfer.sh: sh tests/transfer.test.sh
t=$(mktemp -d)
script=$(cd "$(dirname "$0")/../shell/services" && pwd)/transfer.sh
fail=0
check() { if eval "$2"; then :; else echo "FALLA: $1"; fail=1; fi; }

mkdir -p "$t/a/carpeta" "$t/b/carpeta"
echo nuevo > "$t/a/x.txt"; echo viejo > "$t/b/x.txt"
echo 1 > "$t/a/carpeta/uno"; echo 2 > "$t/b/carpeta/dos"

sh "$script" copy "$t/b" "$t/a/x.txt" "$t/a/carpeta"
check "no pisa el archivo" '[ "$(cat "$t/b/x.txt")" = viejo ] && [ "$(cat "$t/b/x copia.txt")" = nuevo ]'
check "no mezcla carpetas" '[ ! -e "$t/b/carpeta/uno" ] && [ -e "$t/b/carpeta copia/uno" ]'
sh "$script" copy "$t/a" "$t/a/x.txt"
sh "$script" copy "$t/a" "$t/a/x.txt"
check "duplicar en la misma carpeta" '[ -e "$t/a/x copia.txt" ] && [ -e "$t/a/x copia 2.txt" ]'
sh "$script" move "$t/a" "$t/a/x.txt"
check "mover al mismo sitio no renombra" '[ -e "$t/a/x.txt" ] && [ ! -e "$t/a/x copia 3.txt" ]'
sh "$script" copy "$t/a/carpeta" "$t/a/carpeta" 2>/dev/null
check "carpeta dentro de sí misma" '[ "$(ls "$t/a/carpeta")" = uno ]'
sh "$script" move "$t/b" "$t/a/x.txt"
check "mover con nombre repetido" '[ ! -e "$t/a/x.txt" ] && [ -e "$t/b/x copia 2.txt" ]'

rm -rf -- "$t"
[ "$fail" = 0 ] && echo "transfer.sh: ok"
exit "$fail"
