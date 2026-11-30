#!/usr/bin/env bash
# Sezione 16.5: Code Caged, il VS Code ufficiale Microsoft in un Flatpak con permessi minimi
# (https://github.com/davidedg/codecaged). Remote Flatpak proprio, firmato; i runtime arrivano
# da Flathub.
#
# Variabili:
#   CODECAGED_URL_HANDLER=yes|no  affida a Code Caged i link vscode:// (default yes; no li
#                                 lascia al gestore attuale, es. il VS Code nativo della §16.2)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

APP_ID=io.github.davidedg.CodeCaged
REMOTE=codecaged
REPO_FILE_URL=https://davidedg.github.io/codecaged/codecaged.flatpakrepo
# Impronta della chiave "Code Caged Flatpak repository", pubblicata nel README del progetto.
# Se cambia lo script si ferma: verificala lì prima di aggiornarla.
REPO_KEY_FPR=18E60CA9D582188F8254614D790758E0B15CFDFD
CODECAGED_URL_HANDLER="${CODECAGED_URL_HANDLER:-yes}"
REAL_USER="${SUDO_USER:-$USER}"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

info "Code Caged (Flatpak, remote $REMOTE)"
# Runtime (org.freedesktop.Sdk) da Flathub.
flathub_ensure

remotes="$(flatpak remotes --system --columns=name)"
if grep -qx "$REMOTE" <<<"$remotes"; then
  flatpak remote-modify --enable "$REMOTE"
  ok "Remote $REMOTE già presente"
else
  curl -fsSL --retry 3 "$REPO_FILE_URL" -o "$tmp/$REMOTE.flatpakrepo"
  # La chiave è incorporata nel .flatpakrepo: ne leggo l'impronta in un portachiavi
  # temporaneo prima che flatpak la adotti per il remote.
  sed -n 's/^GPGKey=//p' "$tmp/$REMOTE.flatpakrepo" | base64 -d > "$tmp/key.gpg"
  mkdir -m 700 "$tmp/gnupg"
  # Tutte le impronte, anche delle sottochiavi: flatpak si fiderebbe di ogni chiave del blob,
  # quindi deve esserci solo quella attesa.
  fpr="$(gpg --homedir "$tmp/gnupg" --batch --with-colons --import-options show-only \
    --import "$tmp/key.gpg" 2>/dev/null | awk -F: '$1 == "fpr" { print $10 }' | paste -sd' ')"
  [ "$fpr" = "$REPO_KEY_FPR" ] || die "Impronta chiave Code Caged inattesa: '$fpr' (attesa $REPO_KEY_FPR). Remote non aggiunto."
  flatpak remote-add --system --if-not-exists "$REMOTE" "$tmp/$REMOTE.flatpakrepo"
  ok "Remote $REMOTE aggiunto (chiave $REPO_KEY_FPR)"
fi

# VS Code non è nel Flatpak: è extra-data, scaricato da Microsoft all'installazione e
# verificato con lo sha256 del manifest.
flatpak install -y "$REMOTE" "$APP_ID"
ok "Code Caged installato: si aggiorna con flatpak update (o Discover)."

case "$CODECAGED_URL_HANDLER" in
  yes|no) ;;
  *) die "CODECAGED_URL_HANDLER non valido: '$CODECAGED_URL_HANDLER' (yes o no)" ;;
esac
if [ "$CODECAGED_URL_HANDLER" = no ]; then
  info "Link vscode:// lasciati al gestore attuale. Per affidarli a Code Caged:"
  info "  sudo CODECAGED_URL_HANDLER=yes bash scripts/16-apps--codecaged.sh"
elif [ "$REAL_USER" = root ]; then
  warn "Lanciato come root senza sudo: gestore dei link vscode:// non impostato."
else
  home="$(getent passwd "$REAL_USER" | cut -d: -f6)"
  as_user() { runuser -u "$REAL_USER" -- env -u XDG_CONFIG_HOME HOME="$home" "$@"; }
  # xdg-mime non crea ~/.config e, se manca, fallisce senza codice d'errore: controllo il
  # file (xdg-mime query, fuori dalla sessione, non vede i .desktop esportati da Flatpak).
  as_user mkdir -p "$home/.config"
  as_user xdg-mime default "$APP_ID-url-handler.desktop" x-scheme-handler/vscode
  if grep -qx "x-scheme-handler/vscode=$APP_ID-url-handler.desktop" "$home/.config/mimeapps.list" 2>/dev/null; then
    ok "Link vscode:// affidati a Code Caged per $REAL_USER (~/.config/mimeapps.list)"
  else
    warn "Gestore dei link vscode:// non impostato in $home/.config/mimeapps.list."
  fi
fi
