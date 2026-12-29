#!/usr/bin/env bash
# Sezione 3: primo avvio. Download paralleli di DNF, limite delle istanze inotify, protezione
# da ptrace (con il comando ptrace-scope), hostname statico e pulizia dei residui della sessione live. L'aggiornamento completo
# del sistema resta un comando manuale nel README, da lanciare subito dopo.
# Variabili: NEW_HOSTNAME (hostname statico da impostare se manca, senza chiederlo).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

# Default di dnf5 su F45: 3. Gli altri ritocchi classici restano ai default: fastestmirror
# misura solo la latenza (la metalink Fedora ordina già i mirror), defaultyes è una preferenza.
DNF_DROPIN=/etc/dnf/libdnf5.conf.d/90-custom-settings.conf
info "DNF: download paralleli ($DNF_DROPIN)"
install -Dm644 /dev/stdin "$DNF_DROPIN" <<'EOF'
# Generato da scripts/03-first-boot.sh (§3)
[main]
max_parallel_downloads=10
EOF
ok "max_parallel_downloads=10"

# Istanze inotify per utente: il default del kernel (128, Fedora non lo cambia) si esaurisce
# con VS Code e i suoi language server, Dolphin/Krusader, Baloo, Steam. Ogni istanza ha comunque
# il suo limite di watch (fs.inotify.max_user_watches, che il kernel scala con la RAM).
#
# ptrace_scope=1 (§3.2): un processo può leggere e controllare solo i propri discendenti o chi lo
# autorizza. È il default del kernel, ma su KDE plasma-drkonqi -> elfutils installa (Recommends)
# yama-ptrace-enable, che con 10-default-yama-scope.conf lo riporta a 0. Il 90 di questo file
# viene letto dopo il 10. Non 2: romperebbe l'eccezione usata da Wine/Proton e l'avvio con gdb.
SYSCTL_DROPIN=/etc/sysctl.d/90-fedora-guide.conf
info "sysctl: istanze inotify e protezione da ptrace ($SYSCTL_DROPIN)"
install -Dm644 /dev/stdin "$SYSCTL_DROPIN" <<'EOF'
# Generato da scripts/03-first-boot.sh (§3)
fs.inotify.max_user_instances = 256
kernel.yama.ptrace_scope = 1
EOF
/usr/lib/systemd/systemd-sysctl "$SYSCTL_DROPIN"   # applica subito, senza procps
ok "fs.inotify.max_user_instances=256, kernel.yama.ptrace_scope=1"
# Comando e voce di menu per cambiarlo a caldo, fino al riavvio (§3.2).
install -Dm755 ../configs/bin/ptrace-scope /usr/local/bin/ptrace-scope
install -Dm644 ../configs/applications/ptrace-scope.desktop /usr/local/share/applications/ptrace-scope.desktop
ok "Comando ptrace-scope e voce di menu \"Set ptrace_scope\" installati"

# plasma-setup chiede un hostname ma non lo salva (verificato su F45, novembre 2026):
# /etc/hostname resta vuoto e il nome in uso è il default di systemd ("fedora") finché
# NetworkManager non lo sostituisce con quello del DNS inverso. Non c'è quindi un nome
# affidabile da copiare: se manca quello statico, lo si chiede (o si passa NEW_HOSTNAME).
info "Hostname"
static="$(hostnamectl hostname --static 2>/dev/null || true)"
if [ -n "$static" ]; then
  ok "Hostname statico già impostato: $static"
else
  name="${NEW_HOSTNAME:-}"
  if [ -z "$name" ] && [ -t 0 ]; then
    read -r -p "Hostname statico non impostato. Nome per questo computer: " name
  fi
  if [ -n "$name" ]; then
    hostnamectl hostname --static "$name"   # rifiuta da solo i nomi non validi
    ok "Hostname statico impostato: $(hostnamectl hostname --static)"
  else
    warn "Hostname statico non impostato: sudo hostnamectl hostname <nome>"
  fi
fi

# anaconda-live resta installato dopo l'installazione: serve solo nella sessione live (lancio
# dell'installer) e al login avvia liveinst-setup, che esce subito. Si toglie con la sola
# dipendenza rimasta senza uso (python3-dbus-next).
if pkg_installed anaconda-live; then
  info "Rimuovo anaconda-live (residuo della sessione live)"
  dnf remove -y anaconda-live
  ok "anaconda-live rimosso"
fi
