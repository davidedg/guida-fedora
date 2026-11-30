#!/usr/bin/env bash
# Sezione 4: impostazioni internazionali. Lingua (inglese) e tastiera (italiana) restano
# quelle scelte nell'installer; qui si impostano solo i formati regionali: valuta, numeri,
# carta A4, unità di misura, ecc. (italiani) e date (europee, ma in inglese). È ciò che fa a
# mano System Settings → Region & Language, più lo stesso a livello di sistema: vale anche
# fuori da Plasma (terminali, console, altri utenti).
# Variabili: REGION_LOCALE (default it_IT.UTF-8, i formati), TIME_LOCALE (default
# en_GB.UTF-8, date e ore; it_IT.UTF-8 per averle in italiano).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

# Locale dei formati (valuta, numeri, carta, misure, indirizzi, ...).
REGION_LOCALE="${REGION_LOCALE:-it_IT.UTF-8}"
# Locale di date e ore, separato: con it_IT anche date e "ls -l" scrivono giorni e mesi in
# italiano. en_GB = nomi in inglese ma convenzioni europee (giorno/mese/anno, 24 ore, la
# settimana inizia di lunedì); en_US sarebbe mese/giorno/anno con AM/PM.
# Per avere anche le date in italiano: TIME_LOCALE=it_IT.UTF-8.
TIME_LOCALE="${TIME_LOCALE:-en_GB.UTF-8}"
# Le categorie che Plasma associa al "paese dei formati". LANG e LC_MESSAGES (lingua dei
# testi) non si toccano: il sistema resta nella lingua scelta all'installazione.
LC_VARS=(LC_NUMERIC LC_TIME LC_MONETARY LC_MEASUREMENT LC_PAPER LC_NAME LC_ADDRESS LC_TELEPHONE)
REAL_USER="${SUDO_USER:-$USER}"

# Locale da assegnare a una categoria
locale_for() { if [ "$1" = LC_TIME ]; then echo "$TIME_LOCALE"; else echo "$REGION_LOCALE"; fi; }

info "Formati regionali: $REGION_LOCALE, date e ore: $TIME_LOCALE"
langpacks=("glibc-langpack-${REGION_LOCALE%%_*}")
[ "${TIME_LOCALE%%_*}" = "${REGION_LOCALE%%_*}" ] || langpacks+=("glibc-langpack-${TIME_LOCALE%%_*}")
dnf install -y "${langpacks[@]}"

# systemd-localed rifiuta un locale non installato e, se era già in esecuzione, non vede
# quello appena aggiunto: va riavviato (try-restart non fa nulla se è fermo).
systemctl try-restart systemd-localed.service
available="$(localectl list-locales)"
for l in "$REGION_LOCALE" "$TIME_LOCALE"; do
  [[ $'\n'"$available"$'\n' == *$'\n'"$l"$'\n'* ]] \
    || die "Locale $l non disponibile (vedi: localectl list-locales)"
done

# set-locale aggiunge le variabili a /etc/locale.conf e lascia intatte le altre (LANG).
assignments=()
for v in "${LC_VARS[@]}"; do assignments+=("$v=$(locale_for "$v")"); done
localectl set-locale "${assignments[@]}"
ok "Formati di sistema impostati (/etc/locale.conf)"

# Plasma: gli stessi valori vanno anche in ~/.config/plasma-localerc, il file che scrive
# Region & Language. Senza, i programmi userebbero comunque i formati di sistema, ma quella
# pagina mostrerebbe "Standard format for <lingua>" (non legge le variabili d'ambiente), e
# un valore già presente nel file avrebbe la precedenza su quello di sistema.
home="$(getent passwd "$REAL_USER" | cut -d: -f6)"
if [ "$REAL_USER" = root ]; then
  warn "Lanciato come root senza sudo: formati di Plasma non impostati (nessun utente a cui applicarli)."
elif ! command -v kwriteconfig6 >/dev/null; then
  warn "kwriteconfig6 non trovato: formati di Plasma non impostati."
else
  as_user() { runuser -u "$REAL_USER" -- env -u XDG_CONFIG_HOME HOME="$home" "$@"; }
  for v in "${LC_VARS[@]}"; do
    as_user kwriteconfig6 --file plasma-localerc --group Formats --key "$v" "$(locale_for "$v")"
  done
  ok "Formati di Plasma impostati per $REAL_USER (~/.config/plasma-localerc)"
fi

localectl status
ok "Formati regionali impostati: valgono dal prossimo riavvio."
