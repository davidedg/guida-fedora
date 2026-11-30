#!/usr/bin/env bash
# Sezione 16.1: OnlyOffice Desktop Editors, Flatpak da Flathub.
# I font dei documenti arrivano dal sistema: installa prima scripts/16-apps--0-2-fonts.sh (§16.0.2).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "OnlyOffice Desktop Editors (Flatpak)"
flathub_install org.onlyoffice.desktopeditors
ok "OnlyOffice installato."
