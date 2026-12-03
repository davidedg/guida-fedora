#!/usr/bin/env bash
# Helper condivisi per gli script di scripts/. Sourced dagli altri script, non eseguito direttamente.

set -euo pipefail

# Nome dello script che ha caricato questo file. Gli script fanno "cd" nella propria cartella
# prima di "source lib/common.sh", quindi il file sta nella cartella corrente.
FG_SCRIPT="$(basename "${BASH_SOURCE[1]:-$0}")"

# --help / -h: stampa il commento d'intestazione dello script ed esce, prima di ogni controllo
# o modifica. common.sh è caricato con "source" senza argomenti, quindi vede quelli dello script.
case "${1:-}" in
  -h|--help)
    sed -n '2,${/^#/!q;s/^# \{0,1\}//;p}' "$FG_SCRIPT"
    exit 0
    ;;
esac

# Colori solo su un terminale e senza NO_COLOR (https://no-color.org): i log salvati su file
# restano leggibili.
FG_COLOR=1
if [ -n "${NO_COLOR:-}" ] || [ ! -t 1 ]; then FG_COLOR=0; fi

# fg_say <colore ANSI> <etichetta> <priorità syslog> <messaggio…>: stampa la riga e la scrive
# anche nel journal (journalctl -t fedora-guide), con il nome dello script. Senza journal
# (container, chroot) logger fallisce in silenzio.
fg_say() {
  local color="$1" label="$2" prio="$3"; shift 3
  if [ "$FG_COLOR" = 1 ]; then
    printf '\033[%sm[%s]\033[0m %s\n' "$color" "$label" "$*"
  else
    printf '[%s] %s\n' "$label" "$*"
  fi
  logger -t fedora-guide -p "user.$prio" -- "$FG_SCRIPT: [$label] $*" 2>/dev/null || true
}

info()  { fg_say '1;34' INFO info "$@"; }
ok()    { fg_say '1;32' ' OK ' notice "$@"; }
warn()  { fg_say '1;33' WARN warning "$@"; }
die()   { fg_say '1;31' FAIL err "$@" >&2; exit 1; }

# Nel journal anche l'avvio, con l'utente reale: "quale script è girato quando".
logger -t fedora-guide -p user.notice -- "$FG_SCRIPT: avvio (utente ${SUDO_USER:-${USER:-?}})" 2>/dev/null || true

require_root() {
  [ "$(id -u)" -eq 0 ] || die "Questo script richiede sudo/root."
}

confirm() {
  local prompt="${1:-Procedere?}"
  read -r -p "$prompt [y/N] " reply
  [[ "$reply" =~ ^[Yy]$ ]]
}

pkg_installed() {
  rpm -q "$1" &>/dev/null
}

# Remote Flathub di sistema attivo (§16.0.1). Fedora ne preinstalla uno spento (pacchetto
# fedora-flathub-remote): "remote-add --if-not-exists" lo trova già presente e lo lascia
# spento ("Can't fetch summary from disabled remote"), quindi va anche abilitato.
flathub_ensure() {
  flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
  flatpak remote-modify --enable flathub
}

# Installa da Flathub (a livello di sistema) le app indicate.
flathub_install() {
  flathub_ensure
  flatpak install -y flathub "$@"
}

# Id dnf del COPR owner/progetto, come lo scrive "dnf copr enable".
copr_repo_id() {
  echo "copr:copr.fedorainfracloud.org:${1/\//:}"
}

# Limita il repository $1 ai soli pacchetti indicati (nomi o glob, §6): così un COPR non può
# sostituire con una sua build un pacchetto Fedora, nemmeno in futuro. dnf5 scrive
# includepkgs in /etc/dnf/repos.override.d, che sopravvive alla riscrittura del .repo.
# Uso: repo_limit <id-repo> <pacchetto>...
repo_limit() {
  local repo="$1"; shift
  local IFS=,
  dnf config-manager setopt "$repo.includepkgs=$*"
}

# Subvolumi Btrfs della home (dati giochi, cache shader NVIDIA, AppImage, §1.4): l'elenco sta in
# configs/btrfs/home-subvolumes.conf (righe "<subvolume> <percorso relativo alla home> [nocow]").
# home_subvols_load lo legge e riempie HOME_SUBVOL_NAMES, HOME_SUBVOL_PATHS e HOME_SUBVOL_NOCOW
# (1 se la riga ha "nocow", altrimenti 0; stesso indice); si ferma con die su una riga non
# valida, così 02d (creazione, §2.5), i backup (§15) e 99-verify.sh vedono sempre la stessa lista.
HOME_SUBVOLS_CONF=../configs/btrfs/home-subvolumes.conf   # relativo a scripts/ (cd negli script)
home_subvols_load() {
  local line name rel attr extra n=0
  HOME_SUBVOL_NAMES=() HOME_SUBVOL_PATHS=() HOME_SUBVOL_NOCOW=()
  [ -r "$HOME_SUBVOLS_CONF" ] || die "Manca $HOME_SUBVOLS_CONF (elenco dei subvolumi della home, §1.4)."
  while IFS= read -r line || [ -n "$line" ]; do
    n=$((n + 1))
    line="${line%%#*}"
    read -r name rel attr extra <<<"$line" || true
    [ -n "$name" ] || continue
    [[ -n "$rel" && -z "$extra" && ( -z "$attr" || "$attr" == nocow ) && "$name" =~ ^[A-Za-z0-9._-]+$ && "$name" != . && "$name" != .. \
       && "$rel" != /* && "/$rel/" != */../* && "/$rel/" != */./* ]] \
      || die "$HOME_SUBVOLS_CONF, riga $n non valida: '$line' (formato: <subvolume> <percorso relativo alla home> [nocow])"
    HOME_SUBVOL_NAMES+=("$name")
    HOME_SUBVOL_PATHS+=("${rel%/}")
    if [ "$attr" = nocow ]; then HOME_SUBVOL_NOCOW+=(1); else HOME_SUBVOL_NOCOW+=(0); fi
  done < "$HOME_SUBVOLS_CONF"
  [ "${#HOME_SUBVOL_NAMES[@]}" -gt 0 ] || warn "$HOME_SUBVOLS_CONF non elenca nessun subvolume."
}

# Percorso, dal livello top del filesystem, del subvolume $2 dell'utente $1: users/<utente>/<nome>.
# Un subvolume per utente, così due utenti non montano mai gli stessi dati (§1.4). "users" e
# "users/<utente>" sono cartelle normali del livello top, fuori da root e home come i subvolumi.
home_subvol_path() {
  [[ "$1" =~ ^[A-Za-z0-9._-]+$ && "$1" != . && "$1" != .. ]] || die "Nome utente non valido per un subvolume: '$1'"
  printf 'users/%s/%s\n' "$1" "$2"
}

# Mount point dei subvolumi della home di TUTTI gli utenti (da escludere dai backup, §15): le
# righe di /etc/fstab che montano users/<utente>/<nome>. Se 02d non è ancora stato lanciato,
# quelli previsti dall'elenco per l'utente che lancia sudo.
home_subvol_targets() {
  local found rel
  found="$(awk '$1 !~ /^#/ && $3 == "btrfs" && $4 ~ /(^|,)subvol=\/?users\// {print $2}' /etc/fstab)"
  if [ -n "$found" ]; then
    printf '%s\n' "$found"
  else
    home_subvols_load
    for rel in "${HOME_SUBVOL_PATHS[@]}"; do printf '/home/%s/%s\n' "${SUDO_USER:-$USER}" "$rel"; done
  fi
}

# Chiave MOK (§7): creata da 02b, usata da DKMS per i moduli NVIDIA e dall'hook di firma
# del kernel CachyOS (§11).
MOK_DIR=/var/lib/dkms

# Vero se il certificato MOK ($1, default $MOK_DIR/mok.pub) è registrato in shim.
# Niente "mokutil | grep -q": mokutil --test-key esce con 1 proprio quando la chiave è già
# registrata e, con pipefail, la pipe risulterebbe falsa.
mok_enrolled() {
  local out
  out="$(mokutil --test-key "${1:-$MOK_DIR/mok.pub}" 2>&1 || true)"
  [[ "$out" == *"already enrolled"* ]]
}

# CN del certificato MOK: è il "signer" atteso nei moduli firmati da DKMS.
mok_cn() {
  openssl x509 -inform DER -in "$MOK_DIR/mok.pub" -noout -subject -nameopt multiline 2>/dev/null \
    | sed -n 's/^ *commonName *= *//p'
}

# Verifica (sola lettura) il modulo nvidia del kernel $1: presente, variante open
# ("Dual MIT/GPL", l'unica di dkms-nvidia, §10) e firmato con la MOK. Ritorna 1 se no.
nvidia_module_check() {
  local kver="$1" lic signer cn
  lic="$(modinfo -k "$kver" -F license nvidia 2>/dev/null || true)"
  signer="$(modinfo -k "$kver" -F signer nvidia 2>/dev/null || true)"
  cn="$(mok_cn)"
  if [ "$lic" != "Dual MIT/GPL" ]; then
    warn "$kver: modulo nvidia assente o non open (license='${lic:-nessuno}')"
    return 1
  fi
  if [ -z "$cn" ] || [ "$signer" != "$cn" ]; then
    warn "$kver: modulo nvidia firmato da '${signer:-nessuno}', atteso '${cn:-?}' (MOK §7)"
    return 1
  fi
  ok "$kver: modulo nvidia open, firmato MOK"
}

# Compila il modulo NVIDIA (dkms-nvidia) per il kernel $1 se manca, poi lo verifica.
# Serve perché uno scriptlet DKMS fallito non fa fallire la transazione dnf (§10).
nvidia_dkms_ensure() {
  local kver="$1" ver
  ver="$(rpm -q dkms-nvidia --qf '%{version}' 2>/dev/null)" \
    || { warn "dkms-nvidia non installato (scripts/10-nvidia-driver.sh)"; return 1; }
  if [ ! -e "/lib/modules/$kver/build" ]; then
    warn "$kver: header del kernel mancanti (kernel-devel / kernel-cachyos-devel-matched)"
    return 1
  fi
  if ! dkms status -m nvidia -v "$ver" -k "$kver" 2>/dev/null | grep -q ': installed'; then
    info "Compilo il modulo NVIDIA $ver per $kver"
    dkms install -m nvidia -v "$ver" -k "$kver" \
      || { warn "$kver: build DKMS fallita (/var/lib/dkms/nvidia/$ver/build/make.log)"; return 1; }
  fi
  nvidia_module_check "$kver"
}
