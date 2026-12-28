#!/usr/bin/env bash
# Sezione 11: kernel gaming CachyOS via COPR, firmato con la chiave personale (§7) per Secure Boot.
# Il kernel Fedora stock resta come fallback e non viene toccato dall'hook di firma.
# Aggiunge lockdown=integrity e zswap.enabled=0 alla riga di comando: il kernel CachyOS, a
# differenza di quello Fedora, non entra da solo in lockdown con Secure Boot e ha zswap acceso.
# Due COPR, a seconda di dove è registrata la chiave (se ne tiene attivo uno solo):
#   §11.A  ufficiale (bieszczaders/kernel-cachyos): chiave registrata come MOK
#   §11.B  con la patch "platform keyring" (davidedg/kernel-cachyos-platform-keyring): carica i
#          moduli anche con la chiave solo nel db del firmware, che serve a EAC v2 (§51)
# Variabili:
#   CACHY_PLATFORM=1   usa il COPR di §11.B; 0 quello ufficiale. Default: resta su quello di §11.B
#                      se è già attivo, altrimenti quello ufficiale
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

HOOK=/etc/kernel/postinst.d/00-sign-kernel.sh

OFFICIAL_COPR=bieszczaders/kernel-cachyos
PLATFORM_COPR=davidedg/kernel-cachyos-platform-keyring
copr_enabled() {
  local out
  out="$(dnf -q repolist --enabled 2>/dev/null || true)"
  [[ "$out" == *"$(copr_repo_id "$1") "* ]]
}
if [ -z "${CACHY_PLATFORM:-}" ]; then
  CACHY_PLATFORM=0
  if copr_enabled "$PLATFORM_COPR"; then CACHY_PLATFORM=1; fi
fi
case "$CACHY_PLATFORM" in
  0) COPR="$OFFICIAL_COPR"; OTHER_COPR="$PLATFORM_COPR"; CACHY_RE='cachy' ;;
  1) COPR="$PLATFORM_COPR"; OTHER_COPR="$OFFICIAL_COPR"; CACHY_RE='cachy.*platform' ;;
  *) die "CACHY_PLATFORM deve essere 0 o 1, non '$CACHY_PLATFORM'" ;;
esac

info "Controllo la chiave personale (§7)"
[ -f "$MOK_DIR/mok.key" ] && [ -f "$MOK_DIR/mok.pub" ] \
  || die "Chiave personale assente in $MOK_DIR: è creata da 02b (§2). Rigenerala come da §7 prima di continuare."
if mok_enrolled; then
  ok "Chiave registrata come MOK"
elif key_in_db; then
  # Il kernel ufficiale si avvierebbe, ma rifiuterebbe i moduli firmati con una chiave del db.
  [ "$CACHY_PLATFORM" = 1 ] \
    || die "Chiave solo nel db: con il COPR ufficiale il driver NVIDIA non si carica. Usa §11.B: sudo CACHY_PLATFORM=1 bash scripts/11-cachyos-kernel.sh"
  ok "Chiave registrata nel db del firmware"
else
  warn "La chiave non è registrata né come MOK né nel db: il kernel firmato non partirà finché non la registri (§7)."
fi

info "Installo sbsigntools e preparo il certificato PEM per sbsign"
dnf install -y sbsigntools
if [ ! -f "$MOK_DIR/mok.pem" ] || [ "$MOK_DIR/mok.pub" -nt "$MOK_DIR/mok.pem" ]; then
  openssl x509 -inform DER -in "$MOK_DIR/mok.pub" -out "$MOK_DIR/mok.pem"
  chmod 644 "$MOK_DIR/mok.pem"
fi

# L'hook va installato PRIMA del kernel, così la stessa transazione dnf lo firma.
info "Installo l'hook di firma in $HOOK"
install -Dm755 ../configs/kernel/00-sign-kernel.sh "$HOOK"
restorecon "$HOOK" 2>/dev/null || true

# Un solo COPR attivo: i pacchetti hanno gli stessi nomi e dnf prenderebbe la versione più alta.
if copr_enabled "$OTHER_COPR"; then
  info "Disattivo il COPR $OTHER_COPR"
  dnf copr disable "$OTHER_COPR"
fi
info "COPR del kernel: $COPR"
dnf copr enable -y "$COPR"
repo_limit "$(copr_repo_id "$COPR")" 'kernel-cachyos*'
if [ "$CACHY_PLATFORM" = 1 ]; then
  # Versione esplicita: se è già installato un kernel ufficiale più recente, dnf non
  # installerebbe da solo quello con la patch.
  vr="$(dnf -q repoquery --refresh --repo="$(copr_repo_id "$COPR")" --latest-limit=1 \
        --qf '%{version}-%{release}\n' kernel-cachyos | tail -n1)"
  [[ "$vr" == *platform* ]] || die "Nessun kernel con la patch in $COPR (trovato: ${vr:-niente})"
  dnf install -y "kernel-cachyos-$vr" "kernel-cachyos-devel-matched-$vr"
else
  dnf install -y kernel-cachyos kernel-cachyos-devel-matched
fi

# Rilancio l'hook su ogni kernel CachyOS presente (idempotente): copre i kernel installati
# prima dell'hook e rende visibile qui un eventuale errore, che dnf ignorerebbe.
info "Verifico la firma dei kernel CachyOS"
failed=0; found=0
for img in /boot/vmlinuz-*cachyos*; do
  [ -f "$img" ] || continue
  found=1
  "$HOOK" "${img#/boot/vmlinuz-}" "$img" || true
  if sbverify --cert "$MOK_DIR/mok.pem" "$img" >/dev/null 2>&1; then
    ok "Firmato: $img"
  else
    warn "NON firmato: $img (dettagli: journalctl -t sign-kernel-mok)"
    failed=1
  fi
done
[ "$found" -eq 1 ] || die "Nessun /boot/vmlinuz-*cachyos* trovato dopo l'installazione"
[ "$failed" -eq 0 ] || die "Firma incompleta: non avviare il kernel CachyOS con Secure Boot attivo"

info "Consento il caricamento moduli kernel richiesto dal kernel CachyOS (SELinux)"
setsebool -P domain_kernel_load_modules on

# Modulo NVIDIA (§10) per i kernel CachyOS. Il plugin kernel-install di DKMS può girare prima
# che gli header (kernel-cachyos-devel-matched) siano installati nella stessa transazione:
# qui lo si compila se manca e se ne verifica la firma.
if pkg_installed dkms-nvidia; then
  info "Verifico il modulo NVIDIA per i kernel CachyOS"
  nvfailed=0
  for img in /boot/vmlinuz-*cachyos*; do
    [ -f "$img" ] || continue
    kver="${img#/boot/vmlinuz-}"
    cfg="/lib/modules/$kver/build/.config"
    # DKMS compila con gcc: un kernel compilato con clang richiederebbe LLVM=1 (oggi il COPR usa gcc).
    if grep -q '^CONFIG_CC_IS_CLANG=y' "$cfg" 2>/dev/null; then
      warn "$kver è compilato con clang: la build DKMS con gcc può fallire"
    fi
    nvidia_dkms_ensure "$kver" || nvfailed=1
  done
  [ "$nvfailed" -eq 0 ] || die "Modulo NVIDIA mancante o non firmato per un kernel CachyOS: non usarlo come default"
else
  warn "dkms-nvidia non installato: esegui sudo bash scripts/10-nvidia-driver.sh (§10), poi rilancia questo script"
fi

# Kernel predefinito: sempre l'ultimo CachyOS, anche dopo futuri aggiornamenti. Fedora renderebbe
# predefinito l'ultimo kernel aggiornato da dnf (quindi a volte quello stock). Azione DNF5 dal
# README del COPR: https://github.com/CachyOS/copr-linux-cachyos#default-kernel
# Se un kernel CachyOS non parte, si sceglie a mano quello stock o uno snapshot da GRUB (§10).
CACHY_ACTION=/etc/dnf/libdnf5-plugins/actions.d/cachy-default.actions
info "Kernel predefinito: sempre l'ultimo CachyOS ($CACHY_ACTION)"
dnf install -y libdnf5-plugin-actions grubby
# Con §11.B conta solo l'ultimo kernel con la patch: uno ufficiale più recente rimasto installato
# non deve diventare il predefinito.
install -Dm644 /dev/stdin "$CACHY_ACTION" <<EOF
# Generato da scripts/11-cachyos-kernel.sh (§11), da https://github.com/CachyOS/copr-linux-cachyos#default-kernel
# Dopo ogni transazione su pacchetti kernel*, rende predefinito l'ultimo kernel CachyOS.
post_transaction:kernel*:in::/usr/bin/sh -c /usr/bin/grubby\\ --set-default=/boot/\$(ls\\ /boot\\ |\\ grep\\ vmlinuz.*$CACHY_RE\\ |\\ sort\\ -V\\ |\\ tail\\ -1)
EOF
restorecon "$CACHY_ACTION" 2>/dev/null || true
latest="$(printf '%s\n' /boot/vmlinuz-*cachy* | grep "$CACHY_RE" | sort -V | tail -n1 || true)"
[ -n "$latest" ] || die "Nessun kernel CachyOS di $COPR in /boot"
grubby --set-default="$latest"

# Lockdown. Il kernel Fedora entra in "integrity" da solo quando Secure Boot è attivo (patch
# Fedora, CONFIG_LOCK_DOWN_IN_EFI_SECURE_BOOT); il CachyOS non ha quella patch e parte in
# "none". Il parametro lo allinea. Con ALL grubby aggiorna le voci esistenti,
# GRUB_CMDLINE_LINUX in /etc/default/grub e /etc/kernel/cmdline (da cui nascono le voci dei
# kernel futuri); sul kernel Fedora non cambia nulla. È idempotente. In lockdown non c'è
# ibernazione, e i moduli devono essere firmati (lo sono: chiave personale per NVIDIA, §10).
#
# zswap. Il kernel CachyOS lo accende di default (CONFIG_ZSWAP_DEFAULT_ON=y), quello Fedora no.
# zswap si mette davanti a qualunque swap, anche a zram (lo swap di Fedora): le pagine
# verrebbero compresse due volte. zswap.enabled=0 lo spegne, come sul kernel Fedora.
info "Riga di comando del kernel: lockdown=integrity e zswap.enabled=0"
grubby --update-kernel=ALL --args="lockdown=integrity zswap.enabled=0"

# Kernel ufficiali rimasti: con la chiave solo nel db si avviano, ma senza driver NVIDIA.
if [ "$CACHY_PLATFORM" = 1 ]; then
  for img in /boot/vmlinuz-*cachyos*; do
    if [ -f "$img" ] && [[ "$img" != *platform* ]]; then
      kver="${img#/boot/vmlinuz-}"
      warn "$kver non ha la patch: tolta la MOK (§7.3) non caricherà il driver NVIDIA. Per rimuoverlo, da un altro kernel: sudo dnf remove 'kernel-cachyos*-${kver%.*}'"
    fi
  done
fi

ok "Kernel CachyOS installato, firmato e predefinito: $(grubby --default-kernel)"
ok "Il kernel Fedora stock NON viene rimosso: resta in GRUB come fallback (§10)."
ok "Dopo il riavvio: cat /sys/kernel/security/lockdown deve mostrare [integrity],"
ok "  cat /sys/module/zswap/parameters/enabled deve mostrare N"
