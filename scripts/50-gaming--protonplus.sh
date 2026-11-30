#!/usr/bin/env bash
# Sezione 50.5: ProtonPlus (versioni di Proton, Wine, DXVK e VKD3D per i launcher), Flatpak da Flathub.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "ProtonPlus (Flatpak)"
flathub_install com.vysp3r.ProtonPlus
ok "ProtonPlus installato."
