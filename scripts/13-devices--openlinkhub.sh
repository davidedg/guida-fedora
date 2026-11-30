#!/usr/bin/env bash
# Sezione 13.2: sensori, ventole, AIO e LED Corsair con OpenLinkHub (COPR jurkovic-nikola/OpenLinkHub).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

OLH=jurkovic-nikola/OpenLinkHub
OLH_REPO="$(copr_repo_id "$OLH")"
FEDORA_VER="$(rpm -E %fedora)"

info "Corsair (AIO, pompa, ventole, LED): OpenLinkHub"
# Al 2026-11-14 il chroot fedora-45 del COPR era vuoto (build solo F43/F44; al 2026-11-29 ha
# 0.9.6). Se il chroot della release corrente è vuoto si usa quello della release precedente
# (pacchetto firmato COPR; binario Go che dipende solo da glibc, libudev e pipewire). A ogni rilancio si riprova prima la release
# corrente, così il repo torna da solo al chroot giusto quando arrivano le build.
dnf copr enable -y "$OLH"
olh_pkgs="$(dnf -q repoquery --refresh --repo "$OLH_REPO" OpenLinkHub 2>/dev/null || true)"
if [ -z "$olh_pkgs" ]; then
  warn "COPR $OLH senza build per Fedora $FEDORA_VER: uso il chroot fedora-$((FEDORA_VER - 1)) (§13)"
  dnf copr enable -y "$OLH" "fedora-$((FEDORA_VER - 1))-x86_64"
fi
repo_limit "$OLH_REPO" OpenLinkHub
dnf install -y OpenLinkHub
# Se il repo è appena tornato al chroot della release corrente, la build installata viene
# ancora da quello precedente: distro-sync la allinea a quella del repo attuale.
dnf distro-sync -y OpenLinkHub
systemctl enable --now OpenLinkHub.service

ok "OpenLinkHub installato e attivo: dashboard su http://localhost:27003"

# OpenLinkHub prende il controllo di ogni dispositivo Corsair che riconosce, tastiere comprese
# (es. K95 RGB Platinum): due programmi sulla stessa periferica si disturbano. Quelle gestite
# da ckb-next-ddg (§13.1) vanno disattivate dalla dashboard.
warn "Disattiva in OpenLinkHub le periferiche gestite da ckb-next-ddg (es. la tastiera K95 RGB Platinum):"
cat <<'EOF'
  1. http://localhost:27003 → Settings → Supported Devices
  2. cerca il modello (es. K95), spegni "Enabled" sulla riga giusta
     (K95 PLATINUM = 6957 / 0x1B2D) e premi Save
  3. sudo systemctl restart OpenLinkHub
EOF
corsair=""
for dev in /sys/bus/usb/devices/*; do
  [ -r "$dev/idVendor" ] && [ "$(cat "$dev/idVendor")" = 1b1c ] || continue
  pid="$(cat "$dev/idProduct")"
  corsair+="$(printf '  %5d  0x%s  %s' "0x$pid" "${pid^^}" "$(cat "$dev/product" 2>/dev/null || echo '?')")"$'\n'
done
if [ -n "$corsair" ]; then
  info "Dispositivi Corsair collegati (Product ID decimale ed esadecimale, come nella dashboard):"
  printf '%s' "$corsair"
fi
