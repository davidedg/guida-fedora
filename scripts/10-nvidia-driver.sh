#!/usr/bin/env bash
# Sezione 10: driver NVIDIA (RTX 5080/Blackwell) da negativo17: dkms-nvidia (solo modulo open),
# firmato da DKMS con la chiave MOK (§7). Mai akmod (escluso da 06). Nessun blacklist o
# parametro kernel a mano: li gestisce nvidia-kmod-common (nvidia-boot-update, modprobe.d).
# Va lanciato dopo scripts/02d-home-subvolumes.sh (§2.5): il driver crea ~/.cache/nvidia (cache
# shader) al primo login, e 02d vi monta il subvolume nvcache solo se la cartella è vuota; se non
# è montato lo segnala soltanto.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "Controllo i prerequisiti"
dnf repolist --enabled 2>/dev/null | grep -q '^fedora-multimedia ' \
  || die "Repository fedora-multimedia non abilitato: esegui prima sudo bash scripts/06-repos-codecs.sh (§6)"
pkg_installed rpmfusion-nonfree-release && die "RPM Fusion presente: incompatibile con negativo17 (§6)"

[ -f "$MOK_DIR/mok.key" ] && [ -f "$MOK_DIR/mok.pub" ] \
  || die "Chiave MOK assente in $MOK_DIR: è creata da 02b (§2). Rigenerala come da §7."
if ! mok_enrolled; then
  warn "La chiave MOK non risulta registrata: con Secure Boot il modulo verrà rifiutato (§7)."
fi
REAL_HOME="$(getent passwd "${SUDO_USER:-$USER}" | cut -d: -f6)"
src="$(findmnt --mountpoint "$REAL_HOME/.cache/nvidia" -no SOURCE 2>/dev/null || true)"
[[ "$src" == *"[/$(home_subvol_path "${SUDO_USER:-$USER}" nvcache)]" ]] \
  || warn "$REAL_HOME/.cache/nvidia non è montato dal subvolume nvcache: lancia prima sudo bash scripts/02d-home-subvolumes.sh (§2.5), finché la cartella non esiste."

# Lo scriptlet di dkms-nvidia compila per il kernel IN ESECUZIONE, e dkms porta gli header
# (kernel-devel-matched) solo dell'ultimo kernel installato: devono coincidere.
running="$(uname -r)"
latest="$(rpm -q kernel-core --qf '%{version}-%{release}.%{arch}\n' 2>/dev/null | sort -V | tail -n1)"
[ -n "$latest" ] || die "Nessun pacchetto kernel-core installato"
[ "$running" = "$latest" ] \
  || die "Kernel in esecuzione $running, ultimo installato $latest: riavvia (§3) e rilancia"

info "Installo driver NVIDIA, librerie 32 bit (Steam), CUDA/NVENC, VA-API e modulo DKMS"
# nvidia-driver-cuda: nvidia-smi e NVENC/CUDA per ffmpeg, OBS, ecc.
# nvidia-driver-libs.i686: OpenGL/Vulkan a 32 bit, richiesto da Steam anche col client a 64 bit.
# libva-nvidia-driver (repo Fedora: negativo17 non lo pubblica): VA-API sopra NVDEC, sola
# decodifica, per i browser. libva-utils: vainfo, per verificarlo dopo il riavvio.
NV_PKGS=(nvidia-driver nvidia-driver-libs.i686 nvidia-driver-cuda nvidia-settings dkms-nvidia
         libva-nvidia-driver libva-utils)
# Se la build DKMS nello scriptlet fallisce, dnf5 esce con errore pur avendo installato i
# pacchetti: si prosegue comunque, la verifica sotto mostra cosa non va.
dnf install -y "${NV_PKGS[@]}" || warn "dnf ha segnalato un errore (spesso lo scriptlet DKMS): verifico"
for p in "${NV_PKGS[@]}"; do pkg_installed "$p" || die "$p non installato"; done
pkg_installed akmod-nvidia && die "akmod-nvidia installato nonostante l'esclusione: rimuovilo (§10)"

info "Verifico il modulo per ogni kernel con gli header installati"
failed=0
for dir in /lib/modules/*/; do
  kver="$(basename "$dir")"
  [ -e "$dir/build" ] || continue
  nvidia_dkms_ensure "$kver" || failed=1
done
[ "$failed" -eq 0 ] || die "Modulo NVIDIA mancante o non firmato per almeno un kernel (vedi sopra)"

# nvidia-boot-update (scriptlet di nvidia-kmod-common) imposta rd.driver.blacklist per
# nouveau e nova-core e rigenera grub.cfg; modeset/fbdev sono già attivi di default.
grep -q 'rd.driver.blacklist=nouveau' /etc/default/grub \
  || warn "rd.driver.blacklist=nouveau assente da /etc/default/grub: lancia 'sudo nvidia-boot-update post'"

ok "Driver NVIDIA $(rpm -q nvidia-driver --qf '%{version}') installato. Riavvia, poi: nvidia-smi e vainfo"
