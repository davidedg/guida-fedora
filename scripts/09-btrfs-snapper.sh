#!/usr/bin/env bash
# Sezione 9: Snapper + grub-btrfs + Btrfs Assistant, con gli hook DNF5 di SysGuides.
# grub-btrfs e SysGuides sono submodule del repo (vendor/), fissati a un commit: lo script non
# scarica codice mentre gira. Fa gli stessi passi di install.sh di SysGuides, che non viene
# lanciato perché clonerebbe grub-btrfs da sé, senza versione fissata.
# Limiti degli snapshot di root (variabili): SNAP_DAILY giornalieri (timeline una volta al
# giorno, niente orari), SNAP_NUMBER pre/post di dnf, SNAP_IMPORTANT importanti (rollback).
# Crea anche i subvolumi per i dati giochi (§1.4) elencati in HOME_SUBVOLS (lib/common.sh).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

SNAP_DAILY="${SNAP_DAILY:-8}"
SNAP_NUMBER="${SNAP_NUMBER:-12}"
SNAP_IMPORTANT="${SNAP_IMPORTANT:-4}"
for v in SNAP_DAILY SNAP_NUMBER SNAP_IMPORTANT; do
  [[ "${!v}" =~ ^[0-9]+$ ]] || die "$v='${!v}' non è un numero"
done

REAL_USER="${SUDO_USER:-$USER}"
[ "$REAL_USER" != root ] || die "Lancia lo script con sudo da utente normale: i subvolumi giochi vanno montati nella sua home."
REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"
[ "$(findmnt -no FSTYPE /)" = btrfs ] || die "/ non è Btrfs (§1.2)."
FS_UUID="$(findmnt -no UUID /)"

SG=../vendor/sysguides-snapper-fedora
GB=../vendor/grub-btrfs
[ -f "$SG/config/snapper.actions" ] && [ -f "$GB/Makefile" ] \
  || die "Submodule mancanti in vendor/: clona il repo con 'git clone --recurse-submodules', oppure lancia 'git submodule update --init' nel repo (§2.1)."

WORKDIR="$(mktemp -d)"
# Punto di mount del livello top, separato da WORKDIR: la pulizia usa solo umount + rmdir
# (mai rm -rf), così un umount fallito non può cancellare nulla nel filesystem.
TOPDIR="$(mktemp -d /tmp/btrfs-top.XXXXXX)"
cleanup() {
  mountpoint -q "$TOPDIR" && umount "$TOPDIR"
  rmdir "$TOPDIR" 2>/dev/null || true
  rm -rf "$WORKDIR"
}
trap cleanup EXIT

info "Pacchetti: Snapper, azioni DNF5, Btrfs Assistant, inotify-tools e make (per grub-btrfs)"
dnf install -y snapper libdnf5-plugin-actions btrfs-assistant inotify-tools make

# --- Snapper ------------------------------------------------------------------------------
info "Configurazioni Snapper root e home"
[ -d /.snapshots ] || snapper -c root create-config /
[ -d /home/.snapshots ] || snapper -c home create-config /home
# Solo le due cartelle, non ricorsivo: dentro ci sono gli snapshot, in sola lettura (a un
# rilancio "restorecon -R" li percorrerebbe tutti, file per file, senza poterli rietichettare).
restorecon -F /.snapshots /home/.snapshots
snapper -c root set-config ALLOW_USERS="$REAL_USER" SYNC_ACL=yes
snapper -c home set-config ALLOW_USERS="$REAL_USER" SYNC_ACL=yes TIMELINE_CREATE=no

# root: un giornaliero per SNAP_DAILY giorni, nessun orario/settimanale/mensile/annuale; gli
# snapshot dnf (pre + post: 2 per transazione) fino a SNAP_NUMBER. Niente quote Btrfs.
info "Limiti di root: $SNAP_DAILY giornalieri, $SNAP_NUMBER di dnf, $SNAP_IMPORTANT importanti"
snapper -c root set-config TIMELINE_CREATE=yes \
  TIMELINE_LIMIT_HOURLY=0 TIMELINE_LIMIT_DAILY="$SNAP_DAILY" TIMELINE_LIMIT_WEEKLY=0 \
  TIMELINE_LIMIT_MONTHLY=0 TIMELINE_LIMIT_QUARTERLY=0 TIMELINE_LIMIT_YEARLY=0 \
  NUMBER_LIMIT="$SNAP_NUMBER" NUMBER_LIMIT_IMPORTANT="$SNAP_IMPORTANT"

# Il timer della timeline è orario: con HOURLY=0 la pulizia toglierebbe gli orari, ma per un'ora
# o due resterebbero. Una volta al giorno; Persistent recupera il giro saltato a PC spento.
TIMER_DROPIN=/etc/systemd/system/snapper-timeline.timer.d/90-fedora-guide.conf
install -Dm644 /dev/stdin "$TIMER_DROPIN" <<'TIMER'
# Generato da scripts/09-btrfs-snapper.sh (§9): un solo snapshot di timeline al giorno.
[Timer]
OnCalendar=
OnCalendar=daily
Persistent=true
TIMER
systemctl daemon-reload

# locate non deve indicizzare gli snapshot.
if [ -f /etc/updatedb.conf ] && grep -q '^PRUNENAMES' /etc/updatedb.conf; then
  grep -q '\.snapshots' /etc/updatedb.conf \
    || sed -i 's|^PRUNENAMES *= *"|PRUNENAMES = ".snapshots |' /etc/updatedb.conf
else
  echo 'PRUNENAMES = ".snapshots"' >> /etc/updatedb.conf
fi

# --- grub-btrfs: snapshot avviabili dal menu di GRUB --------------------------------------
# Si installa da una copia: la configurazione va adattata a Fedora, e il repo (anche su una
# chiavetta in sola lettura) resta intatto.
info "Installo grub-btrfs ($GB)"
cp -r "$GB" "$WORKDIR/grub-btrfs"
sed -i \
  -e 's|^#GRUB_BTRFS_SNAPSHOT_KERNEL_PARAMETERS=.*|GRUB_BTRFS_SNAPSHOT_KERNEL_PARAMETERS="rd.live.overlay.overlayfs=1"|' \
  -e 's|^#GRUB_BTRFS_GRUB_DIRNAME=.*|GRUB_BTRFS_GRUB_DIRNAME="/boot/grub2"|' \
  -e 's|^#GRUB_BTRFS_MKCONFIG=.*|GRUB_BTRFS_MKCONFIG=/usr/bin/grub2-mkconfig|' \
  -e 's|^#GRUB_BTRFS_SCRIPT_CHECK=.*|GRUB_BTRFS_SCRIPT_CHECK=grub2-script-check|' \
  "$WORKDIR/grub-btrfs/config"
make -C "$WORKDIR/grub-btrfs" install
systemctl enable --now grub-btrfsd.service
# Solo il menu: --no-grubenv-update non tocca le variabili di GRUB né le opzioni dei kernel
# nelle voci BLS (lockdown, zswap, … di §10 e §11).
grub2-mkconfig --no-grubenv-update -o /boot/grub2/grub.cfg

# --- Hook DNF5 di SysGuides: snapshot pre/post a ogni transazione (anche da Discover) -------
info "Installo gli hook DNF5 di SysGuides"
install -m 755 "$SG"/scripts/*.sh /usr/local/bin/
restorecon -v /usr/local/bin/snapper-*.sh
install -Dm644 "$SG/config/snapper.actions" /etc/dnf/libdnf5-plugins/actions.d/snapper.actions

systemctl enable --now snapper-timeline.timer snapper-cleanup.timer
systemctl restart snapper-timeline.timer

info "Verifica configurazioni Snapper"
snapper ls || true
snapper -c home ls || true

# Subvolumi dati giochi (§1.4): a livello top (fratelli di root/home, non annidati) e montati
# solo nel percorso della home in cui le app li cercano. Fuori dagli snapshot di root e home,
# un solo percorso per file (etichette SELinux coerenti), nessuna config da cambiare nelle app.
info "Monto il livello top del filesystem Btrfs in $TOPDIR"
mount -o subvolid=5 "UUID=$FS_UUID" "$TOPDIR"

FSTAB_BACKED_UP=0
for entry in $HOME_SUBVOLS; do
  name="${entry%%:*}"
  rel="${entry#*:}"
  if [ -z "$name" ] || [ -z "$rel" ] || [ "$name" = "$entry" ]; then
    warn "Voce HOME_SUBVOLS non valida: '$entry' (formato subvolume:percorso). Saltata."
    continue
  fi
  target="$REAL_HOME/$rel"

  src="$(findmnt --mountpoint "$target" -no SOURCE 2>/dev/null || true)"
  if [ -n "$src" ]; then
    if [[ "$src" == *"[/$name]" ]]; then
      ok "$target già montato dal subvolume $name"
    else
      warn "$target è già un mount point di altro ($src): saltato."
      continue
    fi
  else
    if [ -e "$target" ] && [ ! -d "$target" ]; then
      warn "$target esiste e non è una cartella: saltato."
      continue
    fi
    if [ -d "$target" ] && [ "$(stat -c %i "$target")" = 256 ]; then
      warn "$target è un subvolume annidato (vecchio layout): spostane il contenuto, eliminalo con 'btrfs subvolume delete' e rilancia (§1.4)."
      continue
    fi
    if [ -d "$target" ] && [ -n "$(ls -A "$target")" ]; then
      warn "$target non è vuota: spostane il contenuto altrove, rilancia, poi ricopialo dentro (§1.4). Saltato."
      continue
    fi

    if btrfs subvolume show "$TOPDIR/$name" &>/dev/null; then
      info "Subvolume $name già presente a livello top"
    else
      [ ! -e "$TOPDIR/$name" ] || { warn "$name esiste a livello top ma non è un subvolume: saltato."; continue; }
      info "Creo il subvolume $name a livello top"
      btrfs subvolume create "$TOPDIR/$name"
    fi

    # Creata dall'utente: le cartelle intermedie (es. ~/.local/share/Steam) restano sue.
    sudo -u "$REAL_USER" mkdir -p "$target"

    existing="$(awk -v t="$target" '$1 !~ /^#/ && $2 == t' /etc/fstab)"
    if [ -n "$existing" ]; then
      if [[ "$existing" != *"subvol=$name,"* && "$existing" != *"subvol=$name "* ]]; then
        warn "/etc/fstab ha già una riga per $target con un altro subvolume: saltato."
        continue
      fi
    else
      if [ "$FSTAB_BACKED_UP" -eq 0 ]; then
        cp -a /etc/fstab "/etc/fstab.bkp.$(date +%Y%m%d-%H%M%S)"
        FSTAB_BACKED_UP=1
      fi
      info "Aggiungo a /etc/fstab: $target <- $name"
      printf 'UUID=%s %s btrfs subvol=%s,compress=zstd:1 0 0\n' "$FS_UUID" "$target" "$name" >> /etc/fstab
    fi

    systemctl daemon-reload
    mount "$target" || die "Mount di $target fallito: controlla /etc/fstab."
  fi

  chown "$REAL_USER:$REAL_USER" "$target"
  if [ -z "$(ls -A "$target")" ]; then
    chattr +C "$target" || warn "chattr +C fallito su $target"
  elif ! lsattr -d "$target" | awk '{print $1}' | grep -q C; then
    warn "$target non è vuoto e non ha nodatacow: chattr +C vale solo per i file nuovi."
  fi
  restorecon -R "$target"
done

umount "$TOPDIR"

ok "Snapshot system pronto. I subvolumi dati giochi restano fuori dagli snapshot senza configurazione aggiuntiva."
