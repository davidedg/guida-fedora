#!/usr/bin/env bash
# Sezione 14: virt-manager + QEMU/KVM come sostituto di VMware Workstation.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

REAL_USER="${SUDO_USER:-$USER}"

dnf install -y @virtualization
# Fedora usa i demoni libvirt modulari attivati da socket (preset: virtqemud, virtnetworkd,
# virtstoraged, virtproxyd...). NON abilitare libvirtd: il suo socket coincide con quello di
# virtproxyd. Qui si garantiscono solo i socket principali (idempotente).
systemctl enable --now virtqemud.socket virtnetworkd.socket virtstoraged.socket virtproxyd.socket
usermod -aG libvirt "$REAL_USER"

ok "virt-manager/QEMU-KVM installato. Rilogga (o riavvia) perché il gruppo 'libvirt' abbia effetto per $REAL_USER."
echo "I dischi VM vivono in /var/lib/libvirt/images, subvolume Btrfs già escluso dalle snapshot (§1.3)."
