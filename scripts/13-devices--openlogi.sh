#!/usr/bin/env bash
# Sezione 13.3: mouse Logitech MX Master 3S (HID++) e webcam C920 (UVC) con OpenLogi.
# Installa l'ultima release dall'URL ufficiale, che reindirizza all'RPM della release GitHub.
# Nessun repo: per aggiornare si rilancia lo script (dnf aggiorna se la versione è più nuova).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

URL=https://openlogi.org/download/linux-rpm
RELEASES=https://github.com/AprilNEA/OpenLogi/releases/download
# Chiave minisign con cui OpenLogi firma ogni release: è la stessa in packaging/linux/install.sh
# del repository e nell'install.sh allegato alle release (verificato 2026-11-14). Se cambia,
# la verifica fallisce: controllala sul repository prima di aggiornarla qui.
MINISIGN_KEY=RWRRkFtw+rqkvTlCTGKUszSE5dX9CK1teaQD45jO4P9rYlWLO4/nHVUF
REAL_USER="${SUDO_USER:-$USER}"

dnf install -y minisign

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

info "OpenLogi: scarico l'ultima release ($URL)"
# -J: il nome del file arriva dal Content-Disposition (es. openlogi-v0.9.0-linux-amd64.rpm).
(cd "$tmp" && curl -fsSL --retry 3 -J -O "$URL")
pkg="$(find "$tmp" -maxdepth 1 -name 'openlogi-v*-linux-amd64.rpm' -print -quit)"
[ -n "$pkg" ] || die "Nessun openlogi-v*-linux-amd64.rpm scaricato da $URL"
name="$(basename "$pkg")"
tag="${name#openlogi-}"; tag="${tag%-linux-amd64.rpm}"   # es. v0.9.0

# L'RPM non ha firma RPM: si verifica la firma minisign della stessa release.
curl -fsSL --retry 3 -o "$pkg.minisig" "$RELEASES/$tag/$name.minisig"
minisign -V -q -P "$MINISIGN_KEY" -m "$pkg" -x "$pkg.minisig" \
  || die "Firma minisign di $name NON valida: non installato"
ok "Firma minisign verificata: $name"

# Pacchetto locale non firmato: dnf5 lo segnala ("skipped OpenPGP checks").
dnf install -y "$pkg"

# Agente in background (servizio utente): abilitato per tutti gli utenti, parte al login.
systemctl --global enable openlogi-agent.service
if [ "$REAL_USER" != root ]; then
  systemctl --user -M "$REAL_USER@" start openlogi-agent.service 2>/dev/null \
    || warn "Avvio immediato dell'agente non riuscito: parte al prossimo login (o: systemctl --user start openlogi-agent)"
fi

ok "OpenLogi $(rpm -q openlogi --qf '%{version}') installato. Apri l'app OpenLogi per mouse e webcam."
