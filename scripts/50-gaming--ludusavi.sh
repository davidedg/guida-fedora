#!/usr/bin/env bash
# Sezione 50.7: Ludusavi (backup dei salvataggi dei giochi, anche dentro i prefissi Proton di
# steamapps/compatdata, esclusi da snapshot e backup, §1.4), Flatpak da Flathub.
# La cartella di destinazione si sceglie al primo avvio: va nella home ma fuori da ~/Games e da
# ~/.local/share/Steam/steamapps, altrimenti finisce nei subvolumi esclusi dai backup.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "Ludusavi (Flatpak)"
flathub_install com.github.mtkennerly.ludusavi
ok "Ludusavi installato: al primo avvio scegli una cartella di backup fuori dai subvolumi dei giochi (§1.4)."
