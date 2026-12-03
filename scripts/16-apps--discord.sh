#!/usr/bin/env bash
# Sezione 16.6: Discord, client ufficiale in Flatpak da Flathub (com.discordapp.Discord).
# Affianca Ferdium (§16.3). Il collegamento per la Rich Presence si crea a mano, da utente
# (istruzioni in §16.6).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "Discord (Flatpak)"
flathub_install com.discordapp.Discord
ok "Discord installato. Rich Presence per i programmi nativi: README §16.6."
