#!/usr/bin/env bash
# Sezione 2.4 (opzionale): swap su disco in un subvolume Btrfs dedicato, in aggiunta a zram.
# A differenza di 02a/02b gira sul SISTEMA INSTALLATO, dopo il primo avvio, quando si vuole.
# Crea il subvolume "swap" a livello top (fuori dagli snapshot: un subvolume con uno swapfile
# attivo non si può snapshottare), lo monta in /var/swap e ci crea uno swapfile con
# "btrfs filesystem mkswapfile" (senza copy-on-write né compressione, come richiede Btrfs).
# zram resta lo swap principale (priorità 100): il file su disco entra in gioco solo quando
# zram è pieno. Non abilita l'ibernazione, esclusa dal lockdown (§11).
# Idempotente: rilanciarlo salta i passi già fatti. Per cambiare dimensione vedi §2.4.
# Variabili: SWAP_SIZE (default 16G, suffisso M o G), SWAP_PRIO (default 10, sotto i 100
# di zram).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

SWAP_SIZE="${SWAP_SIZE:-16G}"        # dimensione dello swapfile (suffisso M o G)
SWAP_PRIO="${SWAP_PRIO:-10}"         # più bassa di zram (100): si usa prima zram
SWAP_SUBVOL=swap
SWAP_DIR=/var/swap
SWAP_FILE="$SWAP_DIR/swapfile"

[[ "$SWAP_SIZE" =~ ^[1-9][0-9]*[MmGg]$ ]] || die "SWAP_SIZE='$SWAP_SIZE' non valido (es. 16G, 8192M)"
[[ "$SWAP_PRIO" =~ ^[0-9]+$ ]] && [ "$SWAP_PRIO" -lt 100 ] || die "SWAP_PRIO deve essere un numero sotto 100 (la priorità di zram)"
[ "$(findmnt -no FSTYPE /)" = btrfs ] || die "/ non è Btrfs (§1.2)."
FS_UUID="$(findmnt -no UUID /)"

# Punto di mount del livello top: la pulizia usa solo umount + rmdir, mai rm -rf (come in 09).
TOPDIR="$(mktemp -d /tmp/btrfs-top.XXXXXX)"
cleanup() {
  mountpoint -q "$TOPDIR" && umount "$TOPDIR"
  rmdir "$TOPDIR" 2>/dev/null || true
}
trap cleanup EXIT

FSTAB_BACKED_UP=0
fstab_backup() {
  [ "$FSTAB_BACKED_UP" -eq 1 ] && return 0
  cp -a /etc/fstab "/etc/fstab.bkp.$(date +%Y%m%d-%H%M%S)"
  FSTAB_BACKED_UP=1
}

# --- Subvolume a livello top, montato in /var/swap ---------------------------------------
src="$(findmnt --mountpoint "$SWAP_DIR" -no SOURCE 2>/dev/null || true)"
if [ -n "$src" ]; then
  [[ "$src" == *"[/$SWAP_SUBVOL]" ]] || die "$SWAP_DIR è già un mount point di altro ($src)"
  ok "$SWAP_DIR già montato dal subvolume $SWAP_SUBVOL"
else
  if [ -e "$SWAP_DIR" ]; then
    [ -d "$SWAP_DIR" ] || die "$SWAP_DIR esiste e non è una cartella"
    [ -z "$(ls -A "$SWAP_DIR")" ] || die "$SWAP_DIR non è vuota: spostane il contenuto e rilancia"
  fi

  info "Monto il livello top del filesystem Btrfs in $TOPDIR"
  mount -o subvolid=5 "UUID=$FS_UUID" "$TOPDIR"
  if btrfs subvolume show "$TOPDIR/$SWAP_SUBVOL" &>/dev/null; then
    info "Subvolume $SWAP_SUBVOL già presente a livello top"
  else
    [ ! -e "$TOPDIR/$SWAP_SUBVOL" ] || die "$SWAP_SUBVOL esiste a livello top ma non è un subvolume"
    info "Creo il subvolume $SWAP_SUBVOL a livello top"
    btrfs subvolume create "$TOPDIR/$SWAP_SUBVOL"
  fi
  umount "$TOPDIR"

  install -d -m 700 "$SWAP_DIR"
  existing="$(awk -v t="$SWAP_DIR" '$1 !~ /^#/ && $2 == t' /etc/fstab)"
  if [ -n "$existing" ]; then
    [[ "$existing" == *"subvol=$SWAP_SUBVOL,"* || "$existing" == *"subvol=$SWAP_SUBVOL "* ]] \
      || die "/etc/fstab ha già una riga per $SWAP_DIR con un altro subvolume"
  else
    fstab_backup
    info "Aggiungo a /etc/fstab: $SWAP_DIR <- $SWAP_SUBVOL"
    # Stesse opzioni degli altri subvolumi: compress vale per tutto il filesystem. Lo swapfile
    # resta comunque non compresso, perché è nodatacow.
    printf 'UUID=%s %s btrfs subvol=%s,compress=zstd:1 0 0\n' "$FS_UUID" "$SWAP_DIR" "$SWAP_SUBVOL" >> /etc/fstab
  fi
  systemctl daemon-reload
  mount "$SWAP_DIR" || die "Mount di $SWAP_DIR fallito: controlla /etc/fstab."
fi
chmod 700 "$SWAP_DIR"

# --- Swapfile -----------------------------------------------------------------------------
if [ -e "$SWAP_FILE" ]; then
  ok "$SWAP_FILE esiste già ($(du -h --apparent-size "$SWAP_FILE" | cut -f1)): non lo ricreo"
else
  info "Creo lo swapfile da $SWAP_SIZE"
  btrfs filesystem mkswapfile --size "$SWAP_SIZE" "$SWAP_FILE"
fi

# SELinux: nessun percorso riceve da solo il tipo swapfile_t (qui sarebbe var_t).
info "Etichetta SELinux swapfile_t su $SWAP_FILE"
command -v semanage >/dev/null || dnf install -y policycoreutils-python-utils
semanage fcontext -a -t swapfile_t "$SWAP_FILE" 2>/dev/null \
  || semanage fcontext -m -t swapfile_t "$SWAP_FILE"
restorecon -RF "$SWAP_DIR"

existing="$(awk -v f="$SWAP_FILE" '$1 !~ /^#/ && $1 == f' /etc/fstab)"
if [ -z "$existing" ]; then
  fstab_backup
  info "Aggiungo lo swapfile a /etc/fstab (priorità $SWAP_PRIO)"
  printf '%s none swap defaults,pri=%s 0 0\n' "$SWAP_FILE" "$SWAP_PRIO" >> /etc/fstab
  systemctl daemon-reload
fi

active="$(swapon --show=NAME --noheadings)"
if grep -qxF "$SWAP_FILE" <<<"$active"; then
  ok "Swapfile già attivo"
else
  info "Attivo lo swapfile"
  swapon --priority "$SWAP_PRIO" "$SWAP_FILE"
fi

swapon --show
ok "Swap su disco attivo in $SWAP_FILE. zram resta lo swap principale."
warn "Escludi $SWAP_DIR da qualunque backup per percorso (§15)."
