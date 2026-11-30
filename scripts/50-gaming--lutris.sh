#!/usr/bin/env bash
# Sezione 50.1: Lutris, pacchetto nativo Fedora.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "Lutris"
dnf install -y lutris
ok "Lutris installato: configura le librerie su /home/${SUDO_USER:-$USER}/Games (§1.4)."
