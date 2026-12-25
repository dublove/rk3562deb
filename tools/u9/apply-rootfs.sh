#!/bin/bash
# Apply the Doogee U9 userspace changes to a mounted root filesystem.
set -euo pipefail
ROOT="${1:?usage: apply-rootfs.sh ROOTFS_DIR}"
HERE="$(cd "$(dirname "$0")" && pwd)"
[ -d "${ROOT}/etc/systemd/system" ] && [ "$(readlink -f "${ROOT}")" != / ] || { echo "[-] Not a mounted rootfs: ${ROOT}"; exit 1; }

put() { install -D -o root -g root -m "$1" "${HERE}/rootfs/$2" "${ROOT}/$2"; }
put 755 usr/local/sbin/rk-accel-on
put 644 etc/systemd/system/rk-accel-on.service
put 644 etc/systemd/system/rk-ssh-hostkeys.service
put 644 etc/udev/rules.d/61-u9-accel-mount.rules
put 644 etc/wireplumber/wireplumber.conf.d/51-rk817-stereo.conf
W="${ROOT}/etc/systemd/system/multi-user.target.wants"
mkdir -p "${W}"
ln -sfn /etc/systemd/system/rk-accel-on.service "${W}/rk-accel-on.service"
ln -sfn /etc/systemd/system/rk-ssh-hostkeys.service "${W}/rk-ssh-hostkeys.service"

# The webcam bridge is written for the U10's s5k5e8. On the U9 it never becomes
# ready but keeps the front camera streaming, so do not start it by default.
rm -f "${W}/camera-isp-setup.service" \
      "${ROOT}/home/chaos/.config/systemd/user/default.target.wants/rkcam-webcam.service"

# Every copy of an image must not share one identity.
rm -f "${ROOT}"/etc/ssh/ssh_host_*
: > "${ROOT}/etc/machine-id"
ln -sfn /etc/machine-id "${ROOT}/var/lib/dbus/machine-id"
echo "[+] Doogee U9 rootfs changes applied."
