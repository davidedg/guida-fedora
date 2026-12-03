#!/usr/bin/env bash
# Sezione 16.9: Gear Lever, gestione degli AppImage (integrazione nel menu, aggiornamenti),
# Flatpak da Flathub (it.mijorus.gearlever), più fuse-libs (libfuse.so.2) dai repo Fedora:
# gli AppImage partono sull'host, e quelli con il runtime FUSE 2 senza la libreria non si
# avviano. Gli AppImage finiscono in ~/AppImages (predefinito di Gear Lever): va lanciato dopo
# scripts/02d-home-subvolumes.sh (§2.5), che vi monta il subvolume users/<utente>/appimages; se non è montato
# lo segnala soltanto.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"
src="$(findmnt --mountpoint "$REAL_HOME/AppImages" -no SOURCE 2>/dev/null || true)"
subvol="$(home_subvol_path "$REAL_USER" appimages)"
if [[ "$src" == *"[/$subvol]" ]]; then
  ok "$REAL_HOME/AppImages montato dal subvolume $subvol."
else
  warn "$REAL_HOME/AppImages non è montato dal subvolume $subvol: lancia prima sudo bash scripts/02d-home-subvolumes.sh (§2.5), con la cartella ancora vuota."
fi

info "fuse-libs (libfuse.so.2 per gli AppImage)"
if pkg_installed fuse-libs; then
  ok "fuse-libs già installato."
else
  dnf install -y fuse-libs
fi

info "Gear Lever (Flatpak)"
flathub_install it.mijorus.gearlever
ok "Gear Lever installato."
