#!/usr/bin/env bash
# Sezione 13.4: cuffie SteelSeries Arctis Nova Pro Wireless con Arctis Sound Manager
# (COPR loteran/arctis-sound-manager).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "Cuffie Arctis Nova Pro Wireless: Arctis Sound Manager"
dnf copr enable -y loteran/arctis-sound-manager
repo_limit "$(copr_repo_id loteran/arctis-sound-manager)" arctis-sound-manager
dnf install -y arctis-sound-manager

# Lo scriptlet %post del pacchetto aggiunge da sé il COPR lkiesow/noise-suppression-for-voice
# (/etc/yum.repos.d/_asm-noise-suppression-for-voice.repo, id con copr.fedoraproject.org) e
# installa in background il plugin LADSPA per la soppressione del rumore: si limita anche quello.
NS_REPO=copr:copr.fedoraproject.org:lkiesow:noise-suppression-for-voice
if grep -qsF "[$NS_REPO]" /etc/yum.repos.d/*.repo; then
  repo_limit "$NS_REPO" 'ladspa-realtime-noise-suppression-plugin*'
fi

ok "Arctis Sound Manager installato."
warn "Completa la configurazione come utente normale (configura PipeWire per il tuo utente): asm-setup"
