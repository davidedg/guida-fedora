#!/usr/bin/env bash
# Sezione 15.1: Veeam Agent for Linux (variante nosnap), backup immagine, dal repo ufficiale.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

# Veeam Agent for Linux: repo ufficiale RHEL 10 (non esiste un repo Fedora). È lo stesso .repo
# che installerebbe veeam-release-el10, scritto qui per legarlo alla chiave verificata sotto.
# "agent-13" è la versione maggiore: per Veeam Agent 14 va cambiato l'URL.
# Verificato 2026-11-15 su Fedora 45: veeam-nosnap 13.1.2.11 si installa con le sole dipendenze
# Fedora (lvm2, fuse-libs, ...). "nosnap" non usa il modulo kernel blksnap: niente DKMS né
# firma MOK (§7), e Veeam non supporta comunque gli snapshot Btrfs.
# shellcheck disable=SC2016  # $basearch lo espande dnf
VEEAM_BASEURL='https://repository.veeam.com/backup/linux/agent-13/rpm/el/10/$basearch'
VEEAM_KEY_URL=https://repository.veeam.com/keys/RPM-E6FBD664
VEEAM_KEY_FILE=/etc/pki/rpm-gpg/RPM-E6FBD664
# Impronta della chiave "Veeam Software RPM Repository", rsa4096, creata 2022-11-18,
# scade 2028-03-15. Se cambia lo script si ferma: verificala su veeam.com prima di aggiornarla.
VEEAM_KEY_FPR=036d1d59dd536600697b0d627639b31ce6fbd664

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

info "Veeam Agent for Linux (veeam-nosnap)"
if rpm -qa gpg-pubkey --qf '%{version}\n' | grep -qx "$VEEAM_KEY_FPR" && [ -s "$VEEAM_KEY_FILE" ]; then
  ok "Chiave Veeam già importata"
else
  curl -fsSL --retry 3 "$VEEAM_KEY_URL" -o "$tmp/key.asc"
  # Import in un portachiavi temporaneo solo per leggerne l'impronta (RPM 6 la usa come version).
  rpmkeys --define "_keyringpath $tmp/kr" --define "_dbpath $tmp/kr" --import "$tmp/key.asc"
  fpr="$(rpm --define "_keyringpath $tmp/kr" --define "_dbpath $tmp/kr" -qa gpg-pubkey --qf '%{version}\n')"
  [ "$fpr" = "$VEEAM_KEY_FPR" ] || die "Impronta chiave Veeam inattesa: '$fpr' (attesa $VEEAM_KEY_FPR). Non importata."
  rpmkeys --import "$tmp/key.asc"
  install -m 644 "$tmp/key.asc" "$VEEAM_KEY_FILE"
  ok "Chiave Veeam importata ($VEEAM_KEY_FPR)"
fi
# gpgkey locale, non l'URL: con "dnf -y" una chiave nuova verrebbe importata senza controllo.
cat > /etc/yum.repos.d/veeam.repo <<REPO
[veeam]
name=Veeam Backup for GNU/Linux - \$basearch
baseurl=$VEEAM_BASEURL
enabled=1
gpgcheck=1
gpgkey=file://$VEEAM_KEY_FILE
REPO
dnf install -y veeam-nosnap
# Il %post del pacchetto abilita e avvia veeamservice solo alla prima installazione.
systemctl enable --now veeamservice.service
ok "Veeam $(rpm -q veeam-nosnap --qf '%{version}') installato. Primo avvio: sudo veeam (accetta la EULA, poi crea il job)."

echo
warn "Nel job Veeam escludi sempre i subvolumi della home (§1.4):"
while IFS= read -r t; do warn "  $t"; done < <(home_subvol_targets)
warn "Escludi anche le cache dei Flatpak (cache shader dei launcher, §15): /home/*/.var/app/*/cache"
warn "Se il job non è cifrato, escludi anche $MOK_DIR/mok.key (chiave MOK, §7)."
