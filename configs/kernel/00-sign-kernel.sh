#!/bin/bash
# Hook kernel-install: firma con la chiave personale (§7) i kernel che non hanno alcuna firma.
# Installato da scripts/11-cachyos-kernel.sh in /etc/kernel/postinst.d/00-sign-kernel.sh
# (0755, root:root). Riferimento: README §11.
#
# Caso d'uso: i kernel CachyOS del COPR non sono firmati e con Secure Boot attivo shim li
# rifiuta ("bad shim signature"). La chiave è la stessa che DKMS usa per i moduli NVIDIA.
#
# I kernel che hanno già una firma (i kernel Fedora, firmati dalla CA Fedora) NON vengono
# toccati: il fallback stock resta identico al pacchetto (anche il file .hmac FIPS resta
# valido) e un errore di questo hook non può rompere entrambi i kernel.
#
# Viene invocato da /usr/lib/kernel/install.d/95-kernel-hooks.install a ogni installazione
# o aggiornamento di un kernel, dopo che 20-grub.install ha copiato l'immagine in /boot:
#   $1 = versione del kernel, $2 = /boot/vmlinuz-$1
# Si può lanciare anche a mano con gli stessi argomenti (idempotente).
#
# Il chiamante NON controlla il codice di uscita: un errore qui non blocca la transazione
# dnf (giusto così, una firma fallita non deve impedire l'installazione di un kernel), ma
# resterebbe invisibile. Per questo ogni esito finisce nel journal:
#   journalctl -t sign-kernel-mok
set -euo pipefail

log() { logger -t sign-kernel-mok -p "user.$1" -- "$2"; }

KEY="/var/lib/dkms/mok.key"
CERT="/var/lib/dkms/mok.pem"   # sbsign vuole il certificato PEM: mok.pub (DER) convertito da 11

if [ "$#" -ne 2 ]; then
	log err "invocato con $# argomenti, attesi 2 (versione kernel, percorso immagine): salto"
	exit 0
fi
KERNEL_VERSION="$1"
KERNEL_IMAGE="$2"

for bin in /usr/bin/sbsign /usr/bin/sbverify; do
	if [ ! -x "$bin" ]; then
		log err "$bin non trovato (dnf install sbsigntools): $KERNEL_IMAGE resta non firmato"
		exit 0
	fi
done

if [ ! -f "$KERNEL_IMAGE" ]; then
	log err "immagine $KERNEL_IMAGE inesistente: salto"
	exit 0
fi

if [ ! -r "$KEY" ] || [ ! -r "$CERT" ]; then
	log err "chiave o certificato mancanti/illeggibili ($KEY / $CERT): $KERNEL_IMAGE resta non firmato"
	exit 0
fi

# Già firmato con la nostra chiave: niente da fare.
if /usr/bin/sbverify --cert "$CERT" "$KERNEL_IMAGE" >/dev/null 2>&1; then
	log info "$KERNEL_IMAGE già firmato con la chiave personale: salto"
	exit 0
fi

# Firmato da qualcun altro (kernel Fedora): non lo tocchiamo.
if /usr/bin/sbverify --list "$KERNEL_IMAGE" 2>&1 | grep -q '^signature [0-9]'; then
	log info "$KERNEL_IMAGE ha già una firma di terzi (kernel distribuzione): salto"
	exit 0
fi

tmp="$(mktemp "${KERNEL_IMAGE}.signed.XXXXXX")"
trap 'rm -f "$tmp"' EXIT

if ! /usr/bin/sbsign --key "$KEY" --cert "$CERT" --output "$tmp" "$KERNEL_IMAGE" >/dev/null 2>&1; then
	log err "sbsign fallito per $KERNEL_IMAGE: il kernel $KERNEL_VERSION resta non firmato"
	exit 1
fi

if [ ! -s "$tmp" ]; then
	log err "sbsign ha prodotto un file vuoto per $KERNEL_IMAGE: originale non sovrascritto"
	exit 1
fi

# mktemp crea il file 0600: mantieni permessi dell'originale.
chmod --reference="$KERNEL_IMAGE" "$tmp"

if ! mv -f "$tmp" "$KERNEL_IMAGE"; then
	log err "mv dell'immagine firmata su $KERNEL_IMAGE fallito: originale INTATTO e non firmato, copia firmata lasciata in $tmp"
	trap - EXIT
	exit 1
fi
trap - EXIT
restorecon "$KERNEL_IMAGE" 2>/dev/null || true

if ! /usr/bin/sbverify --cert "$CERT" "$KERNEL_IMAGE" >/dev/null 2>&1; then
	log err "verifica dopo la firma FALLITA per $KERNEL_IMAGE: file sostituito ma non verificabile, controlla subito"
	exit 1
fi

log info "firmato e verificato $KERNEL_IMAGE ($KERNEL_VERSION)"
