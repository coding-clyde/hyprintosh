# Fuente

Hyprintosh usa SF Pro si está instalada y, si no, Inter (abierta). SF Pro no se incluye en el repositorio porque Apple no permite redistribuirla.

Para usarla, descárgala tú desde developer.apple.com/fonts y copia los `.otf` o `.ttf` a:

    mkdir -p ~/.local/share/fonts && cp *.otf ~/.local/share/fonts/ && fc-cache -f
    fc-match "SF Pro Display"

El nombre de la fuente se cambia en `~/.config/hyprintosh/settings.json` (`fontFamily`).
