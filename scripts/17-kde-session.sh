#!/usr/bin/env bash
# Sezione 17: servizi della sessione KDE che il gruppo kde-desktop di Fedora avvia senza che
# servano. Ogni voce si sceglie con una variabile:
#   KDE_PIM=off        kalendarac non parte al login, quindi nemmeno Akonadi e il suo MariaDB
#                      (circa 370 MiB e 18 processi). Akonadi resta installato e parte solo
#                      aprendo KMail, Kontact o KOrganizer. KDE_PIM=on lo riattiva.
#   KDE_CONNECT=remove rimuove KDE Connect (kde-connect, kdeconnectd). Non basta toglierlo
#                      dall'autostart: lo attiva D-Bus al login. KDE_CONNECT=keep lo lascia.
# Filelight (analisi dello spazio su disco) non entra nelle snapshot di Snapper (§9),
# /.snapshots e /home/.snapshots, né per l'utente né per root: aggiunge i due percorsi
# all'elenco "Non analizzare queste cartelle", tenendo quelli già presenti.
# Baloo (ricerca dei file) resta com'è: su F45 indicizza solo Documents, Pictures, Videos e
# Music, quindi ~/Games (§1.4) è già fuori.
# Le impostazioni utente valgono dal prossimo login. Idempotente.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

KDE_PIM="${KDE_PIM:-off}"
KDE_CONNECT="${KDE_CONNECT:-remove}"
REAL_USER="${SUDO_USER:-$USER}"

case "$KDE_PIM" in on|off) ;; *) die "KDE_PIM='$KDE_PIM' non riconosciuto (usa on o off)" ;; esac
case "$KDE_CONNECT" in remove|keep) ;; *) die "KDE_CONNECT='$KDE_CONNECT' non riconosciuto (usa remove o keep)" ;; esac
[ "$REAL_USER" != root ] || die "Lancia lo script con sudo da utente normale: le impostazioni sono per il tuo utente"
command -v kwriteconfig6 >/dev/null || die "kwriteconfig6 non trovato: non è una sessione Plasma?"
home="$(getent passwd "$REAL_USER" | cut -d: -f6)"
as_user() { runuser -u "$REAL_USER" -- env -u XDG_CONFIG_HOME HOME="$home" "$@"; }
as_root() { env -u XDG_CONFIG_HOME HOME=/root "$@"; }

# --- KDE PIM: kalendarac e Akonadi ----------------------------------------------------------
# kalendarac (promemoria del calendario, pacchetto akonadi-calendar) ha una sua condizione di
# avvio (X-KDE-autostart-condition=kalendaracrc:General:Autostart:true): con false non parte.
autostart=true; [ "$KDE_PIM" = off ] && autostart=false
as_user kwriteconfig6 --file kalendaracrc --group General --key Autostart "$autostart"
if [ "$KDE_PIM" = off ]; then
  ok "kalendarac non parte al login: Akonadi parte solo con KMail, Kontact o KOrganizer"
else
  ok "kalendarac riattivato: al login parte anche Akonadi"
fi

# --- Filelight: snapshot escluse dalla scansione ---------------------------------------------
# Le snapshot sono subvolumi annidati non montati: "non attraversare i filesystem" non le
# salta, perché Filelight guarda solo i punti di mount. Il gruppo è filelight_part (dal .kcfg
# di Filelight): un gruppo [general] lo sposta e lo cancella all'avvio. skipList sostituisce
# l'elenco predefinito (/dev,/proc,/sys,/root), che --default fa ripartire se la chiave manca.
FILELIGHT_SKIP=(/.snapshots /home/.snapshots)
filelight_skip() {  # $1 = as_user o as_root
  local cur new p
  cur="$("$1" kreadconfig6 --file filelightrc --group filelight_part --key skipList \
    --default /dev,/proc,/sys,/root)"
  new="$cur"
  for p in "${FILELIGHT_SKIP[@]}"; do
    case ",$new," in *",$p,"*|*",$p/,"*) ;; *) new="${new:+$new,}$p" ;; esac
  done
  [ "$new" = "$cur" ] || "$1" kwriteconfig6 --file filelightrc --group filelight_part --key skipList "$new"
}
filelight_skip as_user
filelight_skip as_root
ok "Filelight non analizza le snapshot (${FILELIGHT_SKIP[*]}) per $REAL_USER e root"

# --- KDE Connect ----------------------------------------------------------------------------
if [ "$KDE_CONNECT" = remove ]; then
  if pkg_installed kdeconnectd; then
    info "Rimuovo KDE Connect"
    dnf remove -y kdeconnectd kde-connect
    ok "KDE Connect rimosso (per riaverlo: sudo dnf install kde-connect)"
  else
    ok "KDE Connect non installato"
  fi
fi

ok "Fatto. Le impostazioni della sessione valgono dal prossimo login."
