#!/usr/bin/env bash
# Sezione 50.0.1: Steam nativo da negativo17 (mai Flatpak), con GameMode e MangoHud. Va per
# primo: stabilisce la baseline Proton/32 bit usata anche dagli altri launcher.
# Installa anche configs/environment.d/90-nvidia-shader-cache.conf in /etc/environment.d/: alza
# il limite della cache shader del driver NVIDIA (1 GiB di default) e ne spegne lo sfoltimento,
# per tutta la sessione dal prossimo riavvio.
# Presuppone il repo negativo17 fedora-multimedia (scripts/06-repos-codecs.sh, Steam arriva da lì),
# il driver NVIDIA con le librerie 32 bit (scripts/10-nvidia-driver.sh) e i subvolumi dati giochi
# (~/Games, ~/.local/share/Steam/steamapps) già montati da scripts/02d-home-subvolumes.sh (§2.5).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

dnf repolist --enabled 2>/dev/null | grep -q '^fedora-multimedia ' \
  || die "Repository fedora-multimedia non abilitato: esegui prima sudo bash scripts/06-repos-codecs.sh (§6)"

info "Steam (nativo da negativo17), GameMode, MangoHud"
dnf install -y steam gamemode mangohud
# ntsync-autoload (dipendenza consigliata di Steam) carica il modulo solo all'avvio: lo si carica
# subito, così Proton trova /dev/ntsync anche prima del prossimo riavvio.
if pkg_installed ntsync-autoload && [ ! -c /dev/ntsync ]; then
  modprobe ntsync || warn "modprobe ntsync fallito: il modulo verrà caricato al prossimo avvio"
fi
# Il client è a 64 bit, ma Steam richiede ancora OpenGL/Vulkan a 32 bit ("GLX error" senza).
pkg_installed nvidia-driver-libs.i686 \
  || warn "nvidia-driver-libs.i686 mancante: esegui sudo bash scripts/10-nvidia-driver.sh (§10)"

info "Cache shader NVIDIA: limite 10 GiB, niente sfoltimento (dal prossimo riavvio)"
install -Dm644 ../configs/environment.d/90-nvidia-shader-cache.conf \
  /etc/environment.d/90-nvidia-shader-cache.conf
ok "Steam installato: usa già la sua libreria predefinita (subvolume dedicato, §1.4)."
