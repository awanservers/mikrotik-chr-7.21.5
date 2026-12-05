#!/usr/bin/env bash
set -euo pipefail

CHR_BASE_IMG="${CHR_BASE_IMG:-/opt/chr/chr.img}"
DATA_DIR="${DATA_DIR:-/data}"
DISK_IMG="${DATA_DIR}/chr-disk.img"
RAM_MB="${RAM_MB:-512}"
SMP="${SMP:-1}"

# SeaBIOS — CHR 7.21.5 raw image boot via MBR (partisi Linux 0x83, bukan EFI System Partition), jadi UEFI/OVMF tidak bisa boot, harus pakai BIOS legacy
SEABIOS="${SEABIOS:-/usr/share/seabios/bios-256k.bin}"

# Guest IP di QEMU user-mode (slirp DHCP)
GUEST_IP="${GUEST_IP:-10.0.2.15}"

mkdir -p "${DATA_DIR}"

if [[ -f "${DATA_DIR}/chr-disk.qcow2" ]] && [[ ! -f "${DISK_IMG}" ]]; then
  echo "[chr] Menghapus overlay qcow2 lama..."
  rm -f "${DATA_DIR}/chr-disk.qcow2"
fi

if [[ ! -f "${DISK_IMG}" ]]; then
  echo "[chr] Menyalin image CHR ke volume data (raw)..."
  cp -f "${CHR_BASE_IMG}" "${DISK_IMG}"
fi

if [[ ! -f "${SEABIOS}" ]]; then
  echo "[chr] ERROR: SeaBIOS tidak ditemukan di ${SEABIOS}" >&2
  exit 1
fi

QEMU_ACCEL=()
if [[ -e /dev/kvm ]] && [[ -r /dev/kvm ]] && [[ -w /dev/kvm ]]; then
  echo "[chr] KVM tersedia — memakai akselerasi hardware"
  QEMU_ACCEL=(-enable-kvm -cpu host)
else
  echo "[chr] KVM tidak tersedia — memakai emulasi software (lebih lambat)"
  QEMU_ACCEL=(-accel tcg,thread=multi,tb-size=256 -cpu qemu64)
fi

HOSTFWD=(
  hostfwd=tcp::22-:22
  hostfwd=tcp::80-:80
  hostfwd=tcp::443-:443
  hostfwd=tcp::8291-:8291
  hostfwd=tcp::8728-:8728
  hostfwd=tcp::8729-:8729
  hostfwd=udp::500-:500
  hostfwd=udp::4500-:4500
  hostfwd=udp::1701-:1701
  # VPN remote access - home MikroTik (client vpn1)
  hostfwd=tcp::3168-:3168
  hostfwd=tcp::4168-:4168
  hostfwd=tcp::5168-:5168
  hostfwd=tcp::6168-:6168
  hostfwd=tcp::7168-:7168
  hostfwd=tcp::8168-:8168
  hostfwd=tcp::9168-:9168
  hostfwd=tcp::10168-:10168
  hostfwd=tcp::11168-:11168
  # VPN remote access - client clshp151S1-M (Winbox)
  hostfwd=tcp::3136-:3136
)
NETDEV_OPTS=$(IFS=,; echo "${HOSTFWD[*]}")

wait_for_guest() {
  echo "[chr] Menunggu CHR boot..."
  for _ in $(seq 1 120); do
    if (echo >/dev/tcp/127.0.0.1/8291) 2>/dev/null; then
      echo "[chr] CHR siap (Winbox port open)"
      sleep 3
      if (echo >/dev/tcp/${GUEST_IP}/8291) 2>/dev/null; then
        echo "[chr] Guest ${GUEST_IP} reachable via slirp"
        return 0
      fi
      echo "[chr] Guest belum reachable via slirp"
      return 0
    fi
    sleep 2
  done
  echo "[chr] WARNING: timeout menunggu CHR boot"
}

echo "[chr] Menjalankan RouterOS CHR (SeaBIOS)..."
echo "[chr] Disk sistem: ${DISK_IMG}"
echo "[chr] Akses: Winbox :8291 | WebFig :8080/:8443 | SSH :2222"

qemu-system-x86_64 \
  "${QEMU_ACCEL[@]}" \
  -machine q35 \
  -m "${RAM_MB}" \
  -smp "${SMP}" \
  -bios "${SEABIOS}" \
  -drive "file=${DISK_IMG},format=raw,if=virtio" \
  -netdev "user,id=net0,${NETDEV_OPTS}" \
  -device virtio-net-pci,netdev=net0 \
  -nographic \
  -serial mon:stdio \
  -monitor none \
  -no-reboot &

QEMU_PID=$!

wait_for_guest

wait "$QEMU_PID"
