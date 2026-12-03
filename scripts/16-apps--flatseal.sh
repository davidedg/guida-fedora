#!/usr/bin/env bash
# Sezione 16.7: Flatseal, gestione dei permessi delle app Flatpak, da Flathub
# (com.github.tchx84.Flatseal).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "Flatseal (Flatpak)"
flathub_install com.github.tchx84.Flatseal
ok "Flatseal installato."
