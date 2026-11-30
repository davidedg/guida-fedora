#!/usr/bin/env bash
# Sezione 13.7: UPS CyberPower via Network UPS Tools (NUT), in modalità standalone
# (UPS collegato via USB a questa macchina, che lo controlla e si spegne da sola).
# Rilanciabile: ogni passo controlla se è già stato fatto. L'UPS deve essere collegato.
# Variabili: UPS_NAME (default cyberpower, nome dell'UPS in ups.conf: ups@localhost).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

UPS_NAME="${UPS_NAME:-cyberpower}"   # nome della sezione in ups.conf (ups@localhost)
MON_USER="monuser"                   # utente upsd usato da upsmon
CONF=/etc/ups

dnf install -y nut nut-client

# Righe non commentate di un file di configurazione NUT
active() { grep -vE '^[[:space:]]*(#|$)' "$1" || true; }

# --- ups.conf: sezione dell'UPS dall'autodetect USB -------------------------------------
if active "$CONF/ups.conf" | grep -qF "[$UPS_NAME]"; then
  ok "ups.conf: sezione [$UPS_NAME] già presente"
else
  info "Cerco l'UPS sul bus USB (nut-scanner -U)..."
  scan="$(nut-scanner -U -N -q 2>/dev/null || true)"
  found="$(grep -c '^\[' <<<"$scan" || true)"
  [[ "$found" -eq 0 ]] && die "Nessun UPS trovato via USB: collegalo (cavo USB dati) e rilancia lo script."
  [[ "$found" -gt 1 ]] && die "Trovati $found dispositivi: aggiungi a mano in $CONF/ups.conf la sezione [$UPS_NAME] scegliendo da:
$scan"
  {
    printf '\n# Aggiunto da 13-devices--nut.sh (§13.7) con: nut-scanner -U\n'
    sed -E "s/^\[.*\]$/[$UPS_NAME]/" <<<"$scan"
  } >>"$CONF/ups.conf"
  ok "ups.conf: aggiunta la sezione [$UPS_NAME]"
  sed -n "/^\[$UPS_NAME\]/,\$p" "$CONF/ups.conf"
fi

# --- nut.conf: modalità standalone (il default MODE=none non avvia nulla) ---------------
if active "$CONF/nut.conf" | grep -qE '^[[:space:]]*MODE[[:space:]]*=[[:space:]]*"?standalone"?'; then
  ok "nut.conf: MODE=standalone già impostato"
elif active "$CONF/nut.conf" | grep -qE '^[[:space:]]*MODE[[:space:]]*='; then
  sed -i -E 's/^[[:space:]]*MODE[[:space:]]*=.*/MODE=standalone/' "$CONF/nut.conf"
  ok "nut.conf: MODE=standalone"
else
  echo "MODE=standalone" >>"$CONF/nut.conf"
  ok "nut.conf: MODE=standalone"
fi

# --- upsd.users: utente per upsmon con password casuale ---------------------------------
# Password solo alfanumerica: finisce senza virgolette in upsd.users e upsmon.conf.
mon_password() {
  awk -v u="[$MON_USER]" '
    /^[[:space:]]*\[/ { insec = ($1 == u); next }
    insec && $1 == "password" { sub(/^[^=]*=[[:space:]]*/, ""); gsub(/"/, ""); print; exit }
  ' "$CONF/upsd.users"
}
if active "$CONF/upsd.users" | grep -qF "[$MON_USER]"; then
  ok "upsd.users: utente $MON_USER già presente"
else
  pw="$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')"
  printf '\n# Aggiunto da 13-devices--nut.sh (§13.7): usato da upsmon (upsmon.conf)\n[%s]\n\tpassword = %s\n\tupsmon primary\n' \
    "$MON_USER" "$pw" >>"$CONF/upsd.users"
  ok "upsd.users: creato l'utente $MON_USER (password casuale)"
fi
pw="$(mon_password)"
[[ -n "$pw" ]] || die "upsd.users: l'utente $MON_USER non ha una password leggibile, correggi a mano."

# --- upsmon.conf: monitoraggio dell'UPS locale come primary -----------------------------
# Si aggiunge solo la riga MONITOR: il resto del file del pacchetto (SHUTDOWNCMD,
# POWERDOWNFLAG per spegnere l'UPS dopo lo shutdown, FINALDELAY, ...) resta com'è.
if active "$CONF/upsmon.conf" | grep -qE "^[[:space:]]*MONITOR[[:space:]]+$UPS_NAME@localhost[[:space:]]"; then
  ok "upsmon.conf: MONITOR $UPS_NAME@localhost già presente"
else
  printf '\n# Aggiunto da 13-devices--nut.sh (§13.7)\nMONITOR %s@localhost 1 %s %s primary\n' \
    "$UPS_NAME" "$MON_USER" "$pw" >>"$CONF/upsmon.conf"
  ok "upsmon.conf: aggiunto MONITOR $UPS_NAME@localhost"
fi

# I file contengono la password: restano root:nut 0640 come nel pacchetto
chown root:nut "$CONF"/{ups.conf,nut.conf,upsd.users,upsmon.conf}
chmod 0640 "$CONF"/{ups.conf,nut.conf,upsd.users,upsmon.conf}
command -v selinuxenabled >/dev/null && selinuxenabled && restorecon -R "$CONF"

# --- Servizi -----------------------------------------------------------------------------
# Le preset Fedora le lasciano disabilitate. nut-driver-enumerator crea un nut-driver@<nome>
# per ogni sezione di ups.conf (il .path lo rilancia quando il file cambia).
systemctl enable nut-driver-enumerator.path nut-driver-enumerator.service \
  nut-driver.target nut-server.service nut-monitor.service nut.target
systemctl restart nut-driver-enumerator.service
systemctl restart nut-driver.target nut-server.service nut-monitor.service

# --- Verifica ----------------------------------------------------------------------------
status=""
for _ in $(seq 1 20); do   # WAIT = driver ancora in avvio
  status="$(upsc "$UPS_NAME@localhost" ups.status 2>/dev/null || true)"
  [[ -n "$status" && "$status" != WAIT ]] && break
  sleep 1
done
if [[ -n "$status" && "$status" != WAIT ]]; then
  ok "UPS $UPS_NAME raggiungibile, stato: $status (OL = rete, OB = batteria, LB = batteria scarica)"
else
  warn "upsc non risponde: controlla journalctl -u nut-driver@$UPS_NAME -u nut-server"
fi
clients=""
for _ in $(seq 1 10); do
  clients="$(upsc -c "$UPS_NAME@localhost" 2>/dev/null || true)"
  [[ -n "$clients" ]] && break
  sleep 1
done
if [[ -n "$clients" ]]; then
  ok "upsmon collegato a upsd (login di $MON_USER riuscito)"
else
  warn "upsmon non risulta collegato: controlla journalctl -u nut-monitor"
fi

warn "Non installare/eseguire anche PowerPanel Personal (CyberPower) insieme a NUT: possono entrare in conflitto sullo shutdown."
