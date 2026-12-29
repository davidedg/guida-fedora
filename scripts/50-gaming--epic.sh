#!/usr/bin/env bash
# Sezione 50.8: Epic Games Launcher nativo per Linux (anteprima, AppImage ufficiale di Epic,
# indicato per Fedora 43 o successive), integrato nel menu da Gear Lever (§16.9) con l'URL di
# download di Epic come sorgente degli aggiornamenti. Va lanciato dopo
# scripts/16-apps--gearlever.sh. Lo scarica solo da HTTPS sui domini epicgames.com: Epic non
# pubblica firme o checksum dell'AppImage, lo script ne stampa lo SHA-256.
# Variabili:
#   EPIC_REMOVE=1   lo toglie da Gear Lever e cancella l'AppImage (dati e giochi restano)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

EPIC_URL=https://launcher-public-service-prod06.ol.epicgames.com/launcher/api/installer/download/EpicGamesLauncher-x86_64.AppImage
GEARLEVER=it.mijorus.gearlever

REAL_USER="${SUDO_USER:-$USER}"
[ "$REAL_USER" != root ] || die "Lancialo con sudo dal tuo utente: l'AppImage va nella sua home."
REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"
REAL_UID="$(id -u "$REAL_USER")"

# Gear Lever (Flatpak) gira come utente e vuole la sua sessione (/run/user/<uid>): senza,
# flatpak si ferma con "Unable to allocate instance id".
[ -d "/run/user/$REAL_UID" ] \
  || die "$REAL_USER non ha una sessione aperta: lancia lo script dal tuo terminale, con l'utente collegato."
as_user() {
  local env=(HOME="$REAL_HOME" XDG_RUNTIME_DIR="/run/user/$REAL_UID")
  [ -S "/run/user/$REAL_UID/bus" ] && env+=(DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$REAL_UID/bus")
  runuser -u "$REAL_USER" -- env -u XDG_CONFIG_HOME "${env[@]}" "$@"
}
gearlever() { as_user flatpak run "$GEARLEVER" "$@"; }

flatpak info "$GEARLEVER" >/dev/null 2>&1 \
  || die "Gear Lever non è installato: lancia prima sudo bash scripts/16-apps--gearlever.sh (§16.9)."

# I giochi Windows girano con GE-Proton, che il launcher scarica da solo: servono però i
# driver Vulkan anche a 32 bit. vulkan-loader.i686 è una dipendenza di Steam (§50.0.1),
# nvidia-driver-libs.i686 lo installa solo lo script del driver (§10).
pkg_installed vulkan-loader.i686 \
  || warn "Manca vulkan-loader.i686: i giochi Windows a 32 bit non partiranno. Lancia sudo bash scripts/50-gaming--0-1-steam.sh (§50.0.1)."
pkg_installed nvidia-driver-libs.i686 \
  || warn "Manca nvidia-driver-libs.i686: i giochi Windows a 32 bit non partiranno. Lancia sudo bash scripts/10-nvidia-driver.sh (§10)."

# Percorso dell'AppImage di Epic già integrato, se c'è.
epic_installed() {
  gearlever --list-installed --json 2>/dev/null | python3 -I -c '
import json, sys
try:
    data = json.load(sys.stdin)
except ValueError:
    sys.exit(0)
apps = data.get("installed", []) if isinstance(data, dict) else data
for a in apps if isinstance(apps, list) else []:
    path = a.get("path") or ""
    if (a.get("name") or "").startswith("Epic Games Launcher") or "epic_games_launcher" in path.lower():
        print(path)
        break'
}

if [ "${EPIC_REMOVE:-0}" = 1 ]; then
  path="$(epic_installed)"
  [ -n "$path" ] || { ok "Epic Games Launcher non è integrato in Gear Lever."; exit 0; }
  info "Rimuovo $path"
  gearlever --remove "$path" --delete -y
  ok "Epic Games Launcher rimosso. I suoi dati e i giochi installati restano nella home."
  exit 0
fi

path="$(epic_installed)"
if [ -n "$path" ]; then
  ok "Epic Games Launcher già integrato: $path"
  ok "Per aggiornarlo: Gear Lever, oppure flatpak run $GEARLEVER --update $path"
  exit 0
fi

# Nella home: Gear Lever è un Flatpak e non vede la /var/tmp (né la /tmp) del sistema.
as_user mkdir -p "$REAL_HOME/.cache"
TMP="$(as_user mktemp -d -p "$REAL_HOME/.cache" epic-launcher.XXXXXX)"
trap 'rm -rf -- "${TMP:?}"' EXIT
f="$TMP/EpicGamesLauncher-x86_64.AppImage"

info "Scarico l'Epic Games Launcher da Epic"
final="$(as_user curl -fsSL --proto '=https' --proto-redir '=https' -o "$f" -w '%{url_effective}' "$EPIC_URL")"
host="$(python3 -I -c 'import sys, urllib.parse; print(urllib.parse.urlsplit(sys.argv[1]).hostname or "")' "$final")"
[[ "$host" == *.epicgames.com ]] || die "Download rediretto fuori da epicgames.com ($host): non procedo."
# Un AppImage di tipo 2 è un ELF con "AI" 0x02 all'offset 8.
if [ "$(head -c 4 "$f" | od -An -tx1 | tr -d ' ')" != 7f454c46 ] \
   || [ "$(dd if="$f" bs=1 skip=8 count=3 2>/dev/null | od -An -tx1 | tr -d ' ')" != 414902 ]; then
  die "Il file scaricato non è un AppImage."
fi
info "Scaricato da $host, SHA-256 $(sha256sum "$f" | cut -d' ' -f1)"
chmod 755 "$f"

info "Integro l'AppImage con Gear Lever"
gearlever --integrate "$f" -y
path="$(epic_installed)"
[ -n "$path" ] || die "Gear Lever non risulta averlo integrato: controlla con flatpak run $GEARLEVER --list-installed"
# Aggiornamenti dall'URL fisso di Epic (con --integrate --update-url Gear Lever 4.6 non lo salva).
info "Sorgente degli aggiornamenti in Gear Lever: URL di download di Epic"
gearlever --set-update-source "$path" --manager StaticFileUpdater "url=$EPIC_URL"
ok "Epic Games Launcher in $path, nel menu delle applicazioni (Giochi)."
ok "Al primo avvio accedi con il tuo account; il login nel browser torna al launcher (com.epicgames.launcher://)."
