#!/usr/bin/env bash
# Sezione 13.1: tastiera Corsair K95 RGB Platinum con ckb-next-ddg (fork personale di ckb-next,
# COPR davidedg/ckb-next-ddg).
# Variabili: CKB_EXPERIMENTAL = yes | no | ask (default: chiede, se c'è un terminale),
# gestione dei profili hardware della K95 (sperimentale).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

# Profili hardware della K95 RGB Platinum (sperimentale): yes | no | ask (chiede, se c'è un
# terminale; altrimenti lascia tutto com'è).
CKB_EXPERIMENTAL="${CKB_EXPERIMENTAL:-ask}"
UNIT=ckb-next-daemon.service
DROPIN="/etc/systemd/system/$UNIT.d/90-experimental.conf"

info "Tastiera Corsair K95 RGB Platinum: ckb-next-ddg"
# Il pacchetto dichiara Conflicts: ckb-next (quello di Fedora) e Provides: ckb-next.
dnf copr enable -y davidedg/ckb-next-ddg
repo_limit "$(copr_repo_id davidedg/ckb-next-ddg)" 'ckb-next-ddg*'
if pkg_installed ckb-next; then
  dnf swap -y ckb-next ckb-next-ddg   # una transazione: le dipendenze comuni restano
else
  dnf install -y ckb-next-ddg
fi

# --- Profili hardware (sperimentale) -----------------------------------------------------
# https://github.com/davidedg/ckb-next-ddg#k95-rgb-platinum-on-board-profiles-experimental
# Il demone li gestisce solo se parte con --enable-experimental: un drop-in systemd riscrive
# ExecStart partendo da quello del pacchetto (il percorso del binario dipende dal pacchetto).
case "$CKB_EXPERIMENTAL" in
  yes | no) ;;
  ask)
    if [ -t 0 ]; then
      warn "Profili hardware della K95 RGB Platinum: funzione SPERIMENTALE, spenta di default."
      cat <<'EOT'
  - Scrive nella memoria flash della tastiera. Una scrittura fallita o interrotta può lasciare
    uno slot vuoto o incompleto finché non lo si riscrive, e la tastiera può richiedere un reset.
  - Provata solo su K95 RGB Platinum (1b1c:1b2d), firmware 3.29, bootloader 3.03: con altri
    firmware il demone non tocca i profili hardware. Nessuna garanzia.
  - L'opzione abilita anche i dispositivi il cui supporto è sperimentale.
EOT
      [ -f "$DROPIN" ] && info "Stato attuale: attivi"
      if confirm "Attivare la gestione sperimentale dei profili hardware?"; then
        CKB_EXPERIMENTAL=yes
      else
        CKB_EXPERIMENTAL=no
      fi
    fi
    ;;
  *) die "CKB_EXPERIMENTAL='$CKB_EXPERIMENTAL' non riconosciuto (usa yes, no o ask)" ;;
esac

case "$CKB_EXPERIMENTAL" in
  yes)
    unit_file="$(systemctl show -P FragmentPath "$UNIT")"
    exec_start="$(grep -m1 '^ExecStart=' "$unit_file" || true)"
    [ -n "$exec_start" ] || die "ExecStart non trovato in ${unit_file:-$UNIT}"
    install -Dm644 /dev/stdin "$DROPIN" <<EOT
# Generato da scripts/13-devices--ckbnextddg.sh (§13.1): profili hardware K95 RGB Platinum.
[Service]
ExecStart=
${exec_start% --enable-experimental} --enable-experimental
EOT
    ;;
  no)
    rm -f "$DROPIN"
    rmdir --ignore-fail-on-non-empty "$(dirname "$DROPIN")" 2>/dev/null || true
    ;;
esac
systemctl daemon-reload

# Macro e RGB dei profili software non si salvano sulla tastiera: il demone deve restare
# attivo. restart, non solo start: applica subito il drop-in aggiunto o tolto.
systemctl enable "$UNIT"
systemctl restart "$UNIT"

if [ -f "$DROPIN" ]; then
  ok "ckb-next-ddg installato, demone attivo con --enable-experimental (profili hardware)."
  info "Dopo aver scritto lo slot attivo, passa a un altro slot e torna indietro con il tasto profilo."
else
  ok "ckb-next-ddg installato, demone attivo (gestione sperimentale dei profili hardware spenta)."
fi
info "Configura la tastiera dall'app ckb-next."
