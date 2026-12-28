#!/usr/bin/env bash
# Sezione 51: kernel OGC (Open Gaming Collective, lo stesso di Bazzite) per i giochi con
# Easy Anti-Cheat v2, accanto al kernel CachyOS (§11) che resta il predefinito. Kernel e modulo
# NVIDIA arrivano dalle immagini di Universal Blue (ghcr.io/ublue-os), firmati con la loro
# chiave "ublue kernel": skopeo verifica la firma sigstore dell'immagine con la chiave pubblica
# di Universal Blue, e lo script controlla firma del kernel e del modulo prima di installarli.
# Imposta anche: argomenti EAC solo sulla voce OGC, DKMS e mcelog esclusi sui kernel OGC,
# installonly_limit=5, versione del driver NVIDIA bloccata su quella del modulo OGC, chiave
# "ublue kernel" in coda per la registrazione MOK (password: universalblue).
# Rilanciarlo aggiorna kernel e modulo all'ultima versione pubblicata e toglie i kernel OGC vecchi.
# Variabili:
#   OGC_TAG=<tag>   versione da installare (default: l'ultima, es. ogc-45-7.3.8-ogc4.1.fc45.x86_64)
#   OGC_REMOVE=1    disinstalla: kernel OGC, modulo, blocco del driver e impostazioni; chiede se
#                   togliere anche la chiave "ublue kernel" dalle MOK
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
source lib/common.sh
require_root

FEDORA="$(rpm -E %fedora)"
# Chiave pubblica sigstore delle immagini e certificato di firma di kernel e moduli, dal repo
# ublue-os/akmods. Valori fissati: se cambiano, lo script si ferma invece di fidarsi.
AKMODS_RAW=https://raw.githubusercontent.com/ublue-os/akmods/main
COSIGN_PUB_SHA256=af78ecfda6eb21c35195af3739341715e9cfc3f2f5911dd9c10b0670547bf6e8
UBLUE_CERT_FPR=4E:5C:68:47:4C:B1:33:FD:89:84:D9:59:97:62:CE:CE:91:00:C3:E6:CD:8A:97:09:AE:AA:BD:85:DD:9E:70:D1
MOK_PASSWORD=universalblue   # la stessa di Bazzite (ujust enroll-secure-boot-key)

# Argomenti che EAC v2 vuole sulla riga di comando (§51); lockdown=integrity c'è già (§11).
EAC_ARGS="lockdown=integrity iommu.passthrough=0 intel_iommu=on sysctl.kernel.kexec_load_disabled=1"

DKMS_WRAPPER=/etc/kernel/install.d/40-dkms.install
DKMS_DROPIN=/etc/systemd/system/dkms.service.d/50-fedora-guide-ogc.conf
MCELOG_DROPIN=/etc/systemd/system/mcelog.service.d/50-fedora-guide-ogc.conf
DNF_DROPIN=/etc/dnf/libdnf5.conf.d/91-ogc-kernel.conf
MARKER="Generato da scripts/51-ogc-kernel.sh"
MARKER_OLD="Generato da scripts/50-gaming--eac-ogc.sh"   # nome precedente dello script

# Pacchetti del kernel OGC installati (NEVRA), escluso quello di $1 se indicato.
ogc_kernel_pkgs() {
  rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH} %{RELEASE}\n' 'kernel*' \
    | awk -v skip="${1:-}" '$2 ~ /ogc/ && (skip == "" || index($1, skip) == 0) {print $1}' | sort
}

# Versioni di kernel OGC installate (uname -r).
ogc_kernels() {
  local d
  for d in /lib/modules/*ogc*/; do
    [ -e "${d}vmlinuz" ] && basename "$d"
  done
  return 0
}

# Cartelle vuote rimaste in /lib/modules dai kernel OGC rimossi (la reinstallazione di
# kmod-nvidia lascia extra/nvidia): solo cartelle vuote, solo kernel senza vmlinuz.
ogc_moddirs_clean() {
  local d
  for d in /lib/modules/*ogc*/; do
    [ -d "$d" ] && [ ! -e "${d}vmlinuz" ] && find "$d" -depth -type d -empty -delete
  done
  return 0
}

versionlock_has() {
  local out
  out="$(dnf versionlock list 2>/dev/null || true)"
  [[ "$out" == *"$1"* ]]
}

# ------------------------------------------------------------------------------------------
# Disinstallazione
if [ "${OGC_REMOVE:-0}" = 1 ]; then
  case "$(uname -r)" in
    *ogc*) die "Stai usando il kernel OGC ($(uname -r)): riavvia su CachyOS o Fedora, poi rilancia." ;;
  esac
  mapfile -t pkgs < <(ogc_kernel_pkgs)
  kmod_provides="$(rpm -q --provides kmod-nvidia 2>/dev/null || true)"
  if [[ "$kmod_provides" == *"kernel-modules-for-kernel = "*ogc* ]]; then
    pkgs+=(kmod-nvidia)
  fi
  if [ "${#pkgs[@]}" -gt 0 ]; then
    info "Rimuovo: ${pkgs[*]}"
    dnf remove -y "${pkgs[@]}"
  else
    info "Nessun pacchetto del kernel OGC installato"
  fi
  if versionlock_has nvidia-kmod-common; then
    info "Sblocco la versione del driver NVIDIA"
    dnf versionlock delete nvidia-kmod-common
  fi
  for f in "$DKMS_DROPIN" "$MCELOG_DROPIN" "$DNF_DROPIN"; do
    if [ -e "$f" ]; then rm -f -- "$f"; info "Rimosso $f"; fi
  done
  if [ -e "$DKMS_WRAPPER" ] && grep -qF -e "$MARKER" -e "$MARKER_OLD" "$DKMS_WRAPPER"; then
    rm -f -- "$DKMS_WRAPPER"; info "Rimosso $DKMS_WRAPPER"
  fi
  ogc_moddirs_clean
  rmdir --ignore-fail-on-non-empty /etc/systemd/system/dkms.service.d /etc/systemd/system/mcelog.service.d 2>/dev/null || true
  systemctl daemon-reload

  # La chiave "ublue kernel" serve solo a OGC (e a Bazzite, se è installato su questo PC).
  TMP="$(mktemp -d -p /var/tmp)"
  trap 'rm -rf -- "${TMP:?}"' EXIT
  if curl -fsSL "$AKMODS_RAW/certs/production/KSIGN_20240711.der" -o "$TMP/ublue.der" \
     && [ "$(openssl x509 -inform DER -in "$TMP/ublue.der" -noout -fingerprint -sha256 | cut -d= -f2)" = "$UBLUE_CERT_FPR" ] \
     && mok_enrolled "$TMP/ublue.der"; then
    warn "La chiave \"ublue kernel\" è ancora registrata come MOK. Se su questo PC c'è anche Bazzite, lasciala."
    if [ -t 0 ] && confirm "Metto in coda la rimozione della chiave (conferma al prossimo riavvio, password: $MOK_PASSWORD)?"; then
      mokutil --generate-hash="$MOK_PASSWORD" > "$TMP/hash"
      mokutil --delete "$TMP/ublue.der" --hash-file "$TMP/hash"
      ok "Rimozione in coda: al riavvio scegli Delete MOK in MokManager e inserisci $MOK_PASSWORD"
    fi
  fi
  ok "Kernel OGC disinstallato. Il kernel predefinito resta: $(grubby --default-kernel)"
  exit 0
fi

# ------------------------------------------------------------------------------------------
# Installazione o aggiornamento
[ "$(uname -m)" = x86_64 ] || die "Le immagini OGC esistono solo per x86_64."
SB_STATE="$(mokutil --sb-state 2>&1 || true)"
[[ "$SB_STATE" == *enabled* ]] || warn "Secure Boot non è attivo: EAC v2 lo richiede (§7)."

# Il kernel OGC si chiama "kernel" come quello Fedora e conta nello stesso limite di versioni
# installate. Per dnf 7.3.8-300 (Fedora) è più recente di 7.3.8-ogc4.1: con il limite di
# default (3) bastano due aggiornamenti del kernel Fedora perché l'OGC venga rimosso.
info "DNF: installonly_limit=5 ($DNF_DROPIN)"
install -Dm644 /dev/stdin "$DNF_DROPIN" <<EOF
# $MARKER (§51): il kernel OGC conta nel limite dei kernel Fedora.
[main]
installonly_limit=5
EOF

info "Strumenti: skopeo, sbsigntools, grubby, cpio"
dnf install -y skopeo sbsigntools grubby cpio

TMP="$(mktemp -d -p /var/tmp)"   # /var/tmp: le immagini pesano centinaia di MB, /tmp è in RAM
trap 'rm -rf -- "${TMP:?}"' EXIT

info "Chiavi di Universal Blue ($AKMODS_RAW)"
curl -fsSL "$AKMODS_RAW/cosign.pub" -o "$TMP/cosign.pub"
[ "$(sha256sum "$TMP/cosign.pub" | cut -d' ' -f1)" = "$COSIGN_PUB_SHA256" ] \
  || die "cosign.pub di Universal Blue diverso da quello atteso: non procedo."
curl -fsSL "$AKMODS_RAW/certs/production/KSIGN_20240711.der" -o "$TMP/ublue.der"
[ "$(openssl x509 -inform DER -in "$TMP/ublue.der" -noout -fingerprint -sha256 | cut -d= -f2)" = "$UBLUE_CERT_FPR" ] \
  || die "Certificato \"ublue kernel\" diverso da quello atteso: non procedo."
openssl x509 -inform DER -in "$TMP/ublue.der" -out "$TMP/ublue.pem"
UBLUE_SERIAL="$(openssl x509 -inform DER -in "$TMP/ublue.der" -noout -serial | cut -d= -f2 | tr -d ':' | tr '[:lower:]' '[:upper:]')"
ok "Chiave delle immagini e certificato \"ublue kernel\" verificati"

# Con il driver NVIDIA serve l'immagine che contiene anche kmod-nvidia (il kernel è lo stesso).
NVIDIA=0
pkg_installed nvidia-kmod-common && NVIDIA=1
if [ "$NVIDIA" = 1 ]; then IMAGE=ghcr.io/ublue-os/akmods-nvidia-open; else IMAGE=ghcr.io/ublue-os/akmods; fi

if [ -n "${OGC_TAG:-}" ]; then
  TAG="$OGC_TAG"
else
  info "Cerco l'ultima versione in $IMAGE"
  TAG="$(skopeo list-tags "docker://$IMAGE" \
    | python3 -I -c 'import json,sys; print("\n".join(json.load(sys.stdin)["Tags"]))' \
    | grep -E "^ogc-${FEDORA}-[0-9][^ ]*\.fc${FEDORA}\.x86_64$" | sort -V | tail -n1)"
  [ -n "$TAG" ] || die "Nessuna immagine ogc-${FEDORA}-* in $IMAGE"
fi
[[ "$TAG" =~ ^ogc-${FEDORA}-([0-9][^/]*\.x86_64)$ ]] || die "Tag non valido: $TAG (atteso ogc-${FEDORA}-<versione>.x86_64)"
KVER="${BASH_REMATCH[1]}"   # es. 7.3.8-ogc4.1.fc45.x86_64
VR="${KVER%.x86_64}"
info "Versione: $KVER"

# Immagine: la policy accetta solo immagini ghcr.io/ublue-os firmate con la chiave verificata.
info "Scarico e verifico la firma di $IMAGE:$TAG"
mkdir -p "$TMP/registries.d" "$TMP/x"
cat > "$TMP/policy.json" <<EOF
{"default": [{"type": "reject"}],
 "transports": {"docker": {"ghcr.io/ublue-os": [{"type": "sigstoreSigned", "keyPath": "$TMP/cosign.pub",
   "signedIdentity": {"type": "matchRepository"}}]}}}
EOF
cat > "$TMP/registries.d/ublue.yaml" <<'EOF'
docker:
  ghcr.io/ublue-os:
    use-sigstore-attachments: true
EOF
skopeo copy -q --policy "$TMP/policy.json" --registries.d "$TMP/registries.d" \
  "docker://$IMAGE:$TAG" "dir:$TMP/img" || die "Immagine non scaricata o firma non valida"
ok "Firma dell'immagine valida"
for layer in $(python3 -I -c 'import json,sys; print(" ".join(l["digest"].split(":")[1] for l in json.load(open(sys.argv[1]))["layers"]))' "$TMP/img/manifest.json"); do
  tar -xf "$TMP/img/$layer" -C "$TMP/x" --wildcards '*kernel-rpms/*' '*rpms/kmods/*' 2>/dev/null || true
done

RPMS=()
for p in kernel kernel-core kernel-modules; do
  f="$TMP/x/kernel-rpms/$p-$KVER.rpm"
  [ -f "$f" ] || die "Manca $p-$KVER.rpm nell'immagine"
  RPMS+=("$f")
done
KMOD=""
if [ "$NVIDIA" = 1 ]; then
  KMOD="$(find "$TMP/x/rpms/kmods" -name "kmod-nvidia-$KVER-*.rpm" | head -n1)"
  [ -n "$KMOD" ] || die "Manca kmod-nvidia per $KVER nell'immagine"
fi

info "Controllo la firma del kernel e del modulo NVIDIA"
mkdir -p "$TMP/v"
( cd "$TMP/v" && rpm2cpio "$TMP/x/kernel-rpms/kernel-core-$KVER.rpm" | cpio -idm --quiet "./lib/modules/$KVER/vmlinuz" )
sbverify --cert "$TMP/ublue.pem" "$TMP/v/lib/modules/$KVER/vmlinuz" >/dev/null 2>&1 \
  || die "vmlinuz non firmato con \"ublue kernel\""
if [ -n "$KMOD" ]; then
  ( cd "$TMP/v" && rpm2cpio "$KMOD" | cpio -idm --quiet "./lib/modules/$KVER/extra/nvidia/nvidia.ko.xz" )
  key="$(modinfo -F sig_key "$TMP/v/lib/modules/$KVER/extra/nvidia/nvidia.ko.xz" | tr -d ':' | tr '[:lower:]' '[:upper:]')"
  [ "$key" = "$UBLUE_SERIAL" ] || die "nvidia.ko non firmato con \"ublue kernel\""
fi
ok "Kernel e modulo firmati con \"ublue kernel\""

# Driver NVIDIA: il modulo OGC dichiara solo nvidia-kmod-common >= versione, ma deve coincidere
# con il driver installato (negativo17, §10), o nell'avvio OGC la GPU non parte. Se negativo17
# ha già la versione del modulo, aggiorna il driver; poi lo blocca su quella versione, così un
# aggiornamento non lo separa dal modulo OGC: rilanciare questo script li aggiorna insieme.
if [ "$NVIDIA" = 1 ]; then
  want="$(rpm -qp --qf '%{EPOCH}:%{VERSION}' "$KMOD")"
  have="$(rpm -q --qf '%{EPOCH}:%{VERSION}' nvidia-kmod-common)"
  if [ "$have" != "$want" ]; then
    versionlock_has nvidia-kmod-common && dnf versionlock delete nvidia-kmod-common
    repo="$(dnf -q repoquery --latest-limit=1 --qf '%{epoch}:%{version}\n' nvidia-kmod-common 2>/dev/null | tail -n1)"
    if [ "$repo" = "$want" ]; then
      info "Aggiorno il driver NVIDIA da $have a $want, come il modulo OGC"
      mapfile -t nvpkgs < <(rpm -qa --qf '%{NAME}\n' | grep -E '^(nvidia-|libnvidia-|xorg-x11-nvidia$|dkms-nvidia$)' | sort -u)
      dnf upgrade -y "${nvpkgs[@]}"
      have="$(rpm -q --qf '%{EPOCH}:%{VERSION}' nvidia-kmod-common)"
    fi
    [ "$have" = "$want" ] || die "Driver NVIDIA $have, modulo OGC $want (negativo17 ha ${repo:-?}): Universal Blue e negativo17 non sono ancora allineati. Riprova più tardi."
  fi
  ok "Driver NVIDIA $have, come il modulo OGC"
fi

# DKMS: i kernel OGC non hanno header (kernel-devel) e il loro modulo NVIDIA arriva già firmato.
# Senza queste due esclusioni dkms prova a compilare a ogni installazione e a ogni avvio OGC, e
# fallisce. Non installare kernel-devel OGC: dkms compilerebbe un secondo nvidia.ko, firmato
# con la chiave personale, che nell'avvio per EAC potrebbe caricarsi al posto di quello OGC.
if pkg_installed dkms; then
  info "DKMS: escludo i kernel OGC"
  if [ -e "$DKMS_WRAPPER" ] && ! grep -qF -e "$MARKER" -e "$MARKER_OLD" "$DKMS_WRAPPER"; then
    die "$DKMS_WRAPPER esiste già e non è di questo script: controllalo a mano."
  fi
  install -Dm755 /dev/stdin "$DKMS_WRAPPER" <<EOF
#!/usr/bin/bash
# $MARKER (§51). kernel-install lo usa al posto di
# /usr/lib/kernel/install.d/40-dkms.install (dkms): salta i kernel OGC, che non hanno header
# e hanno già il modulo NVIDIA firmato; per gli altri kernel chiama il plugin di dkms.
[[ "\$2" == *ogc* ]] && exit 0
plugin=/usr/lib/kernel/install.d/40-dkms.install
[[ -x "\$plugin" ]] || exit 0
exec "\$plugin" "\$@"
EOF
  install -Dm644 /dev/stdin "$DKMS_DROPIN" <<EOF
# $MARKER (§51): niente build DKMS all'avvio dei kernel OGC.
[Unit]
ConditionKernelVersion=!*ogc*
EOF
  restorecon -R "$DKMS_WRAPPER" "$(dirname "$DKMS_DROPIN")" 2>/dev/null || true
fi

# mcelog: il kernel OGC crea /dev/mcelog (Fedora e CachyOS no, e lì il servizio non parte),
# ma sui processori AMD dalla famiglia 0x17 (Zen) mcelog non funziona: lo dice lui stesso, e
# gli errori hardware li gestisce il kernel (edac_mce_amd). Sui kernel OGC lo si salta.
if pkg_installed mcelog; then
  vendor="$(awk -F': ' '/^vendor_id/ {print $2; exit}' /proc/cpuinfo)"
  family="$(awk -F': ' '/^cpu family/ {print $2; exit}' /proc/cpuinfo)"
  if [ "$vendor" = AuthenticAMD ] && [ "${family:-0}" -ge 23 ]; then
    info "mcelog: non supportato su AMD famiglia $family, lo salto sui kernel OGC"
    install -Dm644 /dev/stdin "$MCELOG_DROPIN" <<EOF
# $MARKER (§51): mcelog non supporta AMD dalla famiglia 0x17 (Zen);
# solo il kernel OGC crea /dev/mcelog, e lì il servizio partirebbe e fallirebbe.
[Unit]
ConditionKernelVersion=!*ogc*
EOF
    restorecon -R "$(dirname "$MCELOG_DROPIN")" 2>/dev/null || true
  fi
fi
systemctl daemon-reload

DEFAULT_BEFORE="$(grubby --default-kernel 2>/dev/null || true)"

info "Installo il kernel OGC $KVER"
# kernel-uki-virt escluso: se per il limite dei kernel dnf toglie quello Fedora di rilascio (sempre nel
# repo "fedora"), ne lascia kernel-modules-core e, per soddisfarne le dipendenze, installerebbe
# quel pacchetto, che mette circa 90 MB nella partizione EFI. Così rimuove anche kernel-modules-core.
dnf install -y --setopt=install_weak_deps=False --exclude='kernel-uki-virt*' "${RPMS[@]}" ${KMOD:+"$KMOD"}
# kmod-nvidia ha lo stesso nome e la stessa versione per ogni kernel OGC: se era già installato
# per un altro kernel, dnf lo considera presente e va reinstallato.
if [ -n "$KMOD" ] && [ -z "$(modinfo -k "$KVER" -n nvidia 2>/dev/null)" ]; then
  dnf reinstall -y "$KMOD"
fi

# Kernel OGC vecchi: il modulo NVIDIA ora è per quello nuovo, quindi non servono più.
mapfile -t old < <(ogc_kernel_pkgs "$VR" | grep -v -- "-$(uname -r | sed 's/\.x86_64$//')\." || true)
if [ "${#old[@]}" -gt 0 ]; then
  info "Rimuovo i kernel OGC precedenti: ${old[*]}"
  dnf remove -y "${old[@]}"
fi
ogc_moddirs_clean

# Il kernel predefinito non cambia: CachyOS lo garantisce già cachy-default.actions (§11),
# qui lo si ripristina anche senza.
if [ -n "$DEFAULT_BEFORE" ] && [ "$(grubby --default-kernel)" != "$DEFAULT_BEFORE" ] && [ -e "$DEFAULT_BEFORE" ]; then
  grubby --set-default="$DEFAULT_BEFORE"
fi

info "Argomenti EAC sulla voce OGC: $EAC_ARGS"
grubby --update-kernel="/boot/vmlinuz-$KVER" --args="$EAC_ARGS"

if [ "$NVIDIA" = 1 ]; then
  [ "$(modinfo -k "$KVER" -F signer nvidia 2>/dev/null)" = "ublue kernel" ] \
    || die "Modulo NVIDIA per $KVER assente o non firmato \"ublue kernel\" dopo l'installazione"
  if ! versionlock_has nvidia-kmod-common; then
    info "Blocco il driver NVIDIA sulla versione del modulo OGC ($want)"
    dnf versionlock add nvidia-kmod-common
  fi
fi

if mok_enrolled "$TMP/ublue.der"; then
  ok "Chiave \"ublue kernel\" già registrata come MOK"
else
  pending="$(mokutil --test-key "$TMP/ublue.der" 2>&1 || true)"
  if [[ "$pending" == *"enrollment request"* ]]; then
    warn "Chiave \"ublue kernel\" già in coda: confermala al prossimo riavvio (password: $MOK_PASSWORD)"
  else
    info "Metto in coda la chiave \"ublue kernel\" per la registrazione MOK"
    mokutil --generate-hash="$MOK_PASSWORD" > "$TMP/hash"
    mokutil --import "$TMP/ublue.der" --hash-file "$TMP/hash"
    warn "Al prossimo riavvio, nella schermata blu di MokManager: Enroll MOK, Continue, Yes, password $MOK_PASSWORD, Reboot."
  fi
fi

# EAC v2 rifiuta l'avvio se è registrata anche una sola MOK che non conosce, pur inutilizzata.
foreign="$(mok_foreign)"
if [ -n "$foreign" ]; then
  while read -r l; do warn "MOK che EAC v2 non riconosce: $l"; done <<<"$foreign"
  warn "Finché resta registrata i giochi con EAC v2 non partono. Per la chiave della guida segui §7.3: prima nel db, poi via la MOK."
fi

ok "Kernel OGC $KVER installato. Predefinito: $(grubby --default-kernel)"
ok "Per avviarlo: sceglilo nel menu di GRUB, oppure solo per il prossimo avvio:"
ok "  sudo grub2-reboot $(cat /etc/machine-id)-$KVER && sudo systemctl reboot"
