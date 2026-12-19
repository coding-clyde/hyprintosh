# Máquina virtual para probar Hyprintosh (QEMU/KVM + virt-manager)

> Nada de esto se ha podido ejecutar desde el entorno donde se desarrolla Hyprintosh (no hay máquina virtual ni Hyprland). Son diagnósticos y pasos basados en documentación y reportes de otros usuarios. Si algo no coincide con lo que ves, pega el mensaje exacto y se ajusta.

## 1. Debian o CachyOS

| | Debian 13 «trixie» (estable) | CachyOS |
|---|---|---|
| Prioridad | Estabilidad y mantenimiento: 3 años de soporte completo (hasta agosto de 2028) y 2 de LTS (hasta junio de 2030) | Rendimiento y versiones recientes |
| Software | Versiones congeladas: seguras, pero antiguas | Rolling release: Hyprland y Quickshell al día |
| Riesgo | Hyprland y Quickshell pueden no estar en los repositorios o ir muy atrasados (compruébalo: `apt policy hyprland quickshell`) | Más cambios entre actualizaciones |
| Instalador | Netinst con KDE Plasma en un paso (tasksel) | Calamares; opción de escritorio Hyprland |

**Recomendación: CachyOS para probar Hyprintosh.** El proyecto parte de tu CachyOS con Hyprland (configuración Lua, v0.55 o posterior) y de Quickshell reciente; probarlo en otra base añade diferencias que no son del proyecto. Debian sirve como **prueba de control**: si Debian + KDE arranca bien en tu máquina virtual, el problema está en CachyOS y no en tu configuración de QEMU.

## 2. Por qué falla: causas probables, de más a menos

Los tres síntomas pueden tener un origen común. Descarta en este orden.

### A. QEMU sin KVM (software puro)
Sin KVM, QEMU emula la CPU por software y todo va decenas de veces más lento. Los tiempos de espera de systemd (por defecto, 90 s por servicio) se agotan y aparecen bucles, `emergency mode` o un arranque que «se queda» a medias. Es una hipótesis mía, no está probada en tu caso, pero es la primera que hay que descartar porque es barata de comprobar:

```bash
# En el ANFITRIÓN (tu equipo real, no en la máquina virtual)
lscpu | grep -i -E 'virtualization|model name'   # en AMD debe decir AMD-V
ls -l /dev/kvm                                    # debe existir
sudo virsh dumpxml NOMBRE_VM | head -1            # debe decir  type='kvm'  (no 'qemu')
```
Si `/dev/kvm` no existe: activa «SVM Mode» (virtualización de AMD) en la BIOS/UEFI. Si tu equipo es un Chromebook o ya es una máquina virtual, la virtualización anidada suele no estar disponible y esta vía no funcionará bien; en ese caso, una instalación real en USB o en otro equipo es más fiable.

### B. Imagen ISO dañada o memoria insuficiente
Compara el SHA256 de la ISO con el de la página de descarga (`sha256sum archivo.iso`). Con poca RAM el sistema en vivo puede quedarse sin espacio para su sistema de archivos temporal (no lo he podido confirmar para CachyOS); asigna 8 GB.

### C. Firmware y arranque
- Usa **UEFI** y chipset **Q35** (es lo que recomienda la wiki de CachyOS para virt-manager). Si arrancas en BIOS heredada, el instalador ni siquiera ofrece algunos gestores de arranque.
- Elige un firmware UEFI **sin «secboot»** en el nombre (OVMF_CODE.fd o .4m.fd): el arranque seguro rechaza cargadores sin firmar.
- En el instalador, escoge **GRUB** o **systemd-boot** y evita Limine en esta prueba: hay reportes de entradas EFI de Limine que desaparecen y llevan a `emergency mode`. Es una precaución, no un fallo confirmado en tu caso.

### D. Montajes y `/etc/fstab`
`emergency mode` significa que systemd no pudo montar algo obligatorio, y llega **antes** del entorno gráfico: SDDM y KDE no tienen nada que ver aún. La comprobación estándar es comparar `/etc/fstab` con lo que ve el sistema:

```bash
findmnt --verify        # valida fstab (dentro del sistema o del chroot)
lsblk -f                # los UUID deben coincidir con los de fstab
```
Errores típicos: cambiar el tipo de bus del disco o clonar la máquina después de instalar (los UUID del disco nuevo no coinciden), o un disco cifrado que no llega a pedir la contraseña.

### E. Gráficos: 3D, Spice y OpenGL
Es la causa más habitual de pantalla negra o de arranque que no llega a SDDM. Hay reportes de pantalla negra con `virtio` + aceleración 3D + Spice con OpenGL, resueltos con QXL o con virtio **sin** 3D; en uno de ellos, Hyprland y Sway funcionaban en el invitado con el 3D desactivado. **Empieza sin 3D** y actívalo solo cuando ya arranque.

### F. «QEMU Started Agent» y no aparece KDE
Ese mensaje es solo el **último servicio que llegó a imprimirse**; el agente casi nunca es lo que se bloquea. Lo que falla es lo siguiente en la cadena: SDDM o la sesión de Plasma (gráficos, apartado E) o un servicio que espera un dispositivo. Para saber cuál, arranca sin entorno gráfico (sección 5). Una nota de Manjaro de 2024 asocia una pantalla negra de Plasma con `simpledrm` y propone quitar el canal `org.qemu.guest_agent.0` del XML; trátalo como pista y no como solución.

### G. Red
No bloquea el arranque, pero sin la red NAT `default` activa el invitado no tiene internet. En el anfitrión: `sudo virsh net-list --all` debe mostrar `default` como activa y con autoarranque.

## 3. Preparar el anfitrión (Arch o CachyOS)

Estos son los pasos de la wiki de CachyOS (más `dnsmasq`, que usa la red NAT de libvirt):

```bash
sudo pacman -S qemu-full virt-manager swtpm dnsmasq
echo 'firewall_backend = "iptables"' | sudo tee -a /etc/libvirt/network.conf
sudo usermod -aG libvirt $USER          # cierra sesión y vuelve a entrar después
sudo systemctl enable --now libvirtd.service libvirtd.socket
sudo virsh net-autostart default
sudo virsh net-start default            # si dice que ya está activa, bien
sudo virsh net-list --all               # 'default' debe aparecer como activa
```
La wiki añade una regla de `ufw` que abre todo el tráfico de la subred de las máquinas virtuales; úsala solo si tienes `ufw` activo y no te conectas.

## 4. Crear la máquina desde cero

En virt-manager: **Editar → Preferencias → Habilitar edición XML**. Después **Archivo → Nueva máquina virtual**:

| Paso | Valor |
|---|---|
| Origen | Medio local (ISO). Si no detecta el sistema: desmarca la detección y elige «Arch Linux» para CachyOS |
| Memoria / CPU | 8192 MiB (mínimo 4096) y 4 CPU (no más de la mitad de las de tu equipo) |
| Disco | qcow2, 60 GiB o más |
| Final | Marca **«Personalizar configuración antes de instalar»** |

Antes de pulsar «Comenzar instalación»:

- **Resumen → Chipset:** Q35. **Firmware:** UEFI x86_64 sin «secboot».
- **CPU → Copiar configuración de la CPU del anfitrión** (host-passthrough).
- **Disco → bus:** VirtIO. Si falla el arranque y quieres descartar el controlador, repite con SATA.
- **NIC:** red `default` (NAT), modelo virtio.
- **Vídeo:** `Virtio` con **3D desactivado**. **Pantalla:** Spice, **OpenGL desactivado**.
- **Opciones de arranque:** el CDROM con la ISO, el primero.

### Distribución a descargar
- **CachyOS:** la ISO de escritorio de cachyos.org (descarga oficial). En el instalador: disco virtual completo, **ext4** para esta prueba (menos piezas que Btrfs), gestor de arranque **GRUB** o **systemd-boot**, y escritorio **KDE Plasma** para validar la máquina. Cuando arranque, instala Hyprland (sección 6).
- **Debian (control):** la imagen **netinst amd64** de debian.org (la serie 13, «trixie»; la 13.8 salió en noviembre de 2026). En «Selección de programas» marca **KDE Plasma** y «utilidades estándar del sistema»; el gestor de pantalla es SDDM.

Tras instalar y reiniciar, quita la ISO (virt-manager: el CDROM → *Desconectar*) o pon el disco primero en el orden de arranque; si no, vuelves al instalador.

## 5. Si cae en `emergency mode` o se queda en negro

En CachyOS la cuenta root está bloqueada, así que el propio `emergency mode` no te deja entrar a mirar. Dos caminos:

**Arranque en modo texto (aísla los gráficos).** En el menú de GRUB pulsa `e`, añade al final de la línea que empieza por `linux` el texto `systemd.unit=multi-user.target` y pulsa `F10`. Si llegas a un login de texto, el disco está bien y el problema es gráfico (apartado E). Desde ahí:
```bash
systemctl --failed                      # servicios que fallaron
systemctl status sddm                   # estado del gestor de pantalla
journalctl -b -u sddm --no-pager | tail -50
journalctl -b -p err --no-pager         # todos los errores de este arranque
```
Para volver al modo gráfico: `sudo systemctl enable --now sddm` (si no estaba) y reinicia.

**Si ni siquiera llega al login de texto (problema de disco o de fstab).** Arranca otra vez la ISO en vivo y usa la herramienta de CachyOS para entrar al sistema instalado:
```bash
sudo cachy-chroot          # detecta y monta tus particiones, y abre un chroot
cat /etc/fstab
lsblk -f
findmnt --verify
journalctl -b -1 -p err --no-pager | head -40     # solo si el diario es persistente
```
Si fstab no coincide con `lsblk -f`, corrige ahí los UUID (haz copia antes: `cp /etc/fstab /etc/fstab.bak`).

## 6. Herramientas del invitado y Hyprland

Dentro de la máquina virtual (CachyOS):
```bash
sudo pacman -S --needed qemu-guest-agent spice-vdagent mesa-utils
systemctl status qemu-guest-agent        # debe estar activo
systemctl get-default                    # debe decir graphical.target
sudo systemctl enable sddm               # solo si no estaba habilitado
```
- `spice-vdagent` (portapapeles y cambio de resolución) en KDE con SDDM puede no iniciarse solo al entrar; la wiki de Arch lo tiene como problema conocido.
- Para confirmar si el 3D es real: `glxinfo -B | grep -i renderer`. Si dice `llvmpipe` es 3D por software (lento, pero válido para probar la shell); `virgl` significa aceleración real.

Hyprland (si no lo eligió el instalador) y Quickshell:
```bash
sudo pacman -S --needed hyprland quickshell
```
**Si el cursor no se ve dentro de Hyprland** (frecuente en máquinas virtuales), desactiva el cursor por hardware en tu configuración Lua, junto a las demás opciones (sintaxis sin verificar con Hyprland):
```lua
hl.config({ cursor = { no_hardware_cursors = true } })
```

En Debian se usa `sudo apt install qemu-guest-agent spice-vdagent` y, si no hay SDDM, `sudo apt install sddm` más `sudo systemctl set-default graphical.target`.

## 7. Comprobación final (en el invitado)

| Comprobación | Orden | Esperado |
|---|---|---|
| Sin servicios fallidos | `systemctl --failed` | «0 loaded units listed» |
| Estado global | `systemctl is-system-running` | `running` (`degraded` = revisa la lista anterior) |
| fstab coherente | `findmnt --verify` | sin errores |
| Gestor de pantalla | `systemctl status sddm` | `active (running)` |
| Aparece el escritorio | reinicia sin tocar nada | login de SDDM y luego Plasma |
| Sin bloqueo en el agente | observa el arranque o `journalctl -b` | llega a SDDM |
| Proyecto | `bash scripts/install.sh --no-plugins` (avisa de atajos que falten y comprueba el arranque de la shell) | `docs/ventanas.md` y `docs/hyprland.md` |

## Fuentes
- CachyOS wiki, QEMU y VMM: https://wiki.cachyos.org/sk/virtualization/qemu_and_vmm_setup/
- Debian, versión estable: https://www.debian.org/releases
- Foro de CachyOS sobre `emergency mode` y `cachy-chroot`: https://discuss.cachyos.org/t/stuck-in-emergency-mode-message-loop-after-update/31863
