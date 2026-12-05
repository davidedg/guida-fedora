#!/usr/bin/env bash
# Sezione 5: software di base. Strumenti da terminale (mc, htop, btop), Yakuake, KeePassXC,
# Krusader con i programmi che i suoi plugin richiamano, e il browser. Il browser arriva dal
# repository ufficiale del vendor, non da Flatpak, per DRM/estensioni/accelerazione GPU senza
# limiti di sandboxing.
# Variabili: BROWSER = braveorigin (default, Brave Origin) | brave | chrome | none (resta solo
# Firefox).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

# Browser da installare: braveorigin | brave | chrome | none (Firefox nativo c'è già)
BROWSER="${BROWSER:-braveorigin}"

info "Strumenti di base: mc, htop, btop, Yakuake, Kate, KeePassXC"
dnf install -y mc htop btop yakuake kate keepassxc

# Krusader richiama programmi esterni: kompare (confronto file), krename (rinomina multipla),
# plocate (ricerca con locate), e per gli archivi arj, dpkg (.deb), lhasa (.lha/.lzh),
# xz-lzma-compat (.lzma), unrar (estrazione .rar, wrapper di unrar-free). Restano
# disabilitati rar (proprietario, solo RPM Fusion nonfree) e unace (non in Fedora).
# Verifica: Krusader → Settings → Configure Krusader → Dependencies.
info "Krusader e programmi per i suoi plugin"
dnf install -y krusader kompare krename plocate arj dpkg lhasa xz-lzma-compat unrar

case "$BROWSER" in
  braveorigin)
    # Stesso repo e stesso script di Brave: FLAVOR=origin installa il pacchetto brave-origin
    info "Aggiungo il repo ufficiale Brave e installo Brave Origin"
    curl -fsS https://dl.brave.com/install.sh | FLAVOR=origin sh
    ;;
  brave)
    info "Aggiungo il repo ufficiale Brave e installo"
    curl -fsS https://dl.brave.com/install.sh | sh
    ;;
  chrome)
    info "Aggiungo il repo ufficiale Google Chrome e installo"
    dnf install -y fedora-workstation-repositories
    # setopt (dnf5) abilita solo questo repo. "fedora-third-party disable" di §6 lo
    # spegnerebbe: 06-repos-codecs.sh lo riaccende se Chrome è installato.
    dnf config-manager setopt google-chrome.enabled=1
    dnf install -y google-chrome-stable
    ;;
  none)
    info "Nessun browser aggiuntivo: Firefox nativo Fedora resta quello di default."
    ;;
  *)
    die "BROWSER='$BROWSER' non riconosciuto (usa braveorigin, brave, chrome o none)"
    ;;
esac

ok "Software di base installato (BROWSER=$BROWSER)"
