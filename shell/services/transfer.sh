#!/bin/sh
# Copia o mueve archivos a una carpeta sin pisar ni mezclar nada: si el nombre ya existe,
# el nuevo se llama «nombre copia», «nombre copia 2»… (como Finder al conservar ambos).
# Uso: transfer.sh copy|move <carpeta> <origen>...
mode=$1
dir=$2
shift 2
[ -d "$dir" ] || exit 1
status=0
real_dir=$(realpath -- "$dir")

for src in "$@"; do
    name=$(basename -- "$src")
    # Mover algo a la carpeta donde ya está no hace nada.
    [ "$mode" = move ] && [ "$(realpath -- "$(dirname -- "$src")")" = "$real_dir" ] && continue
    # Una carpeta no cabe dentro de sí misma (cp dejaría una copia a medias).
    if [ -d "$src" ] && [ ! -L "$src" ]; then
        case "$real_dir/" in
            "$(realpath -- "$src")"/*) status=1; continue ;;
        esac
    fi
    target=$dir/$name
    if [ -e "$target" ] || [ -L "$target" ]; then
        stem=$name
        ext=
        if [ ! -d "$src" ]; then
            case $name in ?*.*) stem=${name%.*}; ext=.${name##*.} ;; esac
        fi
        target="$dir/$stem copia$ext"
        n=2
        while [ -e "$target" ] || [ -L "$target" ]; do
            target="$dir/$stem copia $n$ext"
            n=$((n + 1))
        done
    fi
    if [ "$mode" = move ]; then
        mv -n -T -- "$src" "$target" || status=1
    else
        cp -a -T -- "$src" "$target" || status=1
    fi
done

[ "$status" = 0 ] || notify-send "Finder" "No se pudieron copiar o mover todos los elementos" 2>/dev/null
exit "$status"
