#!/bin/bash
# Build the system package. With a signing key, also stage a channel release.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
version=${1:?version required}
out=${2:?output directory required}
track=${3:-}
key=${4:-}
[[ $version =~ ^[0-9]+(\.[0-9]+){1,3}$ ]] || exit 2
if [[ -n $track || -n $key ]]; then
    [[ ( $track == pilot || $track == stable ) && -f $key ]] || exit 2
    out="$out/releases/elitelinux/$track"
fi
mkdir -p "$out"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

source="$root/config/includes.chroot"
dest="$stage/package"
mkdir -p "$dest/DEBIAN"
files=(
    etc/xdg/mimeapps.list
    usr/lib/elite/elite-desktop-shortcuts
    usr/lib/elite/elite-linux-update usr/lib/elite/elite-linux-diagnostics
    usr/lib/elite/elite-update usr/lib/elite/elite-update-start usr/lib/elite/elite-apps-refresh
    usr/lib/elite/elite-nouveau-load
    usr/lib/elite/elite-anydesk-password
    etc/systemd/system/elite-anydesk-password.service etc/systemd/system/elite-anydesk-password.timer
    usr/share/applications/elite-update.desktop
    usr/share/polkit-1/rules.d/49-elitelinux-update.rules
    etc/systemd/journald.conf.d/50-elite.conf
    etc/modprobe.d/60-elite-nouveau.conf etc/initramfs-tools/hooks/elite-nouveau
    usr/lib/elite/elite-network-health usr/lib/elite/elite-software-dispatch usr/lib/elite/elite-software-control usr/lib/elite/elite-software-enroll
    usr/lib/elite/elite-poweroff
    usr/lib/elite/elite-sound usr/share/applications/elite-sound.desktop
    usr/lib/elite/elite-datetime usr/share/applications/elite-datetime.desktop
    usr/lib/elite/elite-tray usr/share/applications/elite-display.desktop etc/xdg/autostart/elite-tray.desktop
    usr/lib/elite/elite-power-mode
    usr/lib/systemd/zram-generator.conf.d/50-elite.conf usr/lib/systemd/system/earlyoom.service.d/50-elite.conf
    usr/lib/systemd/system/apt-daily.timer.d/50-elite.conf usr/lib/systemd/system/apt-daily-upgrade.timer.d/50-elite.conf
    usr/lib/systemd/system/apt-daily.service.d/50-elite.conf usr/lib/systemd/system/apt-daily-upgrade.service.d/50-elite.conf
    usr/lib/elite/elite-autostart-delay usr/lib/elite/eliterec-autostart etc/xdg/autostart/flameshot.desktop
    etc/xdg/autostart/elite-desktop-shortcuts.desktop
    usr/share/elite/Памятка_обучение_Офис.pdf
    usr/lib/elite/elite-audio-extract usr/share/applications/elite-audio-extract.desktop
    usr/share/polkit-1/rules.d/49-elitelinux-datetime.rules
    usr/lib/elite/elite-printer-menu usr/lib/elite/elite-printer-queue
    usr/lib/elite/elite-cleanup usr/lib/elite/elite-cleanup-menu usr/lib/elite/elite-cleanup-authorize
    usr/share/applications/elite-cleanup.desktop usr/share/applications/elite-printer-menu.desktop
    usr/share/polkit-1/actions/ru.elite.desktop-tools.policy
    etc/dbus-1/system.d/elite-ondemand-discovery.conf
    etc/X11/Xsession.d/90elite-disable-bell etc/X11/xorg.conf.d/40-elite-touchpad.conf etc/X11/xorg.conf.d/41-elite-keyboard.conf
    etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml
    etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-notifyd.xml
    etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml
    etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml
)
for file in "${files[@]}"; do
    mode=0644
    case "$file" in usr/lib/elite/*|etc/initramfs-tools/hooks/*) mode=0755 ;; esac
    install -Dm "$mode" "$source/$file" "$dest/$file"
done
for unit in "$root"/packaging/systemd/elitelinux-{update,diagnostics,network,apps-refresh}.{timer,service}; do
    install -Dm644 "$unit" "$dest/usr/lib/systemd/system/${unit##*/}"
done
# Provision the installed system once. Later packages preserve the local track and key.
if [[ -n ${ELITELINUX_UPDATE_PUBLIC_KEY:-} ]]; then
    factory_track=${ELITELINUX_UPDATE_TRACK:-stable}
    [[ $factory_track == stable || $factory_track == pilot ]] || exit 2
    factory="$dest/usr/share/elitelinux/update"
    mkdir -p "$factory"
    openssl pkey -pubin -in "$ELITELINUX_UPDATE_PUBLIC_KEY" -pubout -out "$factory/update-public.pem"
    printf '{"inherit_elitesip":true,"track":"%s"}\n' "$factory_track" > "$factory/update.json"
fi
install -Dm644 "$root/packaging/ssh/elite-deploy.conf" "$dest/usr/share/elitelinux/ssh/elite-deploy.conf"
for unit in elitelinux-deploy.service elitelinux-power-mode.service; do
    install -Dm644 "$root/packaging/systemd/$unit" "$dest/usr/lib/systemd/system/$unit"
done
printf 'EliteLinux %s\n' "$version" > "$dest/etc/elite-release"
cat > "$dest/DEBIAN/control" <<CONTROL
Package: elitelinux-config
Version: $version
Architecture: all
Maintainer: EliteLinux
Depends: ca-certificates, curl, openssl, python3, systemd-timesyncd | time-daemon, cups, cups-ipp-utils, gdebi, xarchiver, unzip, zip, xdg-utils, python3-cups, gvfs-backends, avahi-daemon, libnss-mdns, samba-common, printer-driver-all-enforce, pkexec, yad, alsa-utils, pavucontrol, pulseaudio-utils, python3-gi, gir1.2-gtk-3.0, libnotify-bin, x11-xserver-utils
Replaces: xfce4-settings, lxqt-branding-debian
Description: EliteLinux system settings, diagnostics and update client
CONTROL
# Preserve changes an administrator made to the desktop and discovery policies.
printf '/%s\n' "${files[@]}" | sed -n '/^\/etc\//p' > "$dest/DEBIAN/conffiles"
cat > "$dest/DEBIAN/postinst" <<'POSTINST'
#!/bin/sh
set -e
if [ "$1" = configure ]; then
    factory=/usr/share/elitelinux/update
    if [ -f "$factory/update-public.pem" ] && [ -f "$factory/update.json" ]; then
        install -d -m 0755 /etc/elite
        for file in update-public.pem update.json; do
            [ -e "/etc/elite/$file" ] || install -m 0644 "$factory/$file" "/etc/elite/$file"
        done
    fi
    systemctl enable elitelinux-update.timer elitelinux-diagnostics.timer elitelinux-network.timer elitelinux-apps-refresh.timer elitelinux-power-mode.service
    if [ -s /etc/elite/anydesk-password ]; then
        # Remove the old multi-user.target dependency from upgraded systems.
        systemctl disable elite-anydesk-password.service
        systemctl enable elite-anydesk-password.timer
    fi
    # preload убран в 1.0.7: на 3–4 ГБ ОЗУ мешал входу, читая диск
    systemctl disable preload.service 2>/dev/null || true
    [ ! -d /run/systemd/system ] || systemctl stop preload.service 2>/dev/null || true
    # новая версия пакета — заново проверить, все ли системные пакеты на месте
    # (elite-apps-refresh доставит недостающие, когда будет сеть)
    rm -f /var/lib/elitelinux-update/sync-done
    # AnyDesk без службы показывает ID 0 и не подключается к серверам
    if [ -e /lib/systemd/system/anydesk.service ] || [ -e /usr/lib/systemd/system/anydesk.service ]; then
        systemctl enable anydesk.service
        [ ! -d /run/systemd/system ] || systemctl start anydesk.service || true
    fi
    if command -v update-initramfs >/dev/null 2>&1; then
        for image in /boot/initrd.img-6.12.118+deb13-*; do
            [ -f "$image" ] || continue
            update-initramfs -u -k "${image#/boot/initrd.img-}"
        done
    fi
    if [ -d /run/systemd/system ]; then
        systemctl daemon-reload
        systemctl start elitelinux-update.timer elitelinux-diagnostics.timer elitelinux-network.timer elitelinux-apps-refresh.timer elitelinux-power-mode.service
        if [ -s /etc/elite/anydesk-password ]; then
            systemctl start elite-anydesk-password.timer
        fi
    fi
fi
POSTINST
chmod 0755 "$dest/DEBIAN/postinst"
name="elitelinux-config_${version}_all.deb"
dpkg-deb --root-owner-group --build "$dest" "$out/$name"
if [[ -n $track ]]; then
    python3 - "$out/$name" "$version" "$track" "$stage/payload" <<'PY'
import hashlib, json, pathlib, sys
package, version, track, output = sys.argv[1:]
data = pathlib.Path(package).read_bytes()
pathlib.Path(output).write_text(json.dumps({
    "format": 1, "product": "elitelinux", "track": track,
    "version": version, "size": len(data), "sha256": hashlib.sha256(data).hexdigest(),
}, separators=(",", ":")))
PY
    openssl pkeyutl -sign -inkey "$key" -rawin -in "$stage/payload" -out "$stage/signature"
    python3 - "$stage" "$out/current.json" <<'PY'
import base64, json, pathlib, sys
stage, output = map(pathlib.Path, sys.argv[1:])
output.write_text(json.dumps({
    name: base64.b64encode((stage / name).read_bytes()).decode()
    for name in ("payload", "signature")
}) + "\n")
PY
fi
