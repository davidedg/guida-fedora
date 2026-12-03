#!/usr/bin/env bash
# Sezione 2.5: subvolumi Btrfs della home (§1.4), elencati in configs/btrfs/home-subvolumes.conf
# (subvolume e percorso relativo alla home; oggi games -> ~/Games,
# steam -> ~/.local/share/Steam/steamapps, nvcache -> ~/.cache/nvidia e appimages -> ~/AppImages).
# Come 02c gira sul SISTEMA INSTALLATO, dopo il primo avvio (l'utente nasce con plasma-setup), e
# prima del driver NVIDIA (§10: crea ~/.cache/nvidia al primo login), di Gear Lever (§16.9), di
# Steam e dei launcher (§50).
# Ogni subvolume sta sotto il livello top, in users/<utente>/<nome> (fuori da root e home, non
# annidato), quindi fuori dagli snapshot di Snapper (§9), ed è montato via fstab solo nel percorso
# della home in cui l'app lo cerca: nessuna config da cambiare nelle app, un solo percorso per file
# (SELinux coerente). Un gruppo di subvolumi per utente: per un altro utente si rilancia lo script
# con sudo da quell'utente.
# Le voci marcate "nocow" ricevono, da vuote, chattr +C (niente copy-on-write: file grandi
# riscritti spesso).
# Idempotente: i percorsi già montati vengono saltati, quelli con dati dentro segnalati e non
# toccati. fstab viene copiato in fstab.bkp.<data> prima di aggiungere righe.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

REAL_USER="${SUDO_USER:-$USER}"
[ "$REAL_USER" != root ] || die "Lancia lo script con sudo da utente normale: i subvolumi vanno montati nella sua home."
REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"
[ "$(findmnt -no FSTYPE /)" = btrfs ] || die "/ non è Btrfs (§1.2)."
FS_UUID="$(findmnt -no UUID /)"
home_subvols_load

# Punto di mount del livello top: la pulizia usa solo umount + rmdir, mai rm -rf, così un
# umount fallito non può cancellare nulla nel filesystem.
TOPDIR="$(mktemp -d /tmp/btrfs-top.XXXXXX)"
cleanup() {
  mountpoint -q "$TOPDIR" && umount "$TOPDIR"
  rmdir "$TOPDIR" 2>/dev/null || true
}
trap cleanup EXIT

info "Monto il livello top del filesystem Btrfs in $TOPDIR"
mount -o subvolid=5 "UUID=$FS_UUID" "$TOPDIR"

FSTAB_BACKED_UP=0
for i in "${!HOME_SUBVOL_NAMES[@]}"; do
  name="$(home_subvol_path "$REAL_USER" "${HOME_SUBVOL_NAMES[i]}")"
  target="$REAL_HOME/${HOME_SUBVOL_PATHS[i]}"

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
      info "Subvolume $name già presente sotto il livello top"
    else
      [ ! -e "$TOPDIR/$name" ] || { warn "$name esiste sotto il livello top ma non è un subvolume: saltato."; continue; }
      info "Creo il subvolume $name sotto il livello top"
      mkdir -p "$(dirname "$TOPDIR/$name")"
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
  if [ "${HOME_SUBVOL_NOCOW[i]}" -eq 1 ]; then
    if [ -z "$(ls -A "$target")" ]; then
      chattr +C "$target" || warn "chattr +C fallito su $target"
    elif ! lsattr -d "$target" | awk '{print $1}' | grep -q C; then
      warn "$target non è vuoto e non ha nodatacow: chattr +C vale solo per i file nuovi."
    fi
  fi
  restorecon -R "$target"
done

umount "$TOPDIR"

ok "Subvolumi della home pronti: fuori dagli snapshot e da escludere dai backup per percorso (§15)."
