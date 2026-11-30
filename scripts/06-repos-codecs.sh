#!/usr/bin/env bash
# Sezione 6: repository negativo17 "multimedia" (codec, driver NVIDIA, Steam) al posto di
# RPM Fusion. I due non sono compatibili: RPM Fusion non va MAI abilitato su questo sistema.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

REPO_ID=fedora-multimedia
REPO_FILE_URL=https://negativo17.org/repos/fedora-multimedia.repo
KEY_URL=https://negativo17.org/repos/RPM-GPG-KEY-slaanesh
# Impronta della chiave "Simone Caronni (negativo17.org)", rsa4096, creata 2024-09-01,
# scade 2029-08-31. Se cambia (rotazione chiave) lo script si ferma: verificala su
# https://negativo17.org prima di aggiornare questo valore.
KEY_FPR=0c5d0f470484ae2fc40a9b6597f3008993e8909b
# akmod-nvidia/kmod-nvidia: il modulo NVIDIA arriva solo da dkms-nvidia (§10); senza questa
# esclusione "dnf install nvidia-driver" sceglierebbe akmod.
# mesa*: negativo17 ricompila Mesa con Epoch 1, che oscurerebbe per sempre gli aggiornamenti
# Fedora; l'unica differenza funzionale è -Dvideo-codecs=all (H.264/H.265/VC-1 nei driver video
# Mesa per AMD/Intel/nouveau). Con il driver NVIDIA la decodifica hw usa NVDEC, non Mesa
# (i browser tramite libva-nvidia-driver, §10) (§6).
EXCLUDES="akmod-nvidia,kmod-nvidia,mesa*"

for pkg in rpmfusion-free-release rpmfusion-nonfree-release; do
  pkg_installed "$pkg" && die "$pkg è installato: RPM Fusion non è compatibile con negativo17 (§6)"
done

# Repo di terze parti di Fedora (fedora-workstation-repositories, nel gruppo kde-desktop):
# rpmfusion-nonfree-nvidia-driver e rpmfusion-nonfree-steam riporterebbero akmod e lo Steam
# di RPM Fusion. Sono già spenti di default; "disable" rende la scelta esplicita, così Plasma
# Welcome non li propone come da attivare. Spegne anche google-chrome: se Chrome è stato
# installato in §5, il suo repo va riacceso o non riceverebbe più aggiornamenti.
if command -v fedora-third-party >/dev/null; then
  info "Disattivo i repository di terze parti di Fedora"
  fedora-third-party disable
  if pkg_installed google-chrome-stable; then
    dnf config-manager setopt google-chrome.enabled=1
    ok "Repo google-chrome lasciato attivo (Chrome installato, §5)"
  fi
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

if rpm -qa gpg-pubkey --qf '%{version}\n' | grep -qx "$KEY_FPR"; then
  ok "Chiave negativo17 già importata"
else
  info "Scarico la chiave negativo17 e ne verifico l'impronta"
  curl -fsSL "$KEY_URL" -o "$tmp/key.asc"
  # Import in un portachiavi temporaneo solo per leggerne l'impronta (RPM 6 la usa come version).
  rpmkeys --define "_keyringpath $tmp/kr" --define "_dbpath $tmp/kr" --import "$tmp/key.asc"
  fpr="$(rpm --define "_keyringpath $tmp/kr" --define "_dbpath $tmp/kr" -qa gpg-pubkey --qf '%{version}\n')"
  [ "$fpr" = "$KEY_FPR" ] || die "Impronta chiave inattesa: '$fpr' (attesa $KEY_FPR). Non importata."
  rpmkeys --import "$tmp/key.asc"
  ok "Chiave negativo17 importata ($KEY_FPR)"
fi

if dnf repolist --all 2>/dev/null | grep -q "^$REPO_ID "; then
  ok "Repository $REPO_ID già configurato"
else
  info "Aggiungo il repository $REPO_ID"
  dnf config-manager addrepo --from-repofile="$REPO_FILE_URL"
fi
dnf config-manager setopt "$REPO_ID.enabled=1" "$REPO_ID.excludepkgs=$EXCLUDES"

# Gli obsoletes di negativo17 sostituiscono da soli ffmpeg-free, libavcodec-free,
# gstreamer1-plugins-bad-free, openh264 (Cisco), libva, mpv, libheif...
info "Aggiornamento: i pacchetti Fedora '-free' vengono sostituiti da quelli negativo17"
dnf upgrade -y --refresh

info "Installo i codec multimediali"
dnf install -y --allowerasing ffmpeg gstreamer1-plugins-bad gstreamer1-plugins-ugly gstreamer1-plugin-libav

vendor="$(rpm -q ffmpeg --qf '%{vendor}')"
[ "$vendor" = "negativo17.org" ] || die "ffmpeg installato da '$vendor', atteso negativo17.org"
encoders="$(ffmpeg -hide_banner -encoders 2>/dev/null)"   # niente pipe in grep -q: SIGPIPE + pipefail
for enc in libx264 libx265 libfdk_aac hevc_nvenc; do
  [[ "$encoders" == *" $enc "* ]] || die "ffmpeg senza encoder $enc"
done
if rpm -qa 'mesa-*' --qf '%{vendor}\n' | grep -q negativo17; then
  warn "Pacchetti Mesa di negativo17 installati nonostante l'esclusione: dnf distro-sync 'mesa-*'"
fi

ok "Repository negativo17 e codec pronti (ffmpeg $(rpm -q ffmpeg --qf '%{version}'), $vendor)"
