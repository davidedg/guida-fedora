#!/usr/bin/env bash
# Sezione 16.8: Warehouse, gestione delle app Flatpak installate (versioni, dati, residui),
# Flatpak da Flathub (io.github.flattool.Warehouse).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "Warehouse (Flatpak)"
flathub_install io.github.flattool.Warehouse
ok "Warehouse installato."
