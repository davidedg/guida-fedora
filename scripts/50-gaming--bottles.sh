#!/usr/bin/env bash
# Sezione 50.3: Bottles (prefissi Wine isolati), Flatpak da Flathub.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "Bottles (Flatpak)"
flathub_install com.usebottles.bottles
ok "Bottles installato."
