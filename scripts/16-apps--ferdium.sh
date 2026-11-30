#!/usr/bin/env bash
# Sezione 16.3: Ferdium (Discord, WhatsApp, Telegram, ... in un'unica finestra), Flatpak da
# Flathub.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "Ferdium (Flatpak)"
flathub_install org.ferdium.Ferdium
ok "Ferdium installato."
