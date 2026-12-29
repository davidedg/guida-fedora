#!/usr/bin/env bash
# Sezione 8.2: firewall Safing Portmaster v2, al posto di firewalld.
# Installa l'ultima versione stabile dall'RPM di Safing. Nessun repo: per aggiornare il pacchetto
# si rilancia lo script. L'RPM non è firmato e Safing non ne pubblica lo SHA-256: il download è
# protetto solo da HTTPS.
# Portmaster parte al riavvio, che lo script NON esegue: lo ricorda alla fine. Fino ad allora
# firewalld, disabilitato ma non fermato, resta attivo.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

INDEX=https://updates.safing.io/stable.v3.json
PACKAGES=https://updates.safing.io/latest/linux_amd64/packages

# iptables-nft: portmaster-core esegue il comando iptables, ma l'RPM non lo dichiara.
# cpio: estrae l'interfaccia dall'RPM (controllo di OpenSSL più sotto).
dnf install -y jq cpio iptables-nft

version="$(curl -fsSL --retry 3 "$INDEX" | jq -er .Version)" \
  || die "Impossibile leggere l'ultima versione di Portmaster da $INDEX"
[[ "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]] || die "Versione di Portmaster inattesa: '$version'"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

info "Portmaster $version: scarico l'RPM"
rpm_file="$tmp/portmaster.rpm"
curl -fL --retry 3 -o "$rpm_file" "$PACKAGES/Portmaster-$version-1.x86_64.rpm" \
  || die "Download dell'RPM di Portmaster $version non riuscito"

# L'interfaccia può essere collegata a OpenSSL 3 senza che l'RPM lo dichiari (Fedora 45 ha
# OpenSSL 4): il pacchetto di compatibilità si installa solo se serve ancora (§8.2).
(cd "$tmp" && rpm2cpio "$rpm_file" | cpio -idm --quiet ./usr/bin/portmaster) \
  || die "Estrazione dell'interfaccia dall'RPM non riuscita"
[ -f "$tmp/usr/bin/portmaster" ] || die "L'RPM non contiene /usr/bin/portmaster: pacchetto cambiato, controlla §8.2"
if grep -qaF libssl.so.3 "$tmp/usr/bin/portmaster"; then
  info "L'interfaccia richiede OpenSSL 3: installo openssl3-libs"
  dnf install -y openssl3-libs
fi

# Pacchetto locale non firmato: dnf5 lo segnala ("skipped OpenPGP checks").
before=""   # rpm -q scrive su stdout anche "not installed"
if pkg_installed portmaster; then before="$(rpm -q portmaster)"; fi
dnf install -y "$rpm_file"
after="$(rpm -q portmaster)" || die "Portmaster non risulta installato"

# Solo ora, con Portmaster installato. Senza --now: firewalld filtra ancora fino al riavvio.
if systemctl cat firewalld.service &>/dev/null; then
  systemctl disable firewalld.service
fi

if [ "$before" = "$after" ]; then
  ok "$after era già installato: nessun aggiornamento."
  systemctl is-active --quiet portmaster.service \
    || warn "Portmaster non è in esecuzione: RIAVVIA il computer per attivarlo."
else
  ok "$after installato."
  if [ -n "$before" ] && ! systemctl is-active --quiet firewalld.service; then
    warn "L'aggiornamento ha fermato Portmaster: fino al riavvio il traffico non è filtrato."
  fi
  warn "RIAVVIA il computer per attivare Portmaster. Verifica dopo: systemctl is-active portmaster"
fi
