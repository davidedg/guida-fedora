#!/usr/bin/env bash
# Sezione 16.0.1: attiva Flathub, da cui arrivano le app Flatpak (§16, §50).
# Fedora preinstalla il remote "flathub" ma spento, e "fedora-third-party disable" di §6 lo
# lascia così. Gli script che installano Flatpak lo attivano comunque da soli: questo serve
# per averlo subito anche in Discover.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "Flathub: remote di sistema"
flathub_ensure
flatpak remotes --columns=name,url,options
ok "Flathub attivo."
