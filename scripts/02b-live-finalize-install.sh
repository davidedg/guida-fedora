#!/usr/bin/env bash
# Sezione 2 (passo 7): da eseguire nella SESSIONE LIVE, a installazione completata e PRIMA del
# primo riavvio (il sistema installato è ancora montato in /mnt/sysroot).
# Crea la chiave MOK per firmare moduli DKMS (NVIDIA) e kernel CachyOS con Secure Boot
# attivo (§7) e la mette in coda per la registrazione al primo avvio.
# Idempotente: rilanciarlo salta i passi già fatti.
# Variabili: TARGET (default /mnt/sysroot, dove Anaconda lascia montato il sistema),
# MOK_CN (nome della chiave MOK; senza +, / o =).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

TARGET="${TARGET:-/mnt/sysroot}"                  # dove Anaconda lascia montato il sistema
MOK_DIR="/var/lib/dkms"                           # percorso in cui la dkms di Fedora cerca la chiave
# Niente "+", "/" né "=" nel CN: in "openssl -subj" separano gli RDN e la generazione fallisce.
MOK_CN="${MOK_CN:-Guida-Fedora MOK (DKMS e kernel)}"
case "$MOK_CN" in *[+/=]*) die "MOK_CN non può contenere +, / o =: '$MOK_CN'";; esac

# --- Controlli preliminari --------------------------------------------------------------
mountpoint -q "$TARGET" || die "$TARGET non è montato: l'installazione è finita? (TARGET=... per un altro percorso)"
[ -d "$TARGET/boot/efi/EFI/fedora" ] || die "ESP non montata in $TARGET/boot/efi"
if mountpoint -q "$TARGET/boot"; then
  die "/boot è una partizione separata: 02a-live-prepare-installer.sh non era attivo durante l'installazione."
fi
compgen -G "$TARGET/boot/vmlinuz-*" >/dev/null || die "Nessun kernel in $TARGET/boot"

# Bind mount per lavorare in chroot (solo quelli mancanti, smontati all'uscita).
BOUND=()
for d in dev dev/pts proc sys sys/firmware/efi/efivars; do
  if ! mountpoint -q "$TARGET/$d"; then
    mount --bind "/$d" "$TARGET/$d"
    BOUND+=("$TARGET/$d")
  fi
done
cleanup() { for ((i=${#BOUND[@]}-1; i>=0; i--)); do umount "${BOUND[i]}" || true; done; }
trap cleanup EXIT
in_target() { chroot "$TARGET" "$@"; }

# --- Chiave MOK (Secure Boot) -----------------------------------------------------------
# Rigenera se manca una delle due metà (es. generazione interrotta): una coppia incompleta
# non è mai stata registrata, quindi non c'è nulla da perdere.
if [ ! -f "$TARGET$MOK_DIR/mok.key" ] || [ ! -f "$TARGET$MOK_DIR/mok.pub" ]; then
  info "Genero la chiave MOK in $MOK_DIR (privata 0600, certificato DER)"
  install -d -m 755 "$TARGET$MOK_DIR"
  in_target sh -c "umask 077 && openssl req -new -x509 -nodes -newkey rsa:2048 -days 36500 \
    -subj '/CN=${MOK_CN}/' -keyout $MOK_DIR/mok.key -outform DER -out $MOK_DIR/mok.pub"
  chmod 644 "$TARGET$MOK_DIR/mok.pub"
fi

install -d -m 755 "$TARGET/etc/dkms/framework.conf.d"
cat > "$TARGET/etc/dkms/framework.conf.d/90-fedora-guide.conf" <<CONF
# Generato da scripts/02b-live-finalize-install.sh (§7): DKMS firma i moduli con la MOK registrata.
mok_signing_key=$MOK_DIR/mok.key
mok_certificate=$MOK_DIR/mok.pub
CONF

if in_target sh -c 'command -v mokutil' >/dev/null; then MOKUTIL=(chroot "$TARGET" mokutil); MOK_PUB="$MOK_DIR/mok.pub"
elif command -v mokutil >/dev/null; then MOKUTIL=(mokutil); MOK_PUB="$TARGET$MOK_DIR/mok.pub"
else die "mokutil non disponibile né nel sistema installato né nel live (sudo dnf install mokutil)"
fi
info "Stato Secure Boot: $("${MOKUTIL[@]}" --sb-state 2>&1 | head -n1)"
# Niente pipe in grep -q: --test-key esce con 1 proprio se la chiave è già registrata (pipefail).
test_out="$("${MOKUTIL[@]}" --test-key "$MOK_PUB" 2>&1 || true)"
if [[ "$test_out" == *"already enrolled"* || "$test_out" == *"already in db"* ]]; then
  ok "Chiave già registrata (MOK o db del firmware)"
else
  info "Richiesta di registrazione MOK: scegli una password temporanea (servirà UNA volta, al prossimo avvio)."
  info "Usa SOLO CIFRE: MokManager legge la tastiera con il layout US."
  "${MOKUTIL[@]}" --import "$MOK_PUB"
fi

in_target restorecon -RF /etc/dkms "$MOK_DIR" 2>/dev/null \
  || warn "restorecon non riuscito: se SELinux segnala problemi, 'sudo touch /.autorelabel' e riavvia"

ok "Finalizzazione completata. Ora riavvia e:"
cat <<'MSG'
  1. Schermata blu MokManager: "Enroll MOK" -> "Continue" -> "Yes" -> password scelta sopra -> "Reboot".
     La tastiera lì è US: le cifre sono negli stessi tasti, lettere e simboli no.
  2. GRUB avvia Fedora direttamente; plasma-setup crea l'utente.
MSG
