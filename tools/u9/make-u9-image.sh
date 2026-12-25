#!/bin/bash
# Turn an rk3562-debian.img (U10 release) into a Doogee U9 image, in place.
# Needs root and loop devices. Offsets match genimage.cfg.
set -euo pipefail
IMG="${1:?usage: make-u9-image.sh IMAGE KERNEL PANFROST_DTB MALI_DTB}"; KERNEL="$2"; DTB="$3"; DTB_MALI="$4"
HERE="$(cd "$(dirname "$0")" && pwd)"; M="$(mktemp -d)"
trap 'umount "${M}" 2>/dev/null || true; rmdir "${M}" 2>/dev/null || true' EXIT
part() { sfdisk -J "${IMG}" | python3 -I -c 'import json,sys; p=json.load(sys.stdin)["partitiontable"]["partitions"][int(sys.argv[1])-1]; print("offset=%d,sizelimit=%d"%(p["start"]*512,p["size"]*512))' "$1"; }
for d in "${DTB}" "${DTB_MALI}"; do
    [ "$(fdtget "$d" /vdd-gpu regulator-max-microvolt)" = 1045000 ] || { echo "[-] $d is not a U9 DTB"; exit 1; }
done
mount -t vfat -o "loop,$(part 3)" "${IMG}" "${M}"
cp "${KERNEL}" "${M}/Image"; cp "${DTB}" "${M}/rk3562.dtb"; cp "${DTB_MALI}" "${M}/rk3562-fallback.dtb"
sync; umount "${M}"
mount -t ext4 -o "loop,$(part 4)" "${IMG}" "${M}"
bash "${HERE}/apply-rootfs.sh" "${M}"
sync; umount "${M}"
echo "[+] U9 image ready: ${IMG}"
