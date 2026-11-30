#!/usr/bin/env bash
# Sezione 50.2: Heroic Games Launcher (Epic, GOG, Amazon), Flatpak da Flathub.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "Heroic (Flatpak)"
flathub_install com.heroicgameslauncher.hgl
ok "Heroic installato: libreria predefinita in /home/${SUDO_USER:-$USER}/Games/Heroic (§1.4)."
