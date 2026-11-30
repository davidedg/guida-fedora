#!/usr/bin/env bash
# Sezione 13.6: HP OfficeJet 6500A AIO (stampa + scansione).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

dnf install -y hplip hplip-gui skanlite

ok "Pacchetti installati. Ora esegui come utente normale (interattivo, scarica il plugin proprietario):"
echo "  hp-setup -i"
warn "Se l'ADF non viene riconosciuto per la scansione (bug noto su alcune unità 6500A), usa il flatbed."
