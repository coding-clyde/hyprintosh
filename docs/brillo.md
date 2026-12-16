# Brillo universal

Hyprintosh usa el primer método que funcione:

| Método | Cuándo | Requisitos |
|---|---|---|
| Panel integrado | portátiles | `brightnessctl` |
| DDC/CI | monitores externos (sobremesa) | `ddcutil`, módulo `i2c-dev`, tu usuario en el grupo `i2c` |
| Software | cualquier pantalla | ninguno: capa negra translúcida (un 15 % de brillo mínimo) |

Preparar DDC/CI en Arch/CachyOS:

    sudo pacman -S ddcutil
    echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf
    sudo modprobe i2c-dev
    sudo usermod -aG i2c $USER      # cierra sesión y vuelve a entrar
    ddcutil detect                  # debe listar tu monitor

Notas honestas:
- DDC/CI es lento (cientos de ms por orden): el valor se envía 350 ms después de dejar de mover el control.
- Algunos monitores, y casi todos los adaptadores/docks y las conexiones con KVM, no lo soportan. Entonces se usa la atenuación por software, que **no** reduce la retroiluminación (solo oscurece la imagen).
- Con DDC se cambian todos los monitores detectados a la vez; el valor mostrado es el del primero.
- Teclas de brillo: `XF86MonBrightnessUp/Down` (atajos en `hypr/hyprintosh-binds.lua`).
- Probado: los analizadores de la salida de `brightnessctl` y `ddcutil` (con ejemplos). No probado con hardware real.
