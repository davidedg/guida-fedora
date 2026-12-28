#!/usr/bin/env bash
# Sezione 5.1.1: KeePassXC come portachiavi (Secret Service) di Brave Origin, al posto di KWallet.
# KeePassXC mostra quale programma chiede un segreto e lascia decidere; KWallet, una volta
# aperto, li dà a qualunque programma dell'utente. KWallet resta per il Wi-Fi e le app KDE.
#
# Va lanciato DUE volte, dentro la sessione Plasma e con Brave Origin chiuso:
#   1. crea il database (la password la chiede keepassxc-cli, due volte), l'istanza dedicata di
#      KeePassXC e le regole KWin, e spegne il Secret Service di KWallet; poi si esce dalla
#      sessione e si rientra, perché KWallet lo rilascia solo al login;
#   2. dopo il login, fa usare KeePassXC a Brave Origin (opzioni nei file .desktop).
# Se Brave ha già cookie o password, la sua chiave passa da KWallet a KeePassXC: con una
# chiave diversa andrebbero persi. Un database che esiste già non viene mai ricreato.
# Variabili: KWIN_RULES = on (default) | off: finestre di sblocco e autorizzazione sempre in
# primo piano.
# Idempotente: si può rilanciare, per esempio dopo aver installato una web app di Brave.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

KWIN_RULES="${KWIN_RULES:-on}"
case "$KWIN_RULES" in on|off) ;; *) die "KWIN_RULES='$KWIN_RULES' non riconosciuto (usa on o off)" ;; esac
REAL_USER="${SUDO_USER:-$USER}"
[ "$REAL_USER" != root ] || die "Lancia lo script con sudo da utente normale: le impostazioni sono per il tuo utente"
uid="$(id -u "$REAL_USER")"
home="$(getent passwd "$REAL_USER" | cut -d: -f6)"
run="/run/user/$uid"
[ -S "$run/bus" ] || die "Nessuna sessione di $REAL_USER: lancia lo script da un terminale dentro Plasma"
as_user() {
  runuser -u "$REAL_USER" -- env -u XDG_CONFIG_HOME -u XDG_DATA_HOME -u XDG_STATE_HOME HOME="$home" \
    XDG_RUNTIME_DIR="$run" DBUS_SESSION_BUS_ADDRESS="unix:path=$run/bus" "$@"
}

CONF="$home/.config"
DATA="$home/.local/share"
DB="$DATA/keepassxc/secret-service.kdbx"
BRAVE_DIR="$CONF/BraveSoftware/Brave-Origin"
BRAVE_KEY_NAME="Brave Safe Storage"
# Attributi con cui Brave cerca la propria chiave nel Secret Service
BRAVE_SCHEMA=chrome_libsecret_os_crypt_password_v2
# Senza DbusSecretPortal disattivato Brave interroga anche KWallet, attraverso il portale, e le
# schede restano appese finché KWallet non risponde.
BRAVE_OPTS="--password-store=gnome-libsecret --disable-features=DbusSecretPortal"

if pgrep -u "$REAL_USER" -f 'brave-origin/brave' >/dev/null; then
  die "Brave Origin è aperto: chiudilo del tutto e rilancia lo script"
fi
for c in keepassxc-cli:keepassxc secret-tool:libsecret; do
  command -v "${c%%:*}" >/dev/null || dnf install -y "${c##*:}"
done
command -v kwriteconfig6 >/dev/null || die "kwriteconfig6 non trovato: non è una sessione Plasma?"

put() {  # put <file in configs/keepassxc> <destinazione>: installa come utente
  as_user mkdir -p "${2%/*}"
  as_user sh -c 'cat > "$1"' sh "$2" < "../configs/keepassxc/$1"
}

# --- Segreti già cifrati nei profili di Brave ------------------------------------------------
# Conta per formato: v11 = chiave nel portachiavi (si trasferisce), v12 = chiave del portale
# KWallet (non si trasferisce: con DbusSecretPortal disattivato non sarebbe più leggibile).
n_v11=0 n_v12=0
if [ -d "$BRAVE_DIR" ]; then
  counts="$(as_user python3 -I - "$BRAVE_DIR" <<'PY'
import pathlib, sqlite3, sys
n = {b"v11": 0, b"v12": 0}
specs = (("Network/Cookies", "cookies", "encrypted_value"), ("Cookies", "cookies", "encrypted_value"),
         ("Login Data", "logins", "password_value"), ("Login Data For Account", "logins", "password_value"),
         ("Web Data", "credit_cards", "card_number_encrypted"), ("Web Data", "token_service", "encrypted_token"))
for prefs in pathlib.Path(sys.argv[1]).glob("*/Preferences"):
    for rel, table, col in specs:
        db = prefs.parent / rel
        if not db.exists():
            continue
        con = sqlite3.connect(db.as_uri() + "?mode=ro&immutable=1", uri=True)
        if con.execute("SELECT 1 FROM sqlite_master WHERE type='table' AND name=?", (table,)).fetchone():
            for (v,) in con.execute("SELECT %s FROM %s" % (col, table)):
                p = bytes(v)[:3] if isinstance(v, bytes) else b""
                if p in n:
                    n[p] += 1
        con.close()
print(n[b"v11"], n[b"v12"])
PY
)" || die "Non riesco a leggere i profili di Brave Origin in $BRAVE_DIR"
  read -r n_v11 n_v12 <<<"$counts"
fi
[ "$n_v12" -eq 0 ] || die "Brave Origin ha $n_v12 segreti cifrati con la chiave del portale di KWallet (v12): non si possono trasferire e andrebbero persi. Non ho cambiato nulla"

# Vero se Brave è già passato a KeePassXC (il lanciatore principale ha le opzioni).
brave_switched() { grep -qs -- '^Exec=.*--password-store=gnome-libsecret' "$DATA/applications/brave-origin.desktop"; }

# Chiave di Brave in KWallet, vuota se non c'è. kwallet-query scrive gli errori su stdout: si
# accetta solo ciò che ha la forma della chiave (base64).
kwallet_brave_key() {
  local wallet k
  wallet="$(as_user kreadconfig6 --file kwalletrc --group Wallet --key 'Default Wallet' --default kdewallet)"
  k="$(as_user env QT_QPA_PLATFORM=offscreen timeout 120 kwallet-query -f 'Brave Keys' -r "$BRAVE_KEY_NAME" "$wallet" 2>/dev/null)" || k=""
  [[ "$k" =~ ^[A-Za-z0-9+/]{16,}={0,2}$ ]] || k=""
  printf '%s' "$k"
}
key=""
if [ "$n_v11" -gt 0 ] && { [ ! -e "$DB" ] || ! brave_switched; }; then
  info "Brave Origin ha già dati cifrati: leggo la sua chiave da KWallet (se è chiuso, sbloccalo)"
  key="$(kwallet_brave_key)"
fi

# --- Database --------------------------------------------------------------------------------
# keepassxc-cli db-create non sa dire quale gruppo esporre al Secret Service: senza, KeePassXC
# non offre il database a nessuno. Si importa quindi un XML minimo che lo contiene già
# (FDO_SECRETS_EXPOSED_GROUP) e, se serve, con la chiave di Brave. L'XML sta in $run (in RAM).
xml=""
cleanup() { [ -z "$xml" ] || rm -f -- "$xml"; }
trap cleanup EXIT
if [ -e "$DB" ]; then
  ok "Il database esiste già, non lo tocco: $DB"
else
  if [ "$n_v11" -gt 0 ] && [ -z "$key" ]; then
    die "Brave Origin ha $n_v11 segreti cifrati ma in KWallet non trovo la sua chiave: con un database vuoto andrebbero persi. Non ho cambiato nulla. Se avevi già il database, ripristinalo da un backup in $DB"
  fi
  as_user mkdir -p "${DB%/*}"
  as_user chmod 700 "${DB%/*}"
  xml="$(as_user mktemp "$run/secret-service.XXXXXX")"
  printf '%s' "$key" | as_user python3 -I -c '
import base64, sys, uuid
from xml.sax.saxutils import escape
path, title, schema = sys.argv[1:]
key = sys.stdin.read()
group = uuid.uuid4()
b64 = lambda u: base64.b64encode(u.bytes).decode()
s = lambda k, v, a="": "<String><Key>%s</Key><Value%s>%s</Value></String>" % (escape(k), a, escape(v))
entry = "" if not key else "<Entry><UUID>%s</UUID>%s%s%s%s</Entry>" % (
    b64(uuid.uuid4()), s("Title", title), s("Password", key, " ProtectInMemory=\"True\""),
    s("application", "brave"), s("xdg:schema", schema))
open(path, "w").write("""<?xml version="1.0" encoding="UTF-8"?>
<KeePassFile><Meta><DatabaseName>secret-service</DatabaseName>
<MemoryProtection><ProtectPassword>True</ProtectPassword></MemoryProtection>
<CustomData><Item><Key>FDO_SECRETS_EXPOSED_GROUP</Key><Value>{%s}</Value></Item></CustomData></Meta>
<Root><Group><UUID>%s</UUID><Name>Secret Service</Name>%s</Group></Root></KeePassFile>
""" % (group, b64(group), entry))
' "$xml" "$BRAVE_KEY_NAME" "$BRAVE_SCHEMA"
  info "Creo il database: scegli la sua password (non la ricorda nessun altro)"
  for try in 1 2 3; do
    as_user keepassxc-cli import --set-password "$xml" "$DB" && break
    [ "$try" -lt 3 ] || die "Database non creato. Non ho cambiato nulla: rilancia lo script"
    warn "Riprova"
  done
  cleanup; xml=""
  as_user chmod 600 "$DB"
  ok "Database creato: $DB$([ -z "$key" ] || echo ' (contiene la chiave di Brave)')"
fi

# --- Istanza dedicata -----------------------------------------------------------------------
if [ -e "$CONF/keepassxc/secret-service.ini" ]; then
  ok "Impostazioni dell'istanza dedicata già presenti: non le tocco"
else
  put secret-service.ini "$CONF/keepassxc/secret-service.ini"
fi
put keepassxc-secret-service.service "$CONF/systemd/user/keepassxc-secret-service.service"
put org.freedesktop.secrets.service "$DATA/dbus-1/services/org.freedesktop.secrets.service"
as_user systemctl --user daemon-reload
as_user busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus ReloadConfig >/dev/null

# Il Secret Service lo offre un solo programma: né il KeePassXC normale né KWallet. sed e non
# kwriteconfig6, che riscriverebbe anche il resto del file di KeePassXC.
kpx_ini="$CONF/keepassxc/keepassxc.ini"
if [ -e "$kpx_ini" ] && sed -n '/^\[FdoSecrets\]/,/^\[/p' "$kpx_ini" | grep -q '^Enabled=true'; then
  as_user sed -i '/^\[FdoSecrets\]/,/^\[/s/^Enabled=true/Enabled=false/' "$kpx_ini"
  warn "Spento il Secret Service nel KeePassXC normale: se è aperto, chiudilo e riaprilo"
fi
as_user kwriteconfig6 --file kwalletrc --group org.freedesktop.secrets --key apiEnabled --type bool false
ok "Secret Service affidato all'istanza dedicata di KeePassXC"

# --- Regole KWin ----------------------------------------------------------------------------
# Livello overlay: sopra ogni altra finestra. fsplevel=0: possono prendere il focus. I titoli
# sono quelli dell'interfaccia in inglese. Identificativi fissi: rilanciando non si duplicano.
kwin_rule() {  # kwin_rule <id> <chiave=valore>...
  local id="$1" kv order; shift
  for kv in "$@"; do
    as_user kwriteconfig6 --file kwinrulesrc --group "$id" --key "${kv%%=*}" -- "${kv#*=}"
  done
  order="$(as_user kreadconfig6 --file kwinrulesrc --group General --key Order)"
  case ",$order," in *",$id,"*) ;; *)
    as_user kwriteconfig6 --file kwinrulesrc --group General --key Order "${order:+$order,}$id" ;;
  esac
}
if [ "$KWIN_RULES" = on ]; then
  kpx=(wmclass="keepassxc org.keepassxc.KeePassXC" wmclasscomplete=true wmclassmatch=1)
  overlay=(layer=overlay layerrule=2)
  focus=(fsplevel=0 fsplevelrule=2)
  kwin_rule ddc0f687-c2e2-4ae2-b8af-a848c3b76c6d Description="PolKit Authentication Required" \
    "${overlay[@]}" "${focus[@]}" title="Authentication Required" titlematch=1 \
    wmclass=org.kde.polkit-kde-authentication-agent-1 wmclassmatch=1
  kwin_rule abe20005-6787-45b7-b6de-da6055e6c9e0 Description="KeePassXC - Access Request" \
    "${overlay[@]}" "${focus[@]}" "${kpx[@]}" titlematch=3 \
    title="KeePassXC - Access Request|Unlock Database - KeePassXC"
  kwin_rule 3100b780-b1cd-443b-bc3d-d8976312d13f Description="KeePassXC - Secret Service" \
    "${overlay[@]}" "${kpx[@]}" titlematch=3 title='^secret-service.* - KeePassXC$'
  as_user busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure >/dev/null 2>&1 \
    || warn "KWin non risponde: le regole valgono dal prossimo login"
  ok "Regole KWin: richieste di KeePassXC e PolKit sempre in primo piano"
fi

# --- Chi offre ora il Secret Service? -------------------------------------------------------
# KWallet legge apiEnabled solo all'avvio e tiene il nome D-Bus fino al logout. Se Brave partisse
# adesso con le nuove opzioni, cercherebbe la chiave nel posto sbagliato e perderebbe i cookie.
# Nessun proprietario va bene: alla prima richiesta D-Bus avvia l'istanza dedicata.
owner="$(as_user busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus \
  GetConnectionUnixProcessID s org.freedesktop.secrets 2>/dev/null | awk '{print $2}')" || owner=""
if [ -n "$owner" ] && ! tr '\0' ' ' < "/proc/$owner/cmdline" | grep -q 'keepassxc/secret-service.ini'; then
  warn "Il Secret Service è ancora in mano a $(cat "/proc/$owner/comm")"
  warn "Esci dalla sessione, rientra e, PRIMA di aprire Brave Origin, rilancia:"
  warn "  cd $(printf %q "$(dirname "$PWD")") && sudo bash scripts/$FG_SCRIPT"
  exit 0
fi

# --- Brave Origin ---------------------------------------------------------------------------
if ! pkg_installed brave-origin; then
  ok "Brave Origin non è installato: KeePassXC è pronto per le altre app che usano il Secret Service"
  exit 0
fi
ss_attrs=(application brave xdg:schema "$BRAVE_SCHEMA")
if [ "$n_v11" -gt 0 ] && ! brave_switched; then
  info "Controllo che KeePassXC abbia la chiave di Brave: sblocca il database e consenti l'accesso"
  found="$(as_user secret-tool lookup "${ss_attrs[@]}" 2>/dev/null)" || found=""
  if [ -z "$found" ] && [ -n "$key" ]; then
    warn "KeePassXC non ha dato la chiave di Brave: o manca nel database, o hai annullato la richiesta"
    confirm "Copio nel database quella di KWallet?" || die "Lanciatori di Brave non modificati"
    printf '%s' "$key" | as_user secret-tool store --label="$BRAVE_KEY_NAME" "${ss_attrs[@]}" \
      || die "Chiave non salvata: lanciatori di Brave non modificati"
    found="$(as_user secret-tool lookup "${ss_attrs[@]}" 2>/dev/null)" || found=""
  fi
  [ -n "$found" ] || die "Brave Origin ha dati cifrati ma KeePassXC non ha la sua chiave: lanciatori non modificati"
  if [ -n "$key" ] && [ "$key" != "$found" ]; then
    die "KWallet e KeePassXC hanno due chiavi diverse per Brave: lanciatori non modificati. Elimina quella sbagliata e rilancia"
  fi
  ok "KeePassXC ha la chiave di Brave"
fi

# Copie per l'utente dei due lanciatori del pacchetto (il secondo è nascosto), che precedono
# quelle di sistema, più le web app installate da Brave.
as_user mkdir -p "$DATA/applications"
for f in brave-origin.desktop com.brave.Origin.desktop; do
  [ -e "$DATA/applications/$f" ] || [ ! -e "/usr/share/applications/$f" ] \
    || as_user cp "/usr/share/applications/$f" "$DATA/applications/$f"
done
for f in "$DATA"/applications/*.desktop; do
  grep -qsE '^Exec=[^ ]*brave-origin' "$f" || continue
  if grep -E '^Exec=[^ ]*brave-origin' "$f" | grep -qv -- '--password-store='; then
    info "Aggiungo le opzioni a ${f/#$home/\~}"
  fi
  as_user sed -i -E "/--password-store=/!s#^(Exec=[^ ]*brave-origin[^ ]*)#\1 $BRAVE_OPTS#" "$f"
done
brave_switched || die "Opzioni non trovate in $DATA/applications/brave-origin.desktop: controllalo a mano"
ok "Brave Origin impostato con $BRAVE_OPTS"
warn "Ora puoi aprire Brave Origin dal menu. NON aprirlo da terminale: senza le opzioni userebbe KWallet"
if [ "$n_v11" -gt 0 ]; then
  info "Quando hai verificato che i siti ti riconoscono ancora, puoi togliere da KWallet la cartella 'Brave Keys' (kwalletmanager)"
fi
