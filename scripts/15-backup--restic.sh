#!/usr/bin/env bash
# Sezione 15.2: restic (backup incrementale cifrato) dai repo Fedora; per Backrest, interfaccia
# web di restic, stampa le istruzioni.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "restic (backup incrementale cifrato)"
dnf install -y restic
ok "$(restic version | head -n1)"

warn "Backrest: scarica l'ultimo binario dalla pagina ufficiale del progetto."

echo
warn "Nei backup restic escludi sempre i subvolumi della home (§1.4):"
while IFS= read -r t; do warn "  $t"; done < <(home_subvol_targets)
warn "Escludi anche le cache dei Flatpak (cache shader dei launcher, §15): /home/*/.var/app/*/cache"
