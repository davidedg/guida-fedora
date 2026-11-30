#!/usr/bin/env bash
# Sezione 50.4: Faugus Launcher (giochi Windows con umu-launcher), Flatpak da Flathub.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "Faugus Launcher (Flatpak)"
flathub_install io.github.Faugus.faugus-launcher
ok "Faugus Launcher installato: configura i giochi su /home/${SUDO_USER:-$USER}/Games (§1.4)."
