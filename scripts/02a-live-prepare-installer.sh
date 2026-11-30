#!/usr/bin/env bash
# Sezione 2 (passo 4): da eseguire nella SESSIONE LIVE, PRIMA di avviare l'installer.
# Prepara Anaconda (solo in RAM, la ISO non viene toccata) perché "Usa l'intero disco"
# produca il layout di §1.2/§1.3:
#   1. installa il drop-in configs/anaconda/99-fedora-guide.conf (subvolumi + zstd:1);
#   2. disattiva la /boot separata che Anaconda aggiunge di default (kernel nel subvolume root).
# Il punto 2 modifica il codice Python di Anaconda nel live: se la versione di Anaconda
# cambia e i pattern non combaciano più, lo script si ferma senza modificare nulla.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

DROPIN_SRC="../configs/anaconda/99-fedora-guide.conf"
DROPIN_DST="/etc/anaconda/conf.d/99-fedora-guide.conf"

[ -d /run/initramfs/live ] || [ -e /usr/bin/liveinst ] \
  || die "Non sembra una sessione live Fedora: questo script va eseguito solo dal live USB."
[ -f "$DROPIN_SRC" ] || die "Drop-in non trovato: $DROPIN_SRC"

if pgrep -x anaconda >/dev/null; then
  die "L'installer è già in esecuzione: chiudilo, rilancia questo script e poi riavvia l'installer."
fi

PYANACONDA="$(ls -d /usr/lib64/python3*/site-packages/pyanaconda 2>/dev/null | head -n1)"
[ -n "$PYANACONDA" ] || die "pyanaconda non trovato in /usr/lib64/python3*/site-packages"
info "Anaconda trovato in: $PYANACONDA"

info "Patch di Anaconda (backup *.bkp accanto ai file originali)"
python3 - "$PYANACONDA" <<'PY'
import pathlib, re, shutil, sys

root = pathlib.Path(sys.argv[1])
patches = [
    # (file, regex, sostituzione, descrizione)
    ("modules/storage/platform.py",
     r'return PartSpec\(\s*mountpoint="/boot",\s*size=Size\("[^"]+"\)\s*\)',
     "return None",
     "nessuna /boot separata nel partizionamento automatico"),
]

# Prima verifica tutto, poi scrive: o si applicano tutte le patch o nessuna.
pending = []
for rel, pattern, repl, desc in patches:
    path = root / rel
    src = path.read_text()
    new, n = re.subn(pattern, repl, src, flags=re.MULTILINE)
    if n == 1:
        pending.append((path, new, desc))
    elif n == 0 and path.with_name(path.name + ".bkp").exists():
        # Il backup esiste solo se questo script ha già patchato il file (rilancio).
        print(f"[ OK ] già applicata: {desc}")
    else:
        sys.exit(f"[FAIL] {rel}: trovate {n} occorrenze invece di 1 — Anaconda è cambiato, "
                 "aggiorna lo script prima di procedere.")

for path, new, desc in pending:
    shutil.copy2(path, path.with_name(path.name + ".bkp"))
    path.write_text(new)
    print(f"[ OK ] patch applicata: {desc}")
PY

info "Installo il drop-in Anaconda in $DROPIN_DST"
install -Dm644 "$DROPIN_SRC" "$DROPIN_DST"

ok "Installer pronto. Ora:"
cat <<'EOF'
  1. Avvia "Install to Hard Drive" (Installa su disco).
  2. Disco di destinazione: SOLO il Samsung 9100 Pro 8TB (mai il 990 Pro di Windows, §1.1).
  3. Modalità: "Usa l'intero disco" (Use entire disk).
  4. Cifratura: lasciala DISATTIVATA (la guida non usa LUKS, §1.2).
  5. Nel riepilogo verifica: ESP vfat + UNA partizione btrfs, nessuna /boot.
  6. A installazione finita NON riavviare: esegui sudo bash scripts/02b-live-finalize-install.sh
EOF
