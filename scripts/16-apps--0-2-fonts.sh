#!/usr/bin/env bash
# Sezione 16.0.2: font per i documenti, da installare prima delle app: Carlito e Caladea
# (compatibili con Calibri e Cambria) e i "core fonts" Microsoft, costruiti in locale.
# Variabili: MS_FONTS = yes (default) | no (salta i font Microsoft).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

info "Font metricamente compatibili con Calibri/Cambria (Carlito, Caladea)"
dnf install -y google-carlito-fonts google-crosextra-caladea-fonts

# Font Microsoft "core fonts" (Arial, Times New Roman, Verdana, ...). Licenza: non
# ridistribuibili, quindi nessun repo li pubblica già pronti. Si fa a mano ciò che fa
# lpf-mscore-fonts di RPM Fusion (che NON viene abilitato, §6): se ne preleva il solo
# pacchetto (spec + config fontconfig), se ne verifica la firma, si scaricano i font
# originali con SHA-256 fissati e si costruiscono in locale veri RPM ms-core-*-fonts.
MS_FONTS="${MS_FONTS:-yes}"   # MS_FONTS=no per saltare
if [ "$MS_FONTS" != "yes" ]; then
  info "Font Microsoft saltati (MS_FONTS=$MS_FONTS)"
elif pkg_installed ms-core-fonts; then
  ok "Font Microsoft già installati ($(rpm -q ms-core-fonts))"
else
  info "Font Microsoft: costruzione locale da lpf-mscore-fonts (RPM Fusion nonfree)"
  REAL_USER="${SUDO_USER:-$USER}"
  [ "$REAL_USER" != root ] || die "Lancia lo script con sudo da utente normale: rpmbuild non gira come root"
  FEDORA_VER="$(rpm -E %fedora)"
  RF_URL='https://download1.rpmfusion.org/nonfree/fedora/releases/$releasever/Everything/$basearch/os/'
  RF_KEY="/usr/share/distribution-gpg-keys/rpmfusion/RPM-GPG-KEY-rpmfusion-nonfree-fedora-$FEDORA_VER"
  SF=https://downloads.sourceforge.net
  # File sorgente dello spec ms-core-fonts. Non vengono eseguiti: cabextract ne estrae i TTF.
  # Gli hash proteggono comunque i file di font, che finiscono in un RPM installato da root e
  # vengono letti da FreeType in ogni applicazione. I 7 file corefonts coincidono con il
  # PKGBUILD AUR ttf-ms-fonts; EUupdate.EXE (mscorefonts2) con l'MD5 pubblicato da SourceForge
  # (79d4277864cee0269af46c78ac2ce8d2), SHA-256 calcolato al download del 2026-11-14.
  MS_SOURCES=(
    "464dd2cd5f09f489f9ac86ea7790b7b8548fc4e46d9f889b68d2cdce47e09ea8 $SF/project/mscorefonts2/cabs/EUupdate.EXE"
    "0524fe42951adc3a7eb870e32f0920313c71f170c859b5f770d82b4ee111e970 $SF/corefonts/the%20fonts/final/andale32.exe"
    "a425f0ffb6a1a5ede5b979ed6177f4f4f4fdef6ae7c302a7b7720ef332fec0a8 $SF/corefonts/the%20fonts/final/arialb32.exe"
    "9c6df3feefde26d4e41d4a4fe5db2a89f9123a772594d7f59afd062625cd204e $SF/corefonts/the%20fonts/final/comic32.exe"
    "bb511d861655dde879ae552eb86b134d6fae67cb58502e6ff73ec5d9151f3384 $SF/corefonts/the%20fonts/final/courie32.exe"
    "2c2c7dcda6606ea5cf08918fb7cd3f3359e9e84338dc690013f20cd42e930301 $SF/corefonts/the%20fonts/final/georgi32.exe"
    "6061ef3b7401d9642f5dfdb5f2b376aa14663f6275e60a51207ad4facf2fccfb $SF/corefonts/the%20fonts/final/impact32.exe"
    "64595b5abc1080fba8610c5c34fab5863408e806aafe84653ca8575bed17d75a $SF/corefonts/the%20fonts/final/webdin32.exe"
  )

  # xorg-x11-font-utils e fontconfig sono Requires dei pacchetti generati.
  dnf install -y distribution-gpg-keys rpm-build cpio cabextract fontpackages-devel \
    xorg-x11-font-utils fontconfig
  [ -f "$RF_KEY" ] || die "Chiave $RF_KEY assente in distribution-gpg-keys"

  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  mkdir -p "$tmp/rpm" "$tmp/kr" "$tmp/x" "$tmp/top/SOURCES"

  # Solo download: il repo RPM Fusion esiste unicamente per questo comando.
  dnf download --destdir="$tmp/rpm" --repofrompath="rf-nonfree-tmp,$RF_URL" \
    --repo=rf-nonfree-tmp --setopt=rf-nonfree-tmp.gpgcheck=0 lpf-mscore-fonts
  pkg="$(ls "$tmp"/rpm/lpf-mscore-fonts-*.noarch.rpm)"
  # Firma verificata con un portachiavi temporaneo: la chiave RPM Fusion (presa dal pacchetto
  # Fedora distribution-gpg-keys) non entra nel portachiavi di sistema.
  rpmkeys --define "_keyringpath $tmp/kr" --define "_dbpath $tmp/kr" --import "$RF_KEY"
  sig="$(rpmkeys --define "_keyringpath $tmp/kr" --define "_dbpath $tmp/kr" --checksig "$pkg" || true)"
  [[ "$sig" == *"digests signatures OK"* ]] || die "Firma di $(basename "$pkg") non valida: $sig"
  ok "Firma RPM Fusion verificata: $(basename "$pkg")"

  (cd "$tmp/x" && rpm2cpio "$pkg" | cpio -idm --quiet)
  lpfdir="$tmp/x/usr/share/lpf/packages/ms-core-fonts"
  [ -f "$lpfdir/ms-core-fonts.spec" ] || die "Spec ms-core-fonts non trovato nel pacchetto"
  cp "$lpfdir"/SOURCES/* "$tmp/top/SOURCES/"

  info "Scarico i font originali e ne verifico gli SHA-256"
  for entry in "${MS_SOURCES[@]}"; do
    sum="${entry%% *}"; url="${entry#* }"; file="$tmp/top/SOURCES/${url##*/}"
    curl -fsSL --retry 3 "$url" -o "$file"
    echo "$sum  $file" | sha256sum -c --quiet - || die "SHA-256 errato per ${url##*/}"
  done

  chown -R "$REAL_USER:" "$tmp"
  runuser -u "$REAL_USER" -- rpmbuild --define "_topdir $tmp/top" -bb "$lpfdir/ms-core-fonts.spec" >/dev/null
  # Pacchetti costruiti in locale e non firmati: dnf5 lo segnala ("skipped OpenPGP checks"),
  # l'integrità è garantita dai controlli sopra.
  dnf install -y "$tmp"/top/RPMS/noarch/ms-core-*.rpm
  fc-match 'Times New Roman' | grep -q '^Times' || warn "fc-match 'Times New Roman' non restituisce il font Microsoft"
  ok "Font Microsoft installati: $(rpm -qa 'ms-core-*' | wc -l) pacchetti in /usr/share/fonts/ms-core"
fi

ok "Font installati."
