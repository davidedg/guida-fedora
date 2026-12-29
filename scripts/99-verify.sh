#!/usr/bin/env bash
# Sezione 99: checklist di verifica finale. Solo lettura, ma va lanciato con sudo: alcuni
# controlli leggono file riservati a root (firma dei kernel, parametri del modulo NVIDIA).
# Tre esiti:
#   [ OK ]  come lo lasciano gli script della guida;
#   [ERR ]  il sistema è diverso da come lo lasciano gli script: contato, uscita 1;
#   [NOTA]  da guardare, ma non è un guasto (riavvio in sospeso, .rpmnew, unità utente…).
# I componenti opzionali (swap su disco, portachiavi KeePassXC, gaming, virtualizzazione, font) si controllano solo
# se installati; la sezione NVIDIA solo se c'è una scheda NVIDIA (sulla VM di prova no).
# Uscita compatta: VERBOSE=1 aggiunge l'output completo dei comandi (lsblk, nvidia-smi, …).
# Variabili: VERBOSE=1; REGION_LOCALE e TIME_LOCALE se 04 è stato lanciato con valori
# diversi dai default.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1
source lib/common.sh
set +e   # common.sh attiva -e: qui ogni controllo fallito va segnalato, non deve fermare la checklist
require_root

VERBOSE="${VERBOSE:-0}"
REGION_LOCALE="${REGION_LOCALE:-it_IT.UTF-8}"   # stessi default di 04-locale.sh
TIME_LOCALE="${TIME_LOCALE:-en_GB.UTF-8}"
REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"

FAILS=0
fail() { fg_say '1;31' 'ERR ' err "$@"; FAILS=$((FAILS + 1)); }
note() { fg_say '1;35' NOTA notice "$@"; }
section() {
  echo
  if [ "$FG_COLOR" = 1 ]; then printf '\033[1;36m== %s ==\033[0m\n' "$*"; else printf '== %s ==\n' "$*"; fi
}
# Output completo di un comando, solo con VERBOSE=1.
raw() { [ "$VERBOSE" = 1 ] || return 0; "$@"; }

# nvidia_module_check (common.sh) stampa da solo OK o WARN: qui il WARN diventa errore o nota.
nv_check() {   # nv_check <kver> fail|note [quiet: niente riga OK]
  local out
  if out="$(nvidia_module_check "$1")"; then
    [ "${3:-}" = quiet ] || echo "$out"
  else
    out="${out#*\[0m }"   # prefisso "[WARN] " con i colori…
    out="${out#\[*\] }"    # …e senza
    "$2" "$out"
    return 1
  fi
}

nvidia_gpu_present() {   # una scheda video (classe PCI 0x03xxxx) di NVIDIA (vendor 0x10de)
  local d
  for d in /sys/bus/pci/devices/*; do
    [ "$(cat "$d/vendor" 2>/dev/null)" = 0x10de ] && [[ "$(cat "$d/class" 2>/dev/null)" == 0x03* ]] && return 0
  done
  return 1
}

# Kernel installati: le directory di /lib/modules con un vmlinuz (non i residui di moduli).
KERNELS=()
for d in /lib/modules/*/; do
  [ -e "${d}vmlinuz" ] && KERNELS+=("$(basename "$d")")
done
RUNNING="$(uname -r)"
# grubby restituisce il percorso visto da GRUB: senza /boot separata è /root/boot/vmlinuz-<k>
# (il subvolume root, §1.2), quindi si tiene solo ciò che segue "vmlinuz-".
DEFAULT="$(grubby --default-kernel 2>/dev/null)"; DEFAULT="${DEFAULT##*/vmlinuz-}"
# Con il COPR di §11.B il predefinito è l'ultimo kernel con la patch "platform keyring": lo dice
# l'azione DNF5 scritta da 11.
CACHY_RE=cachy; CACHY_PLATFORM=0
if grep -qsF 'cachy.*platform' /etc/dnf/libdnf5-plugins/actions.d/cachy-default.actions; then
  CACHY_RE='cachy.*platform'; CACHY_PLATFORM=1
fi
CACHY_LATEST="$(printf '%s\n' "${KERNELS[@]}" | grep "$CACHY_RE" | sort -V | tail -n1)"

# ------------------------------------------------------------------------------------------
section "Btrfs e mount (§1.2, §1.3)"
raw lsblk -f
[ "$(findmnt -no FSTYPE /)" = btrfs ] && ok "/ è Btrfs ($(findmnt -no SOURCE /))" \
  || fail "/ non è Btrfs (§1.2)"
[ -z "$(findmnt -no TARGET /boot 2>/dev/null)" ] && ok "Nessuna /boot separata: il kernel è negli snapshot" \
  || fail "/boot è un mount separato (§1.2 prevede il kernel nel subvolume root)"
# Ogni riga di fstab montata, saltando swap e mount su richiesta (noauto, automount).
n_mounts=0
while read -r _src dst fstype opts _rest; do
  case "$dst" in ""|none|swap) continue ;; esac
  [ "$fstype" = swap ] && continue
  case ",$opts," in *,noauto,*|*,x-systemd.automount,*) continue ;; esac
  dst="${dst//\\040/ }"   # fstab scrive gli spazi come \040
  if findmnt --mountpoint "$dst" >/dev/null 2>&1; then
    n_mounts=$((n_mounts + 1))
  else
    fail "$dst è in /etc/fstab ma non è montato (sudo mount $dst per vedere l'errore)"
  fi
done < <(grep -Ev '^[[:space:]]*(#|$)' /etc/fstab)
ok "$n_mounts voci di /etc/fstab montate"

section "Snapper (§9)"
for cfg in root home; do
  if [ ! -f "/etc/snapper/configs/$cfg" ]; then
    fail "Configurazione Snapper '$cfg' assente (sudo bash scripts/09-btrfs-snapper.sh)"
  elif list="$(snapper --csvout --no-headers -c "$cfg" list --columns number 2>/dev/null)"; then
    n="$(grep -cv '^0$' <<<"$list")"   # lo snapshot 0 è lo stato corrente, non uno snapshot
    ok "Snapper '$cfg': $n snapshot"
  else
    fail "snapper -c $cfg list non risponde (snapperd?)"
  fi
done
raw snapper ls

section "Subvolumi della home (§2.5)"
home_subvols_load
for i in "${!HOME_SUBVOL_NAMES[@]}"; do
  name="$(home_subvol_path "$REAL_USER" "${HOME_SUBVOL_NAMES[i]}")"
  target="$REAL_HOME/${HOME_SUBVOL_PATHS[i]}"
  src="$(findmnt --mountpoint "$target" -no SOURCE 2>/dev/null)"
  if [[ "$src" != *"[/$name]" ]]; then
    fail "$target non è montato dal subvolume $name (sudo bash scripts/02d-home-subvolumes.sh)"
  elif [ "${HOME_SUBVOL_NOCOW[i]}" -eq 0 ]; then
    ok "$target <- $name"
  elif lsattr -d "$target" 2>/dev/null | awk '{print $1}' | grep -q C; then
    ok "$target <- $name (nodatacow)"
  else
    fail "$target <- $name, ma senza nodatacow (chattr +C)"
  fi
done

section "Swap (§2.4)"
raw swapon --show
active="$(swapon --show=NAME,PRIO --noheadings)"
if grep -q '^/dev/zram' <<<"$active"; then
  ok "zram attivo: $(grep '^/dev/zram' <<<"$active" | head -n1 | tr -s ' ' | sed 's/ / priorità /')"
else
  fail "zram non attivo (zram-generator-defaults)"
fi
# Lo swap su disco è opzionale: si controlla solo se fstab lo prevede.
if grep -q '^/var/swap/swapfile[[:space:]]' /etc/fstab 2>/dev/null; then
  if grep -q '^/var/swap/swapfile[[:space:]]' <<<"$active"; then
    ok "Swapfile attivo: $(grep '^/var/swap/swapfile' <<<"$active" | tr -s ' ' | sed 's/ / priorità /')"
  else
    fail "Swapfile /var/swap/swapfile in fstab ma non attivo (sudo bash scripts/02c-swap-subvolume.sh)"
  fi
fi

section "Secure Boot, chiave personale e SELinux (§7)"
sb="$(mokutil --sb-state 2>/dev/null)"
[[ "$sb" == *"SecureBoot enabled"* ]] && ok "Secure Boot attivo" \
  || fail "Secure Boot non attivo: ${sb:-mokutil non disponibile}"
key_mok=0; key_db=0
mok_enrolled && key_mok=1
key_in_db && key_db=1
case "$key_mok$key_db" in
  10) ok "Chiave personale registrata come MOK" ;;
  01) ok "Chiave personale registrata nel db del firmware" ;;
  11) ok "Chiave personale registrata sia come MOK sia nel db" ;;
  *) fail "Chiave personale $MOK_DIR/mok.pub non registrata o assente (dopo un aggiornamento del BIOS: §7.1)" ;;
esac
# Chiavi Microsoft 2023 nel firmware (§7.2): lo shim attuale ha anche la firma 2011, quindi
# per ora mancarle non è un guasto.
if [[ "$sb" == *"SecureBoot enabled"* ]]; then
  kek="$(mokutil --kek 2>/dev/null)"; db="$(mokutil --db 2>/dev/null)"
  missing=()
  [[ "$kek" == *"Microsoft Corporation KEK 2K CA 2023"* ]] || missing+=("KEK 2023")
  [[ "$db" == *"Microsoft UEFI CA 2023"* ]] || missing+=("UEFI CA 2023")
  if [ "${#missing[@]}" -eq 0 ]; then
    ok "Firmware con le chiavi Microsoft 2023 (KEK e UEFI CA)"
  else
    note "Firmware senza ${missing[*]}: arrivano con fwupdmgr update, il BIOS o Windows Update (§7.2)"
  fi
fi
selinux="$(getenforce 2>/dev/null)"
[ "$selinux" = Enforcing ] && ok "SELinux Enforcing" || fail "SELinux: ${selinux:-non disponibile} (atteso Enforcing)"

section "Sistema (§3)"
inst="$(cat /proc/sys/fs/inotify/max_user_instances 2>/dev/null || echo 0)"
[ "$inst" -ge 256 ] && ok "Istanze inotify per utente: $inst" \
  || fail "Istanze inotify per utente: $inst (attese almeno 256, sudo bash scripts/03-first-boot.sh)"
# Nota e non errore: spegnerla a caldo per un debug è un uso previsto (§3.2).
ptrace="$(cat /proc/sys/kernel/yama/ptrace_scope 2>/dev/null || echo 0)"
[ "$ptrace" -ge 1 ] && ok "Protezione da ptrace attiva: ptrace_scope=$ptrace" \
  || note "Protezione da ptrace spenta (sudo sysctl kernel.yama.ptrace_scope=1, §3.2)"

section "Orologio (§1.1)"
# Dual boot: Fedora e Windows leggono lo stesso orologio hardware, entrambi in UTC.
case "$(timedatectl show -p LocalRTC --value 2>/dev/null)" in
  no)  ok "Orologio hardware in UTC" ;;
  yes) fail "Orologio hardware in ora locale (sudo timedatectl set-local-rtc 0; Windows: RealTimeIsUniversal, §1.1)" ;;
  *)   fail "Impostazione dell'orologio hardware non leggibile (timedatectl)" ;;
esac

section "Formati regionali (§4)"
raw localectl status
loc="$(localectl status 2>/dev/null)"
bad=()
for v in LC_NUMERIC LC_TIME LC_MONETARY LC_MEASUREMENT LC_PAPER LC_NAME LC_ADDRESS LC_TELEPHONE; do
  want="$REGION_LOCALE"; [ "$v" = LC_TIME ] && want="$TIME_LOCALE"
  [[ "$loc" == *"$v=$want"* ]] || bad+=("$v")
done
[ "${#bad[@]}" -eq 0 ] && ok "Formati $REGION_LOCALE, date $TIME_LOCALE" \
  || fail "Formati di sistema diversi dall'atteso per: ${bad[*]} (sudo bash scripts/04-locale.sh)"

section "Portachiavi KeePassXC per Brave Origin (§5.1.1)"
if [ ! -e "$REAL_HOME/.config/systemd/user/keepassxc-secret-service.service" ]; then
  note "Istanza dedicata di KeePassXC non installata: sezione saltata"
else
  if [ -s "$REAL_HOME/.local/share/keepassxc/secret-service.kdbx" ]; then
    ok "Database del Secret Service presente"
  else
    fail "Manca ~/.local/share/keepassxc/secret-service.kdbx: non aprire Brave Origin, ripristinalo da un backup (§5.1.1)"
  fi
  if ! pkg_installed brave-origin; then
    note "Brave Origin non installato"
  elif grep -qs -- '^Exec=.*--password-store=gnome-libsecret' "$REAL_HOME/.local/share/applications/brave-origin.desktop"; then
    ok "Brave Origin usa il Secret Service"
  else
    fail "Brave Origin non usa ancora KeePassXC (esci, rientra e rilancia sudo bash scripts/05-base-software--keepassxc-secrets.sh)"
  fi
  # Nessun proprietario va bene: D-Bus avvia l'istanza dedicata alla prima richiesta.
  ss_owner="$(runuser -u "$REAL_USER" -- env XDG_RUNTIME_DIR="/run/user/$(id -u "$REAL_USER")" \
    busctl --user --no-legend list 2>/dev/null | awk '$1 == "org.freedesktop.secrets" && $2 != "-" {print $3}')"
  case "$ss_owner" in
    ""|keepassxc) ok "Secret Service: ${ss_owner:-non attivo, parte su richiesta}" ;;
    *) fail "Il Secret Service è in mano a $ss_owner invece che a KeePassXC (§5.1.1)" ;;
  esac
fi

section "Repository e codec (§6)"
rpm -q rpmfusion-free-release rpmfusion-nonfree-release >/dev/null 2>&1 \
  && fail "RPM Fusion installato: incompatibile con negativo17" || ok "RPM Fusion assente"
tp="$(fedora-third-party query 2>/dev/null)"
[[ "$tp" == *disabled* ]] && ok "Repository di terze parti Fedora disattivati" \
  || fail "Repository di terze parti Fedora: ${tp:-stato sconosciuto} (atteso disabled)"
grep -A3 '^\[fedora-multimedia\]' /etc/dnf/repos.override.d/*.repo 2>/dev/null | grep -q excludepkgs \
  && ok "fedora-multimedia con excludepkgs" \
  || fail "fedora-multimedia senza excludepkgs (akmod-nvidia,kmod-nvidia,mesa*)"
vendor="$(rpm -q ffmpeg --qf '%{vendor}' 2>/dev/null)"
[ "$vendor" = negativo17.org ] && ok "ffmpeg $(rpm -q ffmpeg --qf '%{version}') da negativo17" \
  || fail "ffmpeg: ${vendor:-non installato} (atteso negativo17.org)"
rpm -qa 'mesa-*' --qf '%{vendor}\n' | grep -q negativo17 \
  && fail "Mesa da negativo17 (attesa quella Fedora)" || ok "Mesa di Fedora"
pkg_installed akmod-nvidia && fail "akmod-nvidia installato (deve esserci solo dkms-nvidia)"
# Ogni COPR attivo limitato ai propri pacchetti (includepkgs, §6): vale anche per un .repo
# che modifichi a mano, perché si cercano entrambe le cartelle.
repo_has_includepkgs() {
  awk -v s="[$1]" '$0 == s {f = 1; next} /^\[/ {f = 0} f && /^includepkgs[[:space:]]*=/ {found = 1} END {exit !found}' \
    /etc/dnf/repos.override.d/*.repo /etc/yum.repos.d/*.repo 2>/dev/null
}
n_copr=0; n_open=0
for r in $(dnf -q repolist --enabled 2>/dev/null | awk 'NR > 1 && $1 ~ /^copr:/ {print $1}'); do
  n_copr=$((n_copr + 1))
  if ! repo_has_includepkgs "$r"; then
    n_open=$((n_open + 1))
    fail "COPR $r senza includepkgs: può sostituire pacchetti Fedora (§6)"
  fi
done
[ "$n_copr" -gt 0 ] && [ "$n_open" -eq 0 ] && ok "COPR attivi: $n_copr, tutti limitati con includepkgs"

section "GPU NVIDIA (§10)"
if ! nvidia_gpu_present; then
  note "Nessuna scheda NVIDIA: sezione saltata"
else
  raw nvidia-smi
  raw dkms status
  gpu="$(nvidia-smi --query-gpu=name,driver_version --format=csv,noheader 2>/dev/null | head -n1)"
  [ -n "$gpu" ] && ok "nvidia-smi: $gpu" || fail "nvidia-smi non risponde"
  nv_check "$RUNNING" fail
  # Il prossimo avvio: il kernel predefinito in GRUB (non il più recente per numero: lo sceglie
  # cachy-default.actions, §11). Se il modulo manca dkms.service lo compila al boot, ma meglio
  # saperlo e vedere gli errori prima.
  if [ -n "$DEFAULT" ] && [ "$DEFAULT" != "$RUNNING" ]; then
    if ! nv_check "$DEFAULT" fail; then
      if [ -e "/lib/modules/$DEFAULT/build" ]; then
        echo "       $DEFAULT è il prossimo avvio: compila ora con sudo dkms autoinstall -k $DEFAULT"
      else
        echo "       $DEFAULT è il prossimo avvio, senza header: installa kernel-devel / kernel-cachyos-devel-matched"
      fi
    fi
  fi
  # Gli altri kernel: solo quelli con gli header, gli unici per cui DKMS può compilare.
  for k in "${KERNELS[@]}"; do
    [ "$k" = "$RUNNING" ] || [ "$k" = "$DEFAULT" ] && continue
    [ -e "/lib/modules/$k/build" ] || continue
    nv_check "$k" note quiet || true
  done
  # Driver caricato diverso da quello su disco: aggiornato, ma non ancora riavviato.
  loaded="$(cat /sys/module/nvidia/version 2>/dev/null)"
  ondisk="$(modinfo -k "$RUNNING" -F version nvidia 2>/dev/null)"
  if [ -n "$loaded" ] && [ -n "$ondisk" ] && [ "$loaded" != "$ondisk" ]; then
    note "Driver NVIDIA caricato $loaded, installato $ondisk: riavvio in sospeso"
  fi
  lsmod | grep -q '^nvidia_drm' && ok "nvidia_drm caricato" || fail "nvidia_drm non caricato (desktop su simpledrm?)"
  grep -q 'rd.driver.blacklist=nouveau' /proc/cmdline && ok "nouveau escluso dall'initramfs" \
    || fail "rd.driver.blacklist=nouveau assente da /proc/cmdline"
  # Sospensione (§10): il modulo salva la VRAM nella directory di NVreg_TemporaryFilePath
  # (/var/tmp con negativo17); servono VRAM totale + 5% liberi. Senza directory la tiene in RAM.
  nv_params=/proc/driver/nvidia/params
  if [ -r "$nv_params" ]; then
    grep -q '^PreserveVideoMemoryAllocations: [12]$' "$nv_params" \
      && ok "Sospensione: la memoria video viene preservata" \
      || fail "Sospensione: PreserveVideoMemoryAllocations spento (atteso 1, da nvidia-kmod-common)"
    vram_dir="$(sed -n 's/^TemporaryFilePath: "\(.*\)"$/\1/p' "$nv_params")"
    vram_mib="$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -dc '0-9')"
    if [ -z "$vram_dir" ]; then
      fail "Sospensione: NVreg_TemporaryFilePath non impostato, la VRAM viene salvata in RAM (atteso /var/tmp)"
    elif [ ! -d "$vram_dir" ]; then
      fail "Sospensione: $vram_dir non esiste"
    elif [ -n "$vram_mib" ]; then
      need_mib=$(( vram_mib * 105 / 100 ))
      free_mib="$(df -BM --output=avail "$vram_dir" | tail -n1 | tr -dc '0-9')"
      if [ "${free_mib:-0}" -ge "$need_mib" ]; then
        ok "Sospensione: $vram_dir ha ${free_mib} MiB liberi (ne servono fino a ${need_mib})"
      else
        fail "Sospensione: $vram_dir ha solo ${free_mib:-?} MiB liberi, ne servono fino a ${need_mib}"
      fi
    fi
  else
    fail "$nv_params assente: modulo nvidia non caricato"
  fi
  pkg_installed libva-nvidia-driver && ok "libva-nvidia-driver installato (VA-API su NVDEC: prova con vainfo)" \
    || fail "libva-nvidia-driver non installato: nessuna decodifica hardware nei browser (§10)"
fi

section "Kernel (§11, §51)"
echo "In esecuzione: $RUNNING; prossimo avvio: ${DEFAULT:-?}"
if [ -z "$CACHY_LATEST" ]; then
  fail "Nessun kernel CachyOS installato (sudo bash scripts/11-cachyos-kernel.sh)"
else
  [ "$DEFAULT" = "$CACHY_LATEST" ] && ok "Predefinito l'ultimo kernel CachyOS" \
    || fail "Kernel predefinito ${DEFAULT:-?}, atteso $CACHY_LATEST (cachy-default.actions, §11)"
  [ "$(getsebool domain_kernel_load_modules 2>/dev/null)" = "domain_kernel_load_modules --> on" ] \
    && ok "SELinux: domain_kernel_load_modules attivo" \
    || fail "SELinux: domain_kernel_load_modules spento (lo attiva 11)"
  if [ ! -f "$MOK_DIR/mok.pem" ]; then
    fail "$MOK_DIR/mok.pem assente: impossibile verificare la firma dei kernel CachyOS"
  else
    for img in /boot/vmlinuz-*cachyos*; do
      [ -f "$img" ] || continue
      sbverify --cert "$MOK_DIR/mok.pem" "$img" >/dev/null 2>&1 && ok "Firmato con la chiave personale: $img" \
        || fail "NON firmato: $img (journalctl -t sign-kernel-mok)"
    done
  fi
fi
# Chiave solo nel db: i kernel CachyOS ufficiali rifiutano i moduli firmati con quella chiave.
if [ -n "$CACHY_LATEST" ] && [ "$key_mok$key_db" = 01 ] && [ "$CACHY_PLATFORM" = 0 ]; then
  fail "Chiave solo nel db ma kernel CachyOS del COPR ufficiale: il driver NVIDIA non si carica (§11.B)"
fi
# Kernel OGC (§51): EAC v2 vuole la chiave "ublue kernel" e nessuna MOK sconosciuta.
if printf '%s\n' "${KERNELS[@]}" | grep -q ogc; then
  enrolled="$(mokutil --list-enrolled 2>/dev/null)"
  [[ "$enrolled" == *"ublue kernel"* ]] && ok "Kernel OGC: chiave \"ublue kernel\" registrata" \
    || fail "Kernel OGC installato ma chiave \"ublue kernel\" non registrata: non si avvia (§51.2)"
  foreign="$(mok_foreign)"
  if [ -z "$foreign" ]; then
    ok "Kernel OGC: nessuna MOK sconosciuta a EAC v2"
  else
    while read -r l; do note "EAC v2 rifiuta l'avvio finché è registrata questa MOK (§7.3): $l"; done <<<"$foreign"
  fi
fi
# Con Secure Boot il kernel Fedora entra in lockdown da solo; il CachyOS grazie a
# lockdown=integrity aggiunto da 11 (§11).
lockdown="$(sed -n 's/.*\[\(.*\)\].*/\1/p' /sys/kernel/security/lockdown 2>/dev/null)"
case "$lockdown" in
  integrity|confidentiality) ok "Lockdown del kernel: $lockdown" ;;
  *) fail "Lockdown del kernel: ${lockdown:-non disponibile} (atteso integrity, §11)" ;;
esac
# zswap davanti a zram comprimerebbe due volte: 11 lo spegne con zswap.enabled=0 (§11).
case "$(cat /sys/module/zswap/parameters/enabled 2>/dev/null)" in
  N) ok "zswap spento (lo swap è zram)" ;;
  Y) fail "zswap acceso davanti a zram (atteso spento, §11)" ;;
  *) fail "Stato di zswap non leggibile" ;;
esac

section "Flathub e font (§16.0)"
flatpak remotes --columns=name,options 2>/dev/null | grep -w flathub | grep -qv disabled \
  && ok "Remote flathub attivo" || fail "Remote flathub assente o spento (§16.0.1)"
if pkg_installed ms-core-fonts; then
  tnr="$(fc-match -f '%{family}' 'Times New Roman')"; cal="$(fc-match -f '%{family}' Calibri)"
  [[ "$tnr" == *"Times New Roman"* ]] && [[ "$cal" == *Carlito* ]] && ok "Font: Times New Roman -> $tnr, Calibri -> $cal" \
    || fail "Font: Times New Roman -> $tnr, Calibri -> $cal (attesi Times e Carlito)"
else
  note "Font Microsoft non installati (§16.0.2, opzionale)"
fi

section "Gaming (§50)"
if ! pkg_installed steam; then
  note "Steam non installato: sezione saltata"
else
  pkg_installed gamemode && ok "GameMode installato (si attiva solo con un gioco in corso)" \
    || fail "gamemode non installato (sudo bash scripts/50-gaming--0-1-steam.sh)"
  # ntsync (Proton/Wine): il device deve esistere ed essere apribile dall'utente, non da root.
  if pkg_installed ntsync-autoload; then
    if [ ! -c /dev/ntsync ]; then
      fail "/dev/ntsync assente: modulo ntsync non caricato (lsmod | grep ntsync)"
    elif runuser -u "$REAL_USER" -- test -r /dev/ntsync -a -w /dev/ntsync; then
      ok "/dev/ntsync accessibile a $REAL_USER"
    else
      note "/dev/ntsync esiste ma $REAL_USER non può aprirlo ($(stat -c '%A %U:%G' /dev/ntsync)): Proton non lo usa"
    fi
  else
    note "ntsync-autoload non installato: Proton non usa ntsync"
  fi
  # Cache shader NVIDIA (§50.0.1): il file deve esserci e la sessione deve averlo già letto.
  if [ -f /etc/environment.d/90-nvidia-shader-cache.conf ]; then
    sess_env="$(runuser -u "$REAL_USER" -- env XDG_RUNTIME_DIR="/run/user/$(id -u "$REAL_USER")" \
      systemctl --user show-environment 2>/dev/null)"
    if ! systemctl is-active -q "user@$(id -u "$REAL_USER").service"; then
      note "Cache shader NVIDIA configurata; $REAL_USER non ha una sessione attiva: rilancia dopo il login per controllarla"
    elif [[ "$sess_env" == *__GL_SHADER_DISK_CACHE_SKIP_CLEANUP=1* ]]; then
      ok "Cache shader NVIDIA: limite alzato e sfoltimento spento nella sessione di $REAL_USER"
    else
      note "Cache shader NVIDIA configurata ma non ancora nella sessione di $REAL_USER: riavvia"
    fi
  else
    fail "/etc/environment.d/90-nvidia-shader-cache.conf mancante (sudo bash scripts/50-gaming--0-1-steam.sh)"
  fi
fi

section "Virtualizzazione (§14)"
if ! command -v virt-host-validate >/dev/null; then
  note "Virtualizzazione non installata: sezione saltata"
else
  raw virt-host-validate qemu
  vhv="$(virt-host-validate qemu 2>&1)"
  vfail="$(grep -E ': FAIL' <<<"$vhv")"
  if [ -z "$vfail" ]; then
    ok "virt-host-validate: nessun FAIL ($(grep -c ': WARN' <<<"$vhv") avvisi, VERBOSE=1 per vederli)"
  else
    while read -r l; do note "virt-host-validate: $(tr -s ' ' <<<"$l")"; done <<<"$vfail"
  fi
fi

section "Servizi e pacchetti"
failed="$(systemctl --failed --no-legend --plain 2>/dev/null | awk '{print $1}')"
if [ -z "$failed" ]; then
  ok "Nessuna unità di sistema fallita"
else
  # drkonqi-coredump-processor@ (una per core dump) fallisce quando il crash avviene al logout,
  # perché la sessione a cui passarlo non c'è più: è la traccia di un crash già avvenuto (il
  # programma è in coredumpctl), non un servizio rotto. Si azzera con systemctl reset-failed.
  while read -r u; do
    if [[ "$u" == drkonqi-coredump-processor@* ]]; then
      note "Crash già avvenuto (DrKonqi non l'ha passato alla sessione): $u (coredumpctl list; sudo systemctl reset-failed $u)"
    else
      fail "Unità di sistema fallita: $u (systemctl status $u)"
    fi
  done <<<"$failed"
fi
# Le unità utente: le app in autostart di Plasma girano come unità, e una che esce con errore
# risulta fallita. Da guardare, non un guasto del sistema.
if [ "$REAL_USER" != root ]; then
  ufailed="$(systemctl --user -M "$REAL_USER@" --failed --no-legend --plain 2>/dev/null | awk '{print $1}')"
  while read -r u; do
    [ -n "$u" ] && note "Unità utente fallita: $u (systemctl --user status $u)"
  done <<<"$ufailed"
fi
rpmfiles="$(find /etc \( -name '*.rpmnew' -o -name '*.rpmsave' \) 2>/dev/null | sort)"
while read -r f; do
  [ -n "$f" ] && note "Configurazione da confrontare: $f"
done <<<"$rpmfiles"
# Kernel, glibc, systemd… aggiornati dopo l'avvio (dnf5-plugins, solo cache locale).
if dnf -q -C needs-restarting --json 2>/dev/null | grep -q '"reboot_required": *true'; then
  note "Riavvio consigliato: pacchetti di base aggiornati dopo l'avvio (dnf needs-restarting)"
fi

echo
if [ "$FAILS" -eq 0 ]; then
  ok "Nessun errore. Le [NOTA] sono da guardare, non guasti."
  exit 0
fi
fg_say '1;31' 'ERR ' err "$FAILS controlli falliti: vedi le righe [ERR ] sopra."
exit 1
