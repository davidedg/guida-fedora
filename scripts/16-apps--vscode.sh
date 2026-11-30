#!/usr/bin/env bash
# Sezione 16.2: Visual Studio Code dal repo ufficiale Microsoft (RPM nativo, non Flatpak: la
# sandbox ostacola terminale integrato, toolchain e debugger).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

# Repo e chiave indicati da https://code.visualstudio.com/docs/setup/linux. Il .repo è scritto
# qui per legarlo alla chiave verificata sotto.
VSCODE_BASEURL=https://packages.microsoft.com/yumrepos/vscode
MS_KEY_URL=https://packages.microsoft.com/keys/microsoft.asc
MS_KEY_FILE=/etc/pki/rpm-gpg/RPM-GPG-KEY-microsoft
# Impronta della chiave "Microsoft (Release signing) <gpgsecurity@microsoft.com>". Se cambia
# lo script si ferma: verificala sul sito Microsoft prima di aggiornarla.
MS_KEY_FPR=bc528686b50d79e339d3721ceb3e94adbe1229cf

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

info "Visual Studio Code (repo ufficiale Microsoft)"
if rpm -qa gpg-pubkey --qf '%{version}\n' | grep -qx "$MS_KEY_FPR" && [ -s "$MS_KEY_FILE" ]; then
  ok "Chiave Microsoft già importata"
else
  curl -fsSL --retry 3 "$MS_KEY_URL" -o "$tmp/key.asc"
  # Import in un portachiavi temporaneo solo per leggerne l'impronta (RPM 6 la usa come version).
  rpmkeys --define "_keyringpath $tmp/kr" --define "_dbpath $tmp/kr" --import "$tmp/key.asc"
  fpr="$(rpm --define "_keyringpath $tmp/kr" --define "_dbpath $tmp/kr" -qa gpg-pubkey --qf '%{version}\n')"
  [ "$fpr" = "$MS_KEY_FPR" ] || die "Impronta chiave Microsoft inattesa: '$fpr' (attesa $MS_KEY_FPR). Non importata."
  rpmkeys --import "$tmp/key.asc"
  install -m 644 "$tmp/key.asc" "$MS_KEY_FILE"
  ok "Chiave Microsoft importata ($MS_KEY_FPR)"
fi
# gpgkey locale, non l'URL: con "dnf -y" una chiave nuova verrebbe importata senza controllo.
cat > /etc/yum.repos.d/vscode.repo <<REPO
[code]
name=Visual Studio Code
baseurl=$VSCODE_BASEURL
enabled=1
gpgcheck=1
gpgkey=file://$MS_KEY_FILE
REPO
dnf install -y code
ok "VS Code $(rpm -q code --qf '%{version}') installato: si aggiorna con dnf, insieme al sistema."
