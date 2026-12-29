# Fedora 45 KDE Plasma — Guida Setup Gaming + Workstation

Guida personale per un'unica macchina usata sia per **gaming** che per **lavoro/sviluppo/browsing**. Serve a ricostruire il sistema da zero in modo affidabile, senza dimenticare nessuna configurazione, e a ricordare *perché* ogni scelta è stata fatta. Struttura e scelte di partenza vengono da altri progetti, elencati in [Fonti e Crediti](#fonti-e-crediti).

In ogni sezione trovi prima i comandi; spiegazioni e casi particolari sono nei blocchi richiudibili, che si aprono con un clic.

**Come si usano gli script.** Si lanciano sempre con `sudo bash scripts/NN-nome.sh`, e le scelte si passano come variabili prima di `bash` (`sudo VAR=valore bash scripts/…`).

<details>
<summary>Aiuto, registro e colori degli script</summary>

> - **`--help`** stampa cosa fa lo script e quali variabili accetta, ed esce senza toccare nulla: `bash scripts/09-btrfs-snapper.sh --help`.
> - **Journal**: `journalctl -t fedora-guide` mostra quali script sono girati, chi li ha lanciati, quando e con che esito. Con `-p warning` restano solo avvisi ed errori.
> - **Colori** solo su un terminale: con `NO_COLOR=1`, o salvando l'output su file, le righe restano leggibili.

</details>

## Hardware

| Componente | Modello |
|---|---|
| CPU | AMD Ryzen 9 5900X |
| RAM | 64 GB |
| GPU | MSI GeForce RTX 5080 |
| Scheda madre | Gigabyte X570 AORUS ELITE |
| Monitor | Philips Evnia 49" OLED, 240Hz |
| Storage Windows | Samsung 990 Pro 2TB NVMe — **dual boot, NON toccare** |
| Storage Fedora | Samsung 9100 Pro 8TB NVMe |
| Tastiera | Corsair K95 RGB Platinum |
| Mouse | Logitech MX Master 3S |
| Cuffie | SteelSeries Arctis Nova Pro Wireless |
| Webcam | Logitech HD Pro Webcam C920 |
| Stampante/Scanner | HP OfficeJet 6500A AIO |
| UPS | CyberPower |
| Controller | Xbox (cablato) |


---

## Indice

- [1. Pianificazione Pre-Installazione](#s1)
  - [1.1 Principio di sicurezza: il disco Windows non si tocca](#s1-1)
  - [1.2 Schema partizioni](#s1-2)
  - [1.3 Layout subvolumi Btrfs](#s1-3)
  - [1.4 Perché i giochi non vengono né snapshottati né backuppati](#s1-4)
- [2. Installazione di Fedora 45 KDE Plasma](#s2)
  - [2.1 Preparazione](#s2-1)
  - [2.2 Installazione](#s2-2)
  - [2.3 Verifica post-installazione](#s2-3)
  - [2.4 Swap su disco (opzionale)](#s2-4)
  - [2.5 Subvolumi della home: dati giochi e AppImage](#s2-5)
- [3. Primo Avvio: DNF, Hostname e Aggiornamento](#s3)
  - [3.1 SysRq (opzionale)](#s3-1)
  - [3.2 Protezione da ptrace: spegnerla e riaccenderla](#s3-2)
- [4. Impostazioni Internazionali](#s4)
- [5. Software di Base](#s5)
  - [5.1 Brave Origin: portachiavi e profilo](#s5-1)
    - [5.1.1 KeePassXC come portachiavi di Brave Origin](#s5-1-1)
    - [5.1.2 Migrazione del profilo Brave da Windows](#s5-1-2)
- [6. Repository e Codec Multimediali (negativo17)](#s6)
- [7. Secure Boot: Chiave Personale (MOK o db)](#s7)
  - [7.1 Dopo un aggiornamento del BIOS](#s7-1)
  - [7.2 Aggiornamenti firmware (fwupd)](#s7-2)
  - [7.3 Spostare la chiave nel db del firmware](#s7-3)
- [8. Sicurezza: YubiKey, Firewall](#s8)
  - [8.1 YubiKey — autenticazione U2F](#s8-1)
  - [8.2 Firewall — Safing Portmaster](#s8-2)
- [9. Snapshot: Snapper + grub-btrfs + Btrfs Assistant](#s9)
- [10. Driver GPU NVIDIA (RTX 5080)](#s10)
- [11. Kernel Gaming: CachyOS](#s11)
  - [11.A Chiave registrata come MOK: COPR ufficiale](#s11-a)
  - [11.B Chiave nel db: COPR con la patch](#s11-b)
  - [11.1 Cosa fa lo script](#s11-1)
  - [11.2 Firma del kernel](#s11-2)
  - [11.3 Modulo NVIDIA](#s11-3)
  - [11.4 Kernel predefinito e di riserva](#s11-4)
  - [11.5 Lockdown](#s11-5)
  - [11.6 zswap](#s11-6)
- [12. Monitor: Profilo Colore ICC, HDR, VRR](#s12)
  - [12.1 Profilo ICC e gaming fullscreen](#s12-1)
  - [12.2 HDR](#s12-2)
  - [12.3 VRR / FreeSync 240Hz](#s12-3)
- [13. Periferiche](#s13)
  - [13.1 Tastiera Corsair K95 RGB Platinum — ckb-next-ddg](#s13-1)
  - [13.2 Corsair: AIO, pompa, ventole, LED — OpenLinkHub](#s13-2)
  - [13.3 Mouse MX Master 3S e webcam C920 — OpenLogi](#s13-3)
  - [13.4 Cuffie Arctis Nova Pro Wireless — Arctis Sound Manager](#s13-4)
  - [13.5 Controller Xbox (cablato)](#s13-5)
  - [13.6 Stampante/Scanner HP OfficeJet 6500A](#s13-6)
  - [13.7 UPS CyberPower (NUT)](#s13-7)
- [14. Virtualizzazione](#s14)
- [15. Backup](#s15)
  - [15.1 Veeam Agent for Linux (nosnap)](#s15-1)
  - [15.2 restic e Backrest](#s15-2)
  - [15.3 Sync cloud](#s15-3)
- [16. Applicativi di Produttività](#s16)
  - [16.0 Prerequisiti](#s16-0)
  - [16.1 OnlyOffice](#s16-1)
  - [16.2 Visual Studio Code](#s16-2)
  - [16.3 Ferdium](#s16-3)
  - [16.4 TeamSpeak](#s16-4)
  - [16.5 Code Caged](#s16-5)
  - [16.6 Discord](#s16-6)
  - [16.7 Flatseal](#s16-7)
  - [16.8 Warehouse](#s16-8)
  - [16.9 Gear Lever](#s16-9)
- [17. KDE: Servizi di Sessione](#s17)
- [50. Gaming](#s50)
  - [50.0 Prerequisiti](#s50-0)
  - [50.1 Lutris](#s50-1)
  - [50.2 Heroic Games Launcher](#s50-2)
  - [50.3 Bottles](#s50-3)
  - [50.4 Faugus Launcher](#s50-4)
  - [50.5 ProtonPlus](#s50-5)
  - [50.6 Giocare: opzioni di lancio, Proton, HDR](#s50-6)
  - [50.7 Ludusavi](#s50-7)
  - [50.8 Epic Games Launcher](#s50-8)
- [51. Kernel Gaming OGC per EPIC EACv2](#s51)
  - [51.1 Requisiti e chiavi](#s51-1)
  - [51.2 Installazione](#s51-2)
  - [51.3 Cosa imposta lo script](#s51-3)
  - [51.4 Avvio e aggiornamenti](#s51-4)
  - [51.5 Disinstallazione](#s51-5)
- [99. Checklist di Verifica Finale](#s99)
- [Fonti e Crediti](#fonti-e-crediti)

---

<a id="s1"></a>

## 1. Pianificazione Pre-Installazione&nbsp;[↑](#indice)

<a id="s1-1"></a>

### 1.1 Principio di sicurezza: il disco Windows non si tocca&nbsp;[↑](#indice)

Se è fisicamente pratico, **scollega il Samsung 990 Pro** (disco Windows) finché Fedora non è installato e GRUB non è stato scritto. Elimina *ogni* rischio di scegliere il disco sbagliato nell'installer o di sovrascrivere l'ESP di Windows.

Se non si scollega facilmente (es. M.2 sotto dissipatore), nell'installer:

- disco di destinazione: **esclusivamente** il Samsung 9100 Pro 8TB;
- modalità **Usa l'intero disco** ([§2.2](#s2-2), passo 5): agisce solo sui dischi selezionati e applica lo schema di [§1.2](#s1-2);
- nel riepilogo, prima di confermare, non deve comparire alcuna modifica al 990 Pro.

**Prima di installare, in Windows** metti l'orologio in UTC e spegni ibernazione e Avvio rapido. In PowerShell come amministratore:

```powershell
reg add "HKLM\System\CurrentControlSet\Control\TimeZoneInformation" /v RealTimeIsUniversal /d 1 /t REG_DWORD /f
powercfg /h off
```

Poi Impostazioni → Data e ora → *Imposta automaticamente l'ora*.

> [!NOTE]
> **Se migri il profilo Brave da Windows ([§5.1.2](#s5-1-2))**, esporta le chiavi di cifratura *mentre sei ancora su Windows*, con [`windows/brave-export-key.ps1`](vendor/brave-win2linux/windows/brave-export-key.ps1) (vedi [windows/README.md](vendor/brave-win2linux/windows/README.md)): cookie e password si decifrano solo con quelle. Salva i file `.hex` dove Fedora potrà leggerli, anche sulla partizione Windows stessa. In dual boot puoi saltare questo passo e ricavare la chiave più tardi dalla partizione Windows montata: serve la password di login di Windows.

**Avviare Windows dopo l'installazione.** Dal menu di avvio del firmware (sulle schede Gigabyte di solito **F12** all'accensione) scegli *Windows Boot Manager*, oppure cambia l'ordine di avvio nel BIOS. Fedora è la prima voce, e il suo menu di GRUB è nascosto e non elenca Windows: non serve integrarlo.

<details>
<summary>Perché l'orologio in UTC</summary>

> I due sistemi leggono lo stesso orologio hardware: Fedora lo tiene in UTC, Windows di default in ora locale. Senza la chiave di registro, passando da uno all'altro l'ora risulterebbe sfalsata di una o due ore.
>
> Su Fedora non serve nulla: l'installer sceglie UTC, perché il disco Windows non è visibile. Verifica, dopo l'installazione: `timedatectl` deve mostrare `RTC in local TZ: no`.

</details>

<details>
<summary>Perché spegnere ibernazione e Avvio rapido</summary>

> Con l'Avvio rapido (attivo di default) "Arresta il sistema" non spegne davvero Windows: ne iberna il kernel su disco, e lo stesso succede con l'ibernazione. Se nel frattempo si avvia Fedora, al ritorno Windows riprende uno stato non più coerente (orologio, periferiche USB), e i suoi dischi NTFS restano segnati come in uso.
>
> Su un desktop non servono: la sospensione in RAM resta disponibile.

</details>

<a id="s1-2"></a>

### 1.2 Schema partizioni&nbsp;[↑](#indice)

Due sole partizioni sul disco Fedora: niente `/boot` separata e **nessuna cifratura**. È una scelta consapevole: chi ha accesso fisico al disco ne legge il contenuto.

| Partizione | Dimensione | Filesystem | Mount point | Note |
|---|---|---|---|---|
| `nvme1n1p1` | ~600 MiB (default dell'installer) | vfat | `/boot/efi` | ESP dedicata al disco Fedora (shim/GRUB firmati) |
| `nvme1n1p2` | resto (~8 TB) | Btrfs | *(subvolumi, vedi [§1.3](#s1-3))* | `/boot` inclusa nel subvolume `root` |

> [!WARNING]
> I nomi `nvme1n1`/`nvme0n1` possono scambiarsi tra un avvio e l'altro: nell'installer riconosci il disco dal **modello** (Samsung 9100 Pro 8TB), non dal nome del device (`lsblk -d -o NAME,SIZE,MODEL`).

<details>
<summary>Perché niente <code>/boot</code> separata</summary>

> Kernel e initramfs vivono nel subvolume Btrfs `root`, quindi ogni snapshot contiene sistema *e* kernel coerenti tra loro. Con una `/boot` separata, un rollback riporterebbe indietro `/lib/modules` ma non i kernel, lasciando nel menu GRUB kernel senza i moduli corrispondenti.
>
> Anaconda di default la crea sempre: lo script `02a` ([§2](#s2)) lo impedisce solo nella sessione live, senza modificare la ISO.

</details>

<details>
<summary>Perché niente cifratura (LUKS)</summary>

> Con `/boot` dentro un volume cifrato toccherebbe a GRUB sbloccarlo, e GRUB supporta solo LUKS2 con PBKDF2: ogni avvio costerebbe circa 10 secondi di attesa dopo la passphrase. Senza cifratura GRUB legge Btrfs direttamente, quindi l'avvio non chiede nulla.

</details>

<a id="s1-3"></a>

### 1.3 Layout subvolumi Btrfs&nbsp;[↑](#indice)

È il layout ufficiale SysGuides per Fedora 44, adattato a KDE (`plasmalogin` al posto di `gdm`), con in più i subvolumi della home ([§1.4](#s1-4)). Li crea quasi tutti l'installer, dal drop-in [`configs/anaconda/99-fedora-guide.conf`](configs/anaconda/99-fedora-guide.conf) ([§2](#s2)). Fanno eccezione quelli in `users/` ([§2.5](#s2-5)) e `swap` ([§2.4](#s2-4)), creati dopo il primo avvio.

| Subvolume | Mount point | Escluso da Snapper? | Motivo |
|---|---|---|---|
| `root` | `/` (inclusa `/boot`) | No — è l'oggetto delle snapshot | Sistema + kernel, rollback completo |
| `home` | `/home` | No — config Snapper dedicata | Dati utente |
| `users/<utente>/games` | `/home/<utente>/Games` | **Sì** | Librerie Heroic/Lutris/Bottles/Faugus |
| `users/<utente>/steam` | `/home/<utente>/.local/share/Steam/steamapps` | **Sì** | Libreria predefinita di Steam |
| `users/<utente>/nvcache` | `/home/<utente>/.cache/nvidia` | **Sì** | Cache shader del driver NVIDIA fuori da Steam ([§50.0.1](#s50-0-1)) |
| `users/<utente>/appimages` | `/home/<utente>/AppImages` | **Sì** | AppImage gestiti da Gear Lever ([§16.9](#s16-9)) |
| `opt` | `/opt` | Sì | Software di terze parti: un rollback di `root` non lo riporta indietro |
| `cache` | `/var/cache` | Sì | Cache pacchetti, non ha senso versionarla |
| `log` | `/var/log` | Sì | Preservata tra i rollback per diagnosi |
| `spool` | `/var/spool` | Sì | Coda di stampa (HP 6500A incluso) |
| `tmp` | `/var/tmp` | Sì | Temporanei |
| `containers` | `/var/lib/containers` | Sì | Dati Podman/container, cambiano di continuo |
| `flatpak` | `/var/lib/flatpak` | Sì | Le app Flatpak gonfierebbero le snapshot |
| `plasmalogin` | `/var/lib/plasmalogin` | Sì | Equivalente KDE di `/var/lib/gdm` (GNOME) |
| `libvirt` | `/var/lib/libvirt` | Sì | Dischi VM isolati dal rollback ([§14](#s14)) |
| `swap` | `/var/swap` | **Sì** | **Opzionale**: swapfile su disco |

<details>
<summary>I nomi dei subvolumi li assegna l'installer</summary>

> `root` e `home` sono garantiti, per gli altri il nome può essere derivato dal percorso. Non conta per Snapper né per `fstab` (che li monta per nome, qualunque esso sia): verificali con `sudo btrfs subvolume list /` ([§2.3](#s2-3)).

</details>

<details>
<summary>Perché <code>/var/lib/machines</code> non è nella tabella</summary>

> Non va creato a mano: se è installato `systemd-container` (systemd-nspawn, machinectl; verifica: `rpm -q systemd-container`), lo crea `systemd-tmpfiles` al boot come subvolume **annidato** in `root` (regola `Q` di `systemd-nspawn.conf`), quindi è già escluso dalle snapshot.
>
> Dopo un rollback ricompare come semplice directory vuota (tmpfiles non converte un percorso già esistente): irrilevante se non usi container nspawn.

</details>

<a id="s1-4"></a>

### 1.4 Perché i giochi non vengono né snapshottati né backuppati&nbsp;[↑](#indice)

Le librerie giochi sono voluminose, cambiano di continuo (patch, shader cache, DLC) e si reinstallano da Steam/Epic/GOG: negli snapshot e nei backup occuperebbero solo spazio. Per questo ogni cartella dati dei giochi, come quelle della cache NVIDIA e degli AppImage, è un subvolume a sé, **uno per ogni percorso e per ogni utente, montato solo nel punto della home in cui l'app lo cerca**. Li crea `02d-home-subvolumes.sh` ([§2.5](#s2-5)).

Gli snapshot li saltano da soli, i backup per percorso no: vanno esclusi a mano ([§15](#s15)).

> [!WARNING]
> **Salvataggi Proton:** `steamapps/compatdata` contiene i prefissi Wine dei giochi, e con essi i salvataggi dei giochi senza Steam Cloud. Restano fuori da snapshot e backup: salvali a parte con Ludusavi ([§50.7](#s50-7)), che li copia in una cartella della home inclusa nei backup.

<details id="s1-4-dettagli">
<summary><b>Dettagli</b>: perché montati solo nella home, un subvolume per utente, perché non li crea l'installer, <code>nocow</code>, cache shader NVIDIA, AppImage</summary>
<dl><dd>

<details open>
<summary>Perché fuori da <code>home</code> ma montati solo nella home</summary>

> Ogni subvolume è `users/<utente>/<nome>` del livello top: fuori da `root` e `home` (non annidato), montato via `fstab` in un solo punto.
>
> - **Nessuna configurazione da cambiare** in Steam, Heroic, Flatpak, ecc.: i percorsi restano quelli predefiniti, dentro la home (accessibili anche ai Flatpak con accesso alla home).
> - **Fuori dagli snapshot**: uno snapshot di `home` contiene solo la cartella vuota del mount point. A differenza di un subvolume annidato, non impedisce di eliminare o sostituire `home` quando la si ripristina da uno snapshot.
> - **Un solo percorso per file**: niente mount doppio (es. `/games` + `~/Games`), che con SELinux farebbe alternare le etichette a ogni `restorecon` a seconda del percorso usato. Qui `restorecon` assegna sempre le etichette della home.
> - **Niente bind mount di sottocartelle** di un unico subvolume: richiederebbero di montarlo anche altrove, tornando al doppio percorso.

</details>

<details open>
<summary>Perché un subvolume per utente</summary>

> `users` e `users/<utente>` sono cartelle normali; il nome dell'utente nel percorso fa sì che due utenti non montino mai gli stessi dati. Con un nome unico, `02d` lanciato da un secondo utente gli monterebbe i subvolumi del primo e gliene cederebbe la proprietà.

</details>

<details open>
<summary>Perché non li crea l'installer</summary>

> L'utente KDE nasce solo al primo avvio (plasma-setup): un mount point in `/home/<utente>` creato prima rovinerebbe permessi e skeleton della home.

</details>

<details open>
<summary>Cosa cambia con <code>nocow</code></summary>

> Le voci `nocow` ricevono `chattr +C`: nessun copy-on-write, adatto ai file dei giochi riscritti di continuo. Disattiva anche compressione e checksum su quei file. Le altre restano copy-on-write, con compressione e checksum.

</details>

<details open>
<summary>Perché anche la cache shader NVIDIA</summary>

> Il driver tiene in `~/.cache/nvidia/GLCache` gli shader compilati per tutto ciò che non passa dal pre-caching di Steam: Lutris, i giochi Steam con il pre-caching spento, ma anche KWin e Plasma. Con le impostazioni di [§50.0.1](#s50-0-1) arriva a diversi GB, e a ogni aggiornamento del driver va rifatta da capo: negli snapshot e nei backup sarebbero solo GB da ricopiare.
>
> La cartella la crea solo il driver NVIDIA (la Mesa di Fedora usa `~/.cache/mesa_shader_cache`). I launcher Flatpak hanno la propria cache in `~/.var/app/<id>/cache`, che resta in `home` e va esclusa dai backup ([§15](#s15)).

</details>

<details open>
<summary>Perché anche gli AppImage</summary>

> `~/AppImages` è la cartella in cui Gear Lever ([§16.9](#s16-9)) tiene gli AppImage: file eseguibili riscaricabili dalla loro sorgente, che a ogni aggiornamento vengono sostituiti per intero. Fuori dagli snapshot di `home` e dai backup non si accumulano versioni vecchie.
>
> Il subvolume `appimages` resta copy-on-write: per file eseguibili i checksum Btrfs servono, e non vengono riscritti sul posto. I dati delle app restano invece nella home.

</details>

<sub>*[ritorna ad inizio sezione](#s1-4-dettagli)*</sub>

</dd></dl>
</details>

---

<a id="s2"></a>

## 2. Installazione di Fedora 45 KDE Plasma&nbsp;[↑](#indice)

**Secure Boot resta attivo per tutta l'installazione**, e i subvolumi non si creano a mano. Nella sessione live si lanciano due script: `02a`, prima dell'installer, prepara il layout; `02b`, dopo, crea la chiave personale per Secure Boot.

<details>
<summary>Come Secure Boot accetta ciò che Fedora non firma</summary>

> Shim, GRUB e kernel Fedora sono firmati con chiavi già presenti nel firmware. Ciò che Fedora non firma (moduli NVIDIA compilati da DKMS, kernel CachyOS) viene firmato con una **chiave personale**: lo script `02b` la crea prima del primo riavvio, e alla prima accensione la si registra come MOK. È lo stesso meccanismo che usa Bazzite ([§7](#s7)).

</details>

<details>
<summary>Come l'installer crea il layout, e perché non con un kickstart</summary>

> Lo script `02a` installa nella sessione live un *drop-in* di configurazione Anaconda ([`configs/anaconda/99-fedora-guide.conf`](configs/anaconda/99-fedora-guide.conf)) che cambia il template del partizionamento automatico. "Usa l'intero disco" produce così direttamente il layout di [§1.2](#s1-2)/[§1.3](#s1-3), già con compressione `zstd:1`. La ISO non viene modificata: tutto vive nella RAM del live.
>
> Il kickstart non è utilizzabile: sulle ISO live Anaconda lo ignora esplicitamente ("Kickstart is not supported on Live ISO installs").

</details>

<a id="s2-1"></a>

### 2.1 Preparazione&nbsp;[↑](#indice)

1. **Firmware UEFI** (Gigabyte X570): Secure Boot **attivo** in modalità **Standard** (chiavi di fabbrica: includono la CA Microsoft di terze parti che firma shim), CSM disattivato.
2. Scarica la ISO **Fedora 45 KDE Plasma Desktop** e scrivila su una chiavetta con **[Fedora Media Writer](https://fedoraproject.org/workstation/download)**, disponibile anche per Windows. La chiavetta diventa in sola lettura: questo repository si scarica dopo, nella sessione live ([§2.2](#s2-2)), quindi serve una connessione a Internet.
3. Se durante l'installazione non avrai Internet, prepara il repository su una **seconda chiavetta** FAT32 o exFAT. Da Windows, con Git:

   ```powershell
   git clone --recurse-submodules https://github.com/davidedg/guida-fedora.git Guida-Fedora
   ```

   I **submodule** in `vendor/` vanno scaricati insieme al resto, altrimenti lo script 09 si ferma ([§9](#s9)). Lo *Scarica ZIP* di GitHub **non** li include. Per un repo già clonato senza: `git -C Guida-Fedora submodule update --init`.

<a id="s2-2"></a>

### 2.2 Installazione&nbsp;[↑](#indice)

4. Avvia dal USB in modalità UEFI. Nel live collegati alla rete, apri Konsole, scarica il repo (`git` c'è già) e lancia il primo script. Se l'installer era già aperto, chiudilo prima: legge la configurazione solo all'avvio.

   ```bash
   git clone --recurse-submodules https://github.com/davidedg/guida-fedora.git ~/Guida-Fedora
   cd ~/Guida-Fedora
   # cd /run/media/liveuser/<CHIAVETTA>/Guida-Fedora   # se usi una seconda chiavetta
   sudo bash scripts/02a-live-prepare-installer.sh
   ```

   Gli script vanno lanciati con `bash` esplicito: non sono eseguibili.
5. Avvia l'installer (**Install to Hard Drive**):
   - disco di destinazione: **solo** il Samsung 9100 Pro 8TB ([§1.1](#s1-1));
   - modalità: **Usa l'intero disco**;
   - cifratura: lasciala **disattivata** ([§1.2](#s1-2));
   - nel riepilogo verifica che compaiano ESP vfat + **una** partizione Btrfs, **nessuna `/boot`**, e nessuna modifica al 990 Pro.
6. Avvia l'installazione e attendi la fine. **Non riavviare.**
7. Sempre nel live, finalizza il sistema installato (ancora montato in `/mnt/sysroot`):

   ```bash
   sudo bash scripts/02b-live-finalize-install.sh
   ```

   Lo script crea la chiave MOK e la mette in coda per la registrazione. Ti chiederà una **password temporanea MOK**, che servirà una sola volta al passo 8. Usa **solo cifre**: MokManager legge la tastiera con il layout US ([§7](#s7)).
8. Riavvia. Al primo avvio:
   - compare la schermata blu **MokManager**: *Enroll MOK* → *Continue* → *Yes* → password temporanea → *Reboot*. Se la salti o scade il timeout, vedi i [dettagli della §7](#s7-dettagli);
   - GRUB avvia Fedora direttamente; plasma-setup crea l'utente;
   - Welcome Center, pagina "Enable Third Party Repositories": **non** premere il pulsante, solo *Next*. Attiverebbe repo di RPM Fusion incompatibili con questa guida ([§6](#s6)). Se premuto per errore, lo script `06` li rispegne.

<a id="s2-3"></a>

### 2.3 Verifica post-installazione&nbsp;[↑](#indice)

La copia del repo usata nel live non è più a portata di mano: clonalo di nuovo nella home, con i submodule. Da qui in poi tutti gli script si lanciano da questa cartella.

```bash
git clone --recurse-submodules https://github.com/davidedg/guida-fedora.git ~/Guida-Fedora
cd ~/Guida-Fedora
```

Poi controlla il sistema installato:

```bash
sudo btrfs filesystem show /
lsblk -p -o NAME,SIZE,FSTYPE,MOUNTPOINTS
sudo btrfs subvolume list /
grep btrfs /etc/fstab        # ogni riga deve contenere compress=zstd:1
findmnt /boot                # nessun output = /boot sta nel subvolume root (corretto)
mokutil --sb-state           # atteso: SecureBoot enabled
```

<details>
<summary><b>Problema:</b> se in <code>fstab</code> manca <code>compress=zstd:1</code></summary>

> La compressione la applica l'installer (partizionamento automatico + `btrfs_compression` nel drop-in), quindi di norma non serve modificare `fstab` a mano. Se per qualche motivo mancasse:
>
> ```bash
> sudo sed -i.bkp '/ btrfs / s/subvol=[^ ,]*/&,compress=zstd:1/' /etc/fstab && sudo reboot
> ```

</details>

<a id="s2-4"></a>

### 2.4 Swap su disco (opzionale)&nbsp;[↑](#indice)

Fedora usa come swap solo **zram**, un dispositivo compresso che sta in RAM (8 GB). Con 64 GB di RAM basta quasi sempre. Uno swap su disco serve solo come valvola di sfogo quando zram si riempie (VM grandi, modelli LLM in RAM, compilazioni pesanti): senza, in quei casi `systemd-oomd` chiude i processi.

Si lancia sul **sistema installato**, in qualsiasi momento dopo il primo avvio:

```bash
sudo SWAP_SIZE=32G bash scripts/02c-swap-subvolume.sh    # senza SWAP_SIZE: 16 GB (default)
swapon --show                                            # zram0 (PRIO 100) e /var/swap/swapfile (PRIO 10)
```

Se usi backup che lavorano per percorso, escludi `/var/swap` ([§15](#s15)).

<details id="s2-4-dettagli">
<summary><b>Dettagli</b>: passi dello script, quando viene usato, vincoli di Btrfs, manutenzione, cambiare dimensione o togliere</summary>
<dl><dd>

<details open>
<summary>Cosa fa lo script, passo per passo</summary>

> 1. Crea il subvolume `swap` a livello top e lo monta in `/var/swap` (riga in `fstab`, con copia di sicurezza `fstab.bkp.<data>`).
> 2. Crea `/var/swap/swapfile` con `btrfs filesystem mkswapfile`, che lo prepara già senza copy-on-write.
> 3. Gli assegna l'etichetta SELinux `swapfile_t` (`semanage fcontext`): nessun percorso la riceve da solo.
> 4. Aggiunge lo swapfile a `fstab` con priorità 10 e lo attiva.

</details>

<details open>
<summary>Quando viene usato</summary>

> zram ha priorità 100, quindi il kernel usa prima zram e scrive sul disco solo quando zram è pieno. zswap resta spento ([§11.6](#s11-6)). L'ibernazione resta esclusa dal lockdown ([§11.5](#s11-5)): questo swap non cambia nulla.

</details>

<details open>
<summary>Perché un subvolume dedicato</summary>

> Su Btrfs lo swap su file ha due vincoli: il file dev'essere senza copy-on-write e senza compressione, e il subvolume che lo contiene **non può essere snapshottato** finché lo swap è attivo. Per questo sta in un subvolume a livello top, come quelli dei giochi ([§1.4](#s1-4)), fuori da `root` e quindi da Snapper.

</details>

<details open>
<summary>Prima di un <code>balance</code> o di sostituire un disco</summary>

> Con lo swapfile attivo queste operazioni non si possono fare sulle zone che occupa. Prima: `sudo swapoff /var/swap/swapfile`.

</details>

<details open>
<summary>Cambiare dimensione o toglierlo</summary>

> `sudo swapoff /var/swap/swapfile && sudo rm /var/swap/swapfile`, poi rilancia lo script con la nuova `SWAP_SIZE`. Per toglierlo del tutto cancella anche le due righe di `fstab` che citano `/var/swap`.

</details>

<sub>*[ritorna ad inizio sezione](#s2-4-dettagli)*</sub>

</dd></dl>
</details>

<a id="s2-5"></a>

### 2.5 Subvolumi della home: dati giochi e AppImage&nbsp;[↑](#indice)

Crea i subvolumi per i dati dei giochi, la cache shader NVIDIA e gli AppImage ([§1.4](#s1-4)). Si lancia sul **sistema installato**, con le cartelle ancora vuote:

```bash
sudo bash scripts/02d-home-subvolumes.sh
```

> [!NOTE]
> Va lanciato **prima del driver NVIDIA ([§10](#s10))**, che crea `~/.cache/nvidia` al primo login della sessione grafica, e prima di Gear Lever ([§16.9](#s16-9)), di Steam e dei launcher ([§50](#s50)).

<details id="s2-5-dettagli">
<summary><b>Dettagli</b>: passi dello script, aggiungere una cartella, cartella che esiste già, altri utenti</summary>
<dl><dd>

<details open>
<summary>Cosa fa lo script, passo per passo</summary>

> Per ogni voce di [`configs/btrfs/home-subvolumes.conf`](configs/btrfs/home-subvolumes.conf):
>
> 1. crea il subvolume `users/<utente>/<nome>` sotto il livello top, se non c'è (`<utente>` è chi lancia `sudo`);
> 2. aggiunge la riga in `/etc/fstab` (con copia di sicurezza `fstab.bkp.<data>`) e lo monta nella home di quell'utente;
> 3. imposta il proprietario e le etichette SELinux della home e, per le voci `nocow`, `chattr +C` finché la cartella è vuota.
>
> È idempotente: i percorsi già montati vengono saltati, quelli con dati dentro vengono segnalati e non toccati.

</details>

<details open>
<summary>Aggiungere un'altra cartella</summary>

> Aggiungi una riga a `home-subvolumes.conf` e rilancia lo script, con la cartella vuota o non ancora esistente. Ogni riga contiene il nome del subvolume, il percorso relativo alla home e, facoltativo, `nocow` ([§1.4](#s1-4)). Oggi:
>
> ```
> games      Games                          nocow
> steam      .local/share/Steam/steamapps   nocow
> nvcache    .cache/nvidia                  nocow
> appimages  AppImages
> ```

</details>

<details open>
<summary>Se la cartella esiste già e contiene dati</summary>

> - `~/.cache/nvidia`: basta cancellarla (è una cache) da una console testuale (Ctrl+Alt+F3) con Plasma chiuso, poi rilanciare lo script.
> - Le altre: sposta fuori i dati, rilancia lo script e ricopiali dopo.

</details>

<details open>
<summary>Altri utenti</summary>

> Si rilancia con `sudo` da quell'utente, dopo il suo primo login: avrà i suoi subvolumi.

</details>

<sub>*[ritorna ad inizio sezione](#s2-5-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/02a-live-prepare-installer.sh`](scripts/02a-live-prepare-installer.sh), [`scripts/02b-live-finalize-install.sh`](scripts/02b-live-finalize-install.sh), [`scripts/02c-swap-subvolume.sh`](scripts/02c-swap-subvolume.sh), [`scripts/02d-home-subvolumes.sh`](scripts/02d-home-subvolumes.sh)

---

<a id="s3"></a>

## 3. Primo Avvio: DNF, Hostname e Aggiornamento&nbsp;[↑](#indice)

Prepara DNF, hostname e alcune impostazioni del kernel, poi aggiorna tutto il sistema e riavvia:

```bash
sudo bash scripts/03-first-boot.sh && sudo dnf update -y && sudo reboot
```

L'aggiornamento viene dopo lo script perché ne beneficia già. Se l'hostname non è impostato, lo script lo chiede. Il riavvio finale serve anche a [§10](#s10): il driver NVIDIA va installato con in esecuzione l'ultimo kernel installato.

<details id="s3-dettagli">
<summary><b>Dettagli</b>: download paralleli, istanze inotify, protezione da ptrace, hostname, residui della live</summary>
<dl><dd>

<details open>
<summary>Download paralleli di DNF</summary>

> Imposta `max_parallel_downloads=10` (il default di dnf5 è 3) in un file a parte, `/etc/dnf/libdnf5.conf.d/90-custom-settings.conf`, senza modificare `dnf.conf`.
>
> Gli altri ritocchi che si trovano spesso in giro restano ai valori predefiniti: `fastestmirror` sceglie il mirror misurando solo la latenza, e la metalink di Fedora li ordina già; `defaultyes` è una preferenza personale.

</details>

<details open>
<summary>Più istanze inotify</summary>

> Imposta `fs.inotify.max_user_instances = 256` in `/etc/sysctl.d/90-fedora-guide.conf`. Verifica: `sysctl fs.inotify.max_user_instances`.
>
> inotify è il meccanismo con cui un programma si fa avvisare quando cambiano file o cartelle: ogni programma apre una o più istanze, e il limite per utente è 128 (default del kernel, Fedora non lo cambia). VS Code con i suoi language server, Dolphin, Krusader, Baloo e Steam aperti insieme possono esaurirle: i programmi smettono di vedere le modifiche ai file o segnalano `too many open files`.
>
> Il numero di file seguiti (`max_user_watches`) è un altro limite, che il kernel scala già con la RAM.

</details>

<details open>
<summary>Protezione da ptrace</summary>

> Imposta `kernel.yama.ptrace_scope = 1`, nello stesso file. Impedisce a un programma di leggere la memoria degli altri programmi dello stesso utente, per esempio quella del browser. Si spegne e si riaccende a caldo ([§3.2](#s3-2)).

</details>

<details open>
<summary>Hostname statico</summary>

> plasma-setup chiede un hostname al primo avvio ma **non lo salva**. `/etc/hostname` resta vuoto e il nome in uso cambia nel corso dell'avvio: prima è `fedora`, il default di systemd, poi NetworkManager lo sostituisce con quello del DNS inverso (`from address lookup`). Può essere per esempio `localhost-live.<dominio>`, se il router ricorda il nome della sessione live. Non c'è quindi un nome affidabile da copiare, e lo script lo chiede.
>
> Per non farlo chiedere: `sudo NEW_HOSTNAME=<nome> bash scripts/03-first-boot.sh`. Verifica: `hostnamectl` deve mostrare lo stesso nome in *Static hostname* e *Transient hostname*.

</details>

<details open>
<summary>Residui della live</summary>

> Rimuove `anaconda-live`, che serve solo a lanciare l'installer dalla sessione live e resta installato dopo l'installazione (con la sua unica dipendenza, `python3-dbus-next`).

</details>

<sub>*[ritorna ad inizio sezione](#s3-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/03-first-boot.sh`](scripts/03-first-boot.sh)

<a id="s3-1"></a>

### 3.1 SysRq (opzionale)&nbsp;[↑](#indice)

I tasti **Alt+SysRq** (SysRq = Stamp) più una lettera mandano comandi direttamente al kernel e funzionano anche quando il desktop è bloccato, per esempio da un gioco o dal driver grafico. Fedora abilita solo il sync (`kernel.sysrq = 16`); il valore `244` abilita la sequenza completa per un riavvio pulito:

```bash
echo 'kernel.sysrq = 244' | sudo tee /etc/sysctl.d/91-sysrq.conf
sudo sysctl -p /etc/sysctl.d/91-sysrq.conf
```

Con il sistema bloccato:

1. Prova **Alt+SysRq+F**: chiama l'OOM killer, che termina il processo che occupa più memoria. Spesso sblocca il sistema senza riavviare.
2. Se non basta, tieni premuti Alt+SysRq e premi a un paio di secondi di distanza **R E I S U B**: riprende la tastiera dal server grafico, chiede a tutti i processi di chiudersi, poi li termina, scrive i dati sui dischi, rimonta i filesystem in sola lettura, riavvia.

<details>
<summary>Cosa significa il valore 244</summary>

> È una somma di bit, uno per gruppo di tasti:
>
> | Bit | Gruppo | Tasti | In 244 |
> |---|---|---|---|
> | 2 | livello dei messaggi | | no |
> | 4 | tastiera | R | sì |
> | 8 | informazioni di debug e crash voluto del kernel | C | no |
> | 16 | sync | S | sì |
> | 32 | sola lettura | U | sì |
> | 64 | segnali ai processi | E, I, F | sì |
> | 128 | riavvio e spegnimento | B, O | sì |
> | 256 | priorità dei processi real-time | | no |
>
> `1` abiliterebbe tutto.

</details>

<details>
<summary>Prova senza rischi</summary>

> Con un terminale aperto su `sudo journalctl -kf`: Alt+SysRq+S deve stampare `Emergency Sync complete`, Alt+SysRq+W (escluso da 244) `This sysrq operation is disabled`. Su una VM la combinazione può essere intercettata dal sistema ospite.

</details>

<a id="s3-2"></a>

### 3.2 Protezione da ptrace: spegnerla e riaccenderla&nbsp;[↑](#indice)

Con la protezione attiva ([§3](#s3)) un debugger non può agganciarsi a un processo **già in esecuzione**: `gdb -p`, `strace -p`, l'attach a un PID in VS Code per C/C++ e Python. L'avvio di un programma dal debugger funziona come prima (F5 in VS Code).

Per un singolo caso basta lanciare il debugger con `sudo`. Altrimenti si spegne la protezione, senza riavviare né il sistema né i programmi, dalla voce di menu **Set ptrace_scope** o da terminale:

```bash
ptrace-scope      # mostra il valore attuale e chiede quello nuovo
ptrace-scope 0    # spenta
ptrace-scope 1    # riaccesa
```

Il cambiamento dura fino al riavvio (non fino al logout), poi la protezione torna attiva da sola.

<details id="s3-2-dettagli">
<summary><b>Dettagli</b>: cos'è ptrace e perché limitarlo, il comando <code>ptrace-scope</code>, spegnerla in modo permanente, perché non <code>2</code> o <code>3</code></summary>
<dl><dd>

<details open>
<summary>Cos'è ptrace e perché limitarlo</summary>

> `ptrace` è la funzione del kernel con cui un debugger legge e controlla un altro processo. Con `kernel.yama.ptrace_scope = 1` un processo può farlo solo con i programmi che ha avviato lui, o con quelli che lo autorizzano. Con `0` può farlo con quasi tutti i processi dello stesso utente.
>
> `1` è il default del kernel e la scelta di Fedora 45, ma su KDE il gestore dei crash (`plasma-drkonqi`) si porta dietro `elfutils` e quindi `yama-ptrace-enable`, che lo rimette a `0`.
>
> È una riduzione del rischio, non una barriera: un malware che gira come il tuo utente può ancora modificare i tuoi file o interrogare il portachiavi.

</details>

<details open>
<summary>Il comando <code>ptrace-scope</code></summary>

> Lo installa lo script di [§3](#s3), insieme alla voce di menu, che apre una finestra con i tre valori (selezionato quello attuale). Da terminale è lo stesso comando ([configs/bin/ptrace-scope](configs/bin/ptrace-scope)). L'autorizzazione passa da polkit, come per `run0-gui` ([§8.1](#s8-1)).

</details>

<details open>
<summary>Tenerla spenta anche dopo il riavvio</summary>

> Si usa un file letto dopo quello dello script:
>
> ```bash
> echo 'kernel.yama.ptrace_scope = 0' | sudo tee /etc/sysctl.d/91-ptrace.conf
> sudo sysctl -p /etc/sysctl.d/91-ptrace.conf
> ```
>
> Per tornare indietro si cancella il file e la si riaccende con `ptrace-scope 1`.

</details>

<details open>
<summary>Perché non usare <code>2</code> o <code>3</code> come valore fisso</summary>

> - `2` blocca anche F5 per C/C++ e l'eccezione con cui Wine e Proton autorizzano `wineserver`: un programma Windows che legge o scrive la memoria di un altro riceve «accesso negato», errore 5.
> - `3` disattiva ptrace del tutto e non si può cambiare fino al riavvio.

</details>

<sub>*[ritorna ad inizio sezione](#s3-2-dettagli)*</sub>

</dd></dl>
</details>

---

<a id="s4"></a>

## 4. Impostazioni Internazionali&nbsp;[↑](#indice)

Lingua del sistema (inglese) e tastiera (italiana) si scelgono nell'installer e restano quelle. Lo script imposta i **formati regionali**: valuta in euro, virgola decimale, carta A4, unità metriche, date giorno/mese/anno con orario a 24 ore.

```bash
sudo bash scripts/04-locale.sh
```

| Cosa | Categorie | Locale | Risultato |
|---|---|---|---|
| Formati | `LC_NUMERIC`, `LC_MONETARY`, `LC_MEASUREMENT`, `LC_PAPER`, `LC_NAME`, `LC_ADDRESS`, `LC_TELEPHONE` | `it_IT.UTF-8` | `1.234,56`, €, metrico, A4 |
| Date e ore | `LC_TIME` | `en_GB.UTF-8` | `Sat 14 Nov`, `14/11/2026`, 24 ore, settimana da lunedì |
| Lingua | `LANG` | non toccata | menu e messaggi in inglese |

Valgono dal prossimo riavvio. Verifica:

```bash
localectl status
locale currency_symbol     # €
date                       # Sat 14 Nov 23:58:51 CET 2026
```

<details id="s4-dettagli">
<summary><b>Dettagli</b>: perché le date in <code>en_GB</code>, passi dello script, cosa mostra <i>Region &amp; Language</i>, variabili</summary>
<dl><dd>

<details open>
<summary>Perché le date usano <code>en_GB</code></summary>

> Un locale è `lingua_PAESE`: la lingua decide i nomi (giorni, mesi), il paese le convenzioni. `en_GB` (inglese, Regno Unito) dà nomi in inglese ma ordine giorno/mese/anno e 24 ore, come in Italia. Con `en_US` sarebbero mese/giorno/anno con AM/PM; con `it_IT` anche `date` e `ls -l` scriverebbero `sab 14 nov`.

</details>

<details open>
<summary>Cosa fa lo script, passo per passo</summary>

> Fa ciò che di solito si fa a mano in *System Settings → Region & Language*, e in più imposta i formati a livello di sistema.
>
> 1. Installa i `glibc-langpack-*` necessari (`it`; `en` c'è già): senza, il locale non esiste e `localectl` lo rifiuta.
> 2. `localectl set-locale` con le otto categorie: finiscono in `/etc/locale.conf` e valgono per tutti gli utenti, anche fuori da Plasma (terminali, console).
> 3. Scrive gli stessi valori in `~/.config/plasma-localerc` dell'utente, con `kwriteconfig6`: è il file di *Region & Language*. I programmi userebbero comunque i formati di sistema, ma quella pagina mostra solo ciò che trova nel suo file: senza, riporterebbe "Standard format for American English" su ogni riga.

</details>

<details open>
<summary>Cosa deve mostrare <i>Region &amp; Language</i></summary>

> Esempi italiani da Numbers a Phone Numbers (`1000,01`, `24,00 €`, Metric, A4, `+39 …`), Time in inglese con data giorno/mese/anno e orario a 24 ore, Language American English.
>
> Due cose normali:
>
> - le righe impostate non riportano più la dicitura "Standard format for …" (compare solo sui valori non impostati);
> - Numbers mostra `1000,01` senza punto perché per l'italiano Qt separa le migliaia solo da cinque cifre (`10.000`).

</details>

<details open>
<summary>Cambiare le scelte</summary>

> Le due scelte sono variabili: `REGION_LOCALE` (formati) e `TIME_LOCALE` (date). Per avere anche le date in italiano: `sudo TIME_LOCALE=it_IT.UTF-8 bash scripts/04-locale.sh`.

</details>

<sub>*[ritorna ad inizio sezione](#s4-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/04-locale.sh`](scripts/04-locale.sh)

---

<a id="s5"></a>

## 5. Software di Base&nbsp;[↑](#indice)

I programmi che servono subito, prima del resto della guida. Sono tutti pacchetti nativi dei repo Fedora, tranne il browser.

```bash
sudo bash scripts/05-base-software.sh
```

| Programma | Pacchetti | Note |
|---|---|---|
| Midnight Commander | `mc` | File manager da terminale |
| htop | `htop` | Monitor dei processi |
| btop | `btop` | Monitor delle risorse più completo: CPU, memoria, dischi, rete, processi |
| Yakuake | `yakuake` | Terminale a discesa (F12) |
| Kate | `kate` | Editor di testo avanzato |
| KeePassXC | `keepassxc` | Gestore di password; può anche fare da portachiavi per Brave ([§5.1.1](#s5-1-1)) |
| Krusader | `krusader` e i programmi esterni che richiama | File manager a due pannelli |
| Browser | Brave Origin (default), Brave o Chrome | Dal repo ufficiale del vendor |

**Browser.** Di default lo script installa [Brave Origin](https://brave.com/origin/linux/). Per cambiare: `sudo BROWSER=brave bash scripts/05-base-software.sh` (valori: `braveorigin`, `brave`, `chrome`, `none`). Con `none` resta solo Firefox, già nativo (rpm) su Fedora.

<details id="s5-dettagli">
<summary><b>Dettagli</b>: perché il browser dal vendor, programmi richiamati da Krusader, Chrome e i repo di terze parti</summary>
<dl><dd>

<details open>
<summary>Perché il browser arriva dal vendor e non da Flatpak</summary>

> Per avere DRM (Widevine), estensioni e accelerazione GPU senza i limiti del sandboxing. Lo script aggiunge il repo ufficiale Brave.

</details>

<details open>
<summary>Programmi richiamati da Krusader</summary>

> | Funzione | Pacchetti |
> |---|---|
> | Confronto file (Kompare) | `kompare` |
> | Rinomina multipla (KRename) | `krename` |
> | Ricerca con `locate` | `plocate` |
> | Archivi `.arj`, `.deb`, `.lha`, `.lzma` | `arj`, `dpkg`, `lhasa`, `xz-lzma-compat` |
> | Estrazione dei `.rar` | `unrar` |
>
> `rar` (creazione, proprietario) e `unace` non sono in Fedora e restano disabilitati. Verifica in *Settings → Configure Krusader → Dependencies*.
>
> `plocate` aggiorna il suo indice una volta al giorno (`plocate-updatedb.timer`, già attivo): per usarlo subito, `sudo updatedb`.

</details>

<details open>
<summary>Chrome e i repo di terze parti</summary>

> Il repo `google-chrome` è uno dei repo di terze parti di Fedora che [§6](#s6) disattiva: lo script di quella sezione lo lascia attivo se Chrome è installato.

</details>

<sub>*[ritorna ad inizio sezione](#s5-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/05-base-software.sh`](scripts/05-base-software.sh)

<a id="s5-1"></a>

### 5.1 Brave Origin: portachiavi e profilo&nbsp;[↑](#indice)

Due passi opzionali, nell'ordine: dove Brave tiene la sua chiave di cifratura ([§5.1.1](#s5-1-1)) e il trasferimento del profilo da Windows ([§5.1.2](#s5-1-2)).

<a id="s5-1-1"></a>

#### 5.1.1 KeePassXC come portachiavi di Brave Origin&nbsp;[↑](#indice)

Opzionale. Brave cifra cookie e password con una chiave che tiene nel portachiavi della sessione, su KDE KWallet. KWallet, una volta aperto, dà i segreti a qualunque programma del tuo utente, senza dirtelo. KeePassXC invece mostra **quale programma** chiede **quale segreto** e lascia decidere a te.

È una protezione contro i programmi che frugano nel portachiavi, non contro un malware capace di controllare la tua sessione.

Lo script si lancia **due volte**, da un terminale nella sessione Plasma e con Brave Origin chiuso:

1. La prima volta chiede la password del nuovo database, poi configura tutto. Non lasciarla vuota, anche se compare la dicitura «optional».
   ```bash
   cd ~/Guida-Fedora && sudo bash scripts/05-base-software--keepassxc-secrets.sh
   ```
   Se il Secret Service è già libero, questa esecuzione fa tutto e lo dice: i passi 2 e 3 non servono.
2. **Esci dalla sessione e rientra**, senza aprire Brave.
3. Rilancia lo stesso comando: ora fa passare Brave Origin a KeePassXC, ed elenca i lanciatori modificati. Se Brave ha già dei dati, prima si aprono le finestre di KeePassXC per sbloccare il database e consentire l'accesso.
   ```bash
   cd ~/Guida-Fedora && sudo bash scripts/05-base-software--keepassxc-secrets.sh
   ```

**Fai un backup del database** (`~/.local/share/keepassxc/secret-service.kdbx`) **e non dimenticarne la password**: senza, cookie e password salvate in Brave sono persi.

**Uso quotidiano:**

- **Apri Brave dal menu.** Lanciato da terminale non ha le opzioni e cerca la chiave in KWallet.
- Al primo avvio di Brave si apre *Unlock Database*, poi *Access Request* con il nome del programma: controlla che sia Brave e consenti. L'autorizzazione vale finché Brave resta aperto.
- **Controlla dove scrivi.** Il dialogo resta in primo piano anche quando un'altra finestra prende il focus: prima di digitare la password, verifica che il cursore sia nel suo campo.
- **Dopo aver installato una web app da Brave**, rilancia lo script.

> [!WARNING]
> **Non annullare queste finestre mentre Brave aspetta.** Se la richiesta viene rifiutata, o KeePassXC viene chiuso con *Quit* in quel momento, Brave considera persa la chiave e **cancella i cookie**. Se non vuoi sbloccare, lascia la finestra dov'è e chiudi prima Brave.

<details id="s5-1-1-dettagli">
<summary><b>Dettagli</b>: cosa prepara lo script, dati che Brave ha già, effetti sulle altre app, regole KWin, togliere la chiave da KWallet</summary>
<dl><dd>

<details open>
<summary>Cosa prepara lo script</summary>

> | Cosa | Dettagli |
> |---|---|
> | Database | Creato solo se non esiste, e già esposto al Secret Service. La password la chiede `keepassxc-cli` nel terminale |
> | Istanza dedicata di KeePassXC | Separata da quella che usi per le tue password, che può restare chiusa o avere altri database aperti. Parte da sola quando un programma chiede un segreto, poi si riduce nell'area di notifica (icona scura); chiudere la finestra non la termina |
> | KWallet | Smette di offrire il Secret Service (`apiEnabled=false` in `kwalletrc`), ma lo cede solo al login successivo: per questo si esce e si rientra |
> | Brave Origin | I lanciatori del menu, e quelli delle web app già installate, usano `--password-store=gnome-libsecret` e `--disable-features=DbusSecretPortal`. Senza la seconda opzione Brave interroga anche KWallet e le schede possono restare appese |
> | Regole KWin | Le richieste di KeePassXC (di tutte le istanze) e di PolKit stanno sempre in primo piano |

</details>

<details open>
<summary>Cosa succede ai dati che Brave ha già</summary>

> Se Brave ha già cookie e password, lo script porta la sua chiave da KWallet a KeePassXC, così resti connesso ai siti. Se non la trova, o se trova dati che non si possono trasferire, si ferma prima di toccare Brave.

</details>

<details open>
<summary>Effetti sulle altre app</summary>

> Il Secret Service è lo standard con cui i programmi chiedono i segreti al portachiavi, e vale per tutte le app che lo usano, non solo per Brave. I segreti che avevano salvato in KWallet per questa via non vengono trasferiti. KWallet resta in uso per il Wi-Fi e le app KDE.

</details>

<details open>
<summary>Regole KWin: lingua e come non averle</summary>

> Le regole riconoscono i titoli in inglese: con Plasma o KeePassXC in un'altra lingua vanno adattate in *System Settings → Window Management → Window Rules*. Per non averle: `sudo KWIN_RULES=off bash scripts/…`.

</details>

<details open>
<summary>Togliere la chiave da KWallet</summary>

> Quando hai verificato che i siti ti riconoscono ancora, puoi eliminare da KWallet la cartella `Brave Keys` con `kwalletmanager`: finché resta lì, la chiave è leggibile anche senza passare da KeePassXC.

</details>

<sub>*[ritorna ad inizio sezione](#s5-1-1-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/05-base-software--keepassxc-secrets.sh`](scripts/05-base-software--keepassxc-secrets.sh)

<a id="s5-1-2"></a>

#### 5.1.2 Migrazione del profilo Brave da Windows&nbsp;[↑](#indice)

Opzionale, solo se vieni da Brave su Windows. Porta su Brave Origin l'intero profilo: segnalibri, cronologia, estensioni, impostazioni, Local Storage e, ricifrandoli, **cookie, sessioni, password e dati dei moduli**. Così resti connesso ai siti e ritrovi le finestre e le schede che avevi aperte.

**Prima di migrare:**

1. **Avvia Brave Origin una volta**, clicca *«Proceed with Origin for free on Linux»*, poi **chiudilo del tutto**: crea il profilo di destinazione e la voce `Brave Safe Storage` nel portachiavi. Deve restare chiuso per tutta la migrazione.
2. **Scegli come ottenere la chiave di cifratura di Windows:**

   | Modo | Cosa fare | Cosa serve |
   |---|---|---|
   | **Esportarla su Windows** | Lancia lì [`windows/brave-export-key.ps1`](vendor/brave-win2linux/windows/brave-export-key.ps1) (vedi [windows/README.md](vendor/brave-win2linux/windows/README.md)) finché il PC Windows è ancora in uso | I file `brave_appbound_key.hex` e, se presente, `brave_dpapi_key.hex`, salvati dove Fedora li legge ([§1.1](#s1-1)) |
   | **Ricavarla dal disco** (dual boot) | Nulla: ci pensa lo strumento, dalla partizione Windows montata e senza avviare Windows | La password di login di Windows e due pacchetti in più |

   Da Linux copia i `.hex` in `~` o su una chiavetta, **mai** sulla partizione Windows.
3. In dual boot, **monta la partizione Windows**. Basta in sola lettura: lo strumento non vi scrive mai.

**Procedura guidata.** Nella sessione Plasma, da terminale e **come utente normale, senza `sudo`** (allo strumento serve il tuo portachiavi via D-Bus):

```bash
sudo dnf install python3-cryptography python3-dbus python3-secretstorage kdialog
sudo dnf install python3-impacket python3-pycryptodomex    # solo per ricavare la chiave dal disco
cd ~/Guida-Fedora && python3 scripts/05-base-software--brave-migrate.py
```

Le finestre ti fanno scegliere il profilo di Windows e la destinazione in Brave Origin, mostrano un'anteprima, poi chiedono la chiave. Puoi migrare più profili uno dopo l'altro.

> [!WARNING]
> Se come destinazione scegli un **profilo esistente**, viene **sostituito** con quello di Windows. Il precedente resta in un backup accanto (`Brave-Origin.bak-<data>`).

**Al primo avvio dopo la migrazione** controlla cookie/sessioni, password e segnalibri. Alcune impostazioni protette (motore di ricerca, pagina iniziale) e le passkey di Windows Hello potrebbero non trasferirsi, e i percorsi di download di Windows vanno reimpostati.

<details id="s5-1-2-dettagli">
<summary><b>Dettagli</b>: come funziona la cifratura, scelte della procedura guidata, sostituzione del profilo, scelta del portachiavi, riga di comando, venv, submodule mancante</summary>
<dl><dd>

<details open>
<summary>Come funziona la cifratura</summary>

> Dalla v20 Brave su Windows usa l'**App-Bound Encryption** (`v20`, AES-256-GCM; i dati più vecchi usano DPAPI, `v10`), con una chiave che solo il servizio di elevazione di Brave, su quella installazione Windows, sa decifrare. Su Linux Brave Origin usa un altro schema: `v11`, AES-128-CBC con una chiave nel portachiavi (KWallet, o KeePassXC se hai fatto la [§5.1.1](#s5-1-1)).
>
> La migrazione quindi copia il profilo, decifra i segreti con la chiave di Windows e li ricifra nel formato di Brave Origin.

</details>

<details open>
<summary>Scelte della procedura guidata</summary>

> Senza variabili d'ambiente e in sessione grafica si aprono finestre `kdialog`, che in ordine chiedono:
>
> 1. **Il profilo di Windows**, tra quelli trovati sulle partizioni montate (di solito in `…/Users/<nome>/AppData/Local/BraveSoftware/Brave-Browser/User Data`), oppure una copia locale indicata a mano.
> 2. **La destinazione**: un profilo esistente, con il miglior abbinamento già selezionato, o un **nuovo profilo**. Il nome proposto è quello del profilo Windows; si può cambiare liberamente, senza limiti di lunghezza.
> 3. **Conferma dell'anteprima**: cosa viene migrato e cosa finisce nel backup.
> 4. **La chiave**: il file `.hex`, oppure la password di login di Windows, usata solo in memoria per sbloccare le chiavi sul disco montato e mai salvata.

</details>

<details open>
<summary>Come avviene la sostituzione</summary>

> Lo strumento salta le cache, consolida il database dei cookie nel percorso che Brave Origin legge davvero e ricifra cookie, password e dati dei moduli.
>
> - **Profilo esistente**: la sostituzione è atomica (Brave non vede mai un profilo a metà) e l'originale resta recuperabile dal backup.
> - **Nuovo profilo**: non sovrascrive nulla. Copia il profilo in una cartella nuova e lo registra in `Local State`, di cui salva prima una copia (`Local State.bak-<data>`).
>
> La chiave di cifratura e il free-tier stanno fuori dal profilo e non si toccano. Finestre e schede tornano perché riprendere la sessione («Continua da dove avevi interrotto») è il comportamento predefinito di Brave.

</details>

<details open>
<summary>Quale portachiavi viene usato</summary>

> La chiave di Brave Origin viene cercata sia in KWallet sia nel Secret Service (KeePassXC: sblocca il database e consenti l'accesso quando lo chiede) e provata sui dati che Brave Origin ha già. Se i due portachiavi hanno chiavi diverse e non c'è modo di capire quale sia quella giusta, lo strumento si ferma: indicala con `BRAVE_KEYRING=kwallet` o `BRAVE_KEYRING=secretservice`.

</details>

<details open>
<summary>Senza grafica, o per automatizzare</summary>

> Con `BRAVE_SRC` impostata, o fuori da una sessione grafica, lo strumento resta a riga di comando e legge la chiave da file:
>
> ```bash
> BRAVE_SRC="/run/media/<utente>/<disco>/Users/<nome>/AppData/Local/BraveSoftware/Brave-Browser/User Data" \
> BRAVE_KEY="$HOME/brave_appbound_key.hex" \
> BRAVE_DPAPI_KEY="$HOME/brave_dpapi_key.hex" \
> python3 scripts/05-base-software--brave-migrate.py
> ```
>
> | Variabile | Significato |
> |---|---|
> | `BRAVE_SRC` | La cartella `User Data` di Windows o direttamente il profilo |
> | `BRAVE_KEY` | Il file della chiave App-Bound, per i segreti v20 (il caso normale) |
> | `BRAVE_DPAPI_KEY` | Solo se restano segreti v10 |
> | `BRAVE_PROFILE` | Default `Default` |
> | `BRAVE_DEST` | Default `~/.config/BraveSoftware/Brave-Origin` |
> | `BRAVE_KEYRING` | Quale portachiavi usare, se non lo capisce da solo |
>
> Con `--list` stampa solo ciò che troverebbe (profili Windows, destinazioni e abbinamenti), senza migrare nulla.

</details>

<details open>
<summary>Tenere impacket fuori dal sistema, in un venv</summary>

> I due pacchetti per ricavare la chiave dal disco possono stare in un venv dedicato, così impacket non entra nel sistema base:
>
> ```bash
> python3 -m venv --system-site-packages ~/.venv-bravemig
> ~/.venv-bravemig/bin/pip install impacket pycryptodomex
> ```
>
> Lo strumento gira identico lanciandolo col `python` del venv.

</details>

<details open>
<summary><b>Problema:</b> se lo script dice che il submodule non è inizializzato</summary>

> Il migratore è un progetto a sé, incluso nella guida come **submodule**. Se hai clonato la guida senza `--recurse-submodules` ([§2.1](#s2-1), passo 3), inizializzalo con `git submodule update --init vendor/brave-win2linux`.

</details>

<sub>*[ritorna ad inizio sezione](#s5-1-2-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/05-base-software--brave-migrate.py`](scripts/05-base-software--brave-migrate.py) (launcher sottile). Il migratore è un progetto a sé — [brave-win2linux](https://github.com/davidedg/brave-win2linux), incluso come submodule in [`vendor/brave-win2linux/`](vendor/brave-win2linux/); lato Windows in [`vendor/brave-win2linux/windows/`](vendor/brave-win2linux/windows/)

---

<a id="s6"></a>

## 6. Repository e Codec Multimediali (negativo17)&nbsp;[↑](#indice)

Aggiunge **`fedora-multimedia` di [negativo17](https://negativo17.org/multimedia/)**, l'unico repository esterno per codec, driver NVIDIA ([§10](#s10)) e Steam ([§50](#s50)).

```bash
sudo bash scripts/06-repos-codecs.sh
```

> [!WARNING]
> **Mai abilitare RPM Fusion**, né i repo `rpmfusion-nonfree-*` di Fedora (Plasma Welcome, Discover, `fedora-third-party enable`): è incompatibile con negativo17.

<details id="s6-dettagli">
<summary><b>Dettagli</b>: passi dello script, perché negativo17, alternative a RPM Fusion, esclusioni (NVIDIA, Mesa), limite degli aggiornamenti, COPR</summary>
<dl><dd>

<details open>
<summary>Cosa fa lo script, passo per passo</summary>

> 1. Si ferma se trova RPM Fusion installato.
> 2. Spegne i repo di terze parti di Fedora con `fedora-third-party disable`: `rpmfusion-nonfree-nvidia-driver`, `rpmfusion-nonfree-steam` e `google-chrome` (che resta attivo se hai scelto Chrome in [§5](#s5)). Flathub e il repo Cisco openh264 non vengono toccati.
> 3. Importa la chiave negativo17 **solo se l'impronta coincide** con quella fissata nello script (`0C5D 0F47 0484 AE2F C40A 9B65 97F3 0089 93E8 909B`, scade il 31/08/2029). La chiave non è in `distribution-gpg-keys`, e da Fedora 45 RPM rifiuta i pacchetti con firma non verificabile.
> 4. Aggiunge `fedora-multimedia` con `excludepkgs=akmod-nvidia,kmod-nvidia,mesa*`.
> 5. Lancia `dnf upgrade`: gli obsoletes di negativo17 sostituiscono da soli `ffmpeg-free`, `libavcodec-free`, `gstreamer1-plugins-bad-free`, openh264 di Cisco, ecc.
> 6. Installa `ffmpeg gstreamer1-plugins-bad gstreamer1-plugins-ugly gstreamer1-plugin-libav`, poi verifica che ffmpeg venga da negativo17, con x264, x265, fdk-aac e NVENC.

</details>

<details open>
<summary>Perché spegnere repo che sono già spenti</summary>

> I repo di terze parti arrivano con il gruppo `kde-desktop`, che installa `fedora-workstation-repositories`. Di default sono spenti, ma Plasma Welcome può proporre di attivarli: riporterebbero akmod e lo Steam di RPM Fusion. Spegnerli in modo esplicito lo evita.

</details>

<details open>
<summary>Perché negativo17 e non RPM Fusion</summary>

> negativo17 dichiara: *"This repository is NOT compatible with RPMFusion"*. I due pubblicano pacchetti con lo stesso nome (`ffmpeg`, `x264`, `gstreamer1-plugins-ugly`, `nvidia-settings`, `steam`…).
>
> Lato codec non si perde nulla: l'ffmpeg di negativo17 ha gli stessi encoder (x264, x265, SVT-AV1, fdk-aac, `h264/hevc/av1_nvenc`), gli stessi hwaccel (`cuda`, `vaapi`, `vdpau`, `vulkan`) e gli stessi filtri CUDA.
>
> `fedora-multimedia` contiene anche tutto il set NVIDIA/CUDA e Steam: i repo `fedora-nvidia` e `fedora-steam` dello stesso autore non servono.

</details>

<details open>
<summary>Alternative ai pacchetti che stanno solo in RPM Fusion</summary>

> | Pacchetto RPM Fusion | Alternativa |
> |---|---|
> | `lpf-mscore-fonts` (font Microsoft) | Costruiti in locale dallo script di [§16.0.2](#s16-0-2) |
> | `megasync` | Repo ufficiale MEGA ([§15.3](#s15-3)) |
> | `v4l2loopback` (camera virtuale di OBS) | Nessuna: non è né in Fedora né in negativo17 |
> | Emulatori (PCSX2, PPSSPP…), Kodi, Telegram | Flathub ([§16.0.1](#s16-0-1)); Discord: [§16.6](#s16-6) |
> | `vlc-plugins-freeworld`, `obs-studio-freeworld`, `audacity-freeworld` | Non servono: VLC, OBS e Audacity di Fedora usano l'ffmpeg di negativo17 (`libavcodec.so.63`), quindi hanno tutti i codec |

</details>

<details open>
<summary>Perché il modulo NVIDIA è escluso</summary>

> Il modulo deve arrivare solo da `dkms-nvidia` ([§10](#s10)). Senza esclusione, `dnf install nvidia-driver` sceglie akmod come provider di `nvidia-kmod` (`kmod-nvidia` è solo un metapacchetto che richiede akmod).

</details>

<details open>
<summary>Perché Mesa resta quella di Fedora</summary>

> negativo17 ricompila Mesa con **Epoch 1**: la sua versione vincerebbe sempre, anche quando Fedora ne pubblica una più recente. L'unica differenza funzionale (spec 26.2.6) è `-Dvideo-codecs=all`, cioè H.264, H.265 e VC-1 in hardware nei driver video di Mesa (VA-API e Vulkan Video per AMD, Intel e nouveau/NVK).
>
> Qui non serve: la codifica e la decodifica hardware passano da NVENC/NVDEC del driver NVIDIA (`nvidia-driver-cuda-libs`), direttamente per ffmpeg, mpv e OBS, tramite VA-API (`libva-nvidia-driver`, [§10](#s10)) per i browser. Il 5900X non ha grafica integrata. Con la Mesa di Fedora resta aggiornato anche il fallback grafico (llvmpipe, [§10](#s10)).

</details>

<details open>
<summary>Limite noto: aggiornamenti di altri pacchetti con Epoch 1</summary>

> `libva`, `mpv`, `libheif`, `openh264`, `intel-mediasdk` e `xeve`/`xevd` restano quelli di negativo17 anche quando Fedora ne pubblica di più recenti: i loro aggiornamenti, anche di sicurezza, arrivano quando li ricompila negativo17. È il prezzo del repository unico. Per vederli:
>
> ```bash
> rpm -qa --qf '%{epoch} %{name} %{vendor}\n' | grep negativo17
> ```

</details>

<details open>
<summary>Perché i COPR sono limitati ai propri pacchetti</summary>

> I COPR delle sezioni successive (kernel CachyOS [§11](#s11), periferiche [§13](#s13)) sono mantenuti da singole persone. Se uno di loro pubblicasse un pacchetto con lo stesso nome di uno Fedora, `dnf upgrade` potrebbe installare quella build senza chiedere. Per questo ogni script che aggiunge un COPR lo limita subito ai pacchetti che gli servono, con `includepkgs` (`repo_limit` in [`scripts/lib/common.sh`](scripts/lib/common.sh)). È il contrario dell'`excludepkgs` di negativo17: si elenca ciò che si prende, non ciò che si esclude.
>
> Il limite sta in `/etc/dnf/repos.override.d` e resta anche se il `.repo` viene riscritto. Per vederlo: `grep -r includepkgs /etc/dnf/repos.override.d`.
>
> Se un pacchetto richiedesse una nuova dipendenza dallo stesso COPR, dnf si fermerebbe con *nothing provides*. Si allarga l'elenco con `sudo dnf config-manager setopt '<id-repo>.includepkgs=…'`.
>
> I repository dei vendor (Brave, VS Code) non sono limitati: pubblicano solo i propri prodotti.

</details>

<sub>*[ritorna ad inizio sezione](#s6-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/06-repos-codecs.sh`](scripts/06-repos-codecs.sh)

---

<a id="s7"></a>

## 7. Secure Boot: Chiave Personale (MOK o db)&nbsp;[↑](#indice)

Secure Boot resta **attivo**. I moduli NVIDIA e il kernel CachyOS, che Fedora non firma, si firmano con una **chiave personale**, creata e registrata durante l'installazione ([§2.2](#s2-2), passi 7 e 8).

La chiave si può registrare in due posti. Da questo dipendono il kernel CachyOS da usare e la possibilità di giocare con Easy Anti-Cheat v2 (Fortnite):

| Chiave registrata | Dove sta | Kernel CachyOS | Giochi con EAC v2 ([§51](#s51)) |
|---|---|---|---|
| Come **MOK** (Machine Owner Key) | in shim; la registra l'installazione | COPR ufficiale ([§11.A](#s11-a)) | **no**: EAC rifiuta ogni MOK che non conosce |
| Solo nel **`db`** | nel firmware; si aggiunge a mano dal BIOS ([§7.3](#s7-3)) | COPR con la patch ([§11.B](#s11-b)) | **sì**, avviando il kernel OGC |

**Quale scegliere.** Resta sulla MOK, che è già pronta, se non ti servono giochi con EAC v2. Altrimenti sposta la chiave nel `db` seguendo [§7.3](#s7-3): si può fare anche in un secondo momento. Il kernel Fedora funziona in entrambi i casi.

Verifica:

```bash
mokutil --sb-state                            # SecureBoot enabled
mokutil --test-key /var/lib/dkms/mok.pub      # MOK: "... is already enrolled"; db: "... is already in db"
```

> [!WARNING]
> **La chiave privata (`/var/lib/dkms/mok.key`) è un segreto.** Chi la possiede può firmare codice che questa macchina accetterebbe al boot. Il disco non è cifrato ([§1.2](#s1-2)): è protetta solo dai permessi di root, e nei backup per percorso ([§15](#s15)) va inclusa solo se il backup è cifrato.

<details id="s7-dettagli">
<summary><b>Dettagli</b>: catena di fiducia e chi firma cosa, dove sta la chiave, registrazione saltata al primo avvio</summary>
<dl><dd>

<details open>
<summary>Catena di fiducia e chi firma cosa</summary>

> Firmware (chiavi Microsoft) → shim (firmato Microsoft) → GRUB e kernel Fedora (firmati Fedora) → moduli kernel. Due componenti di questo setup non sono firmati da Fedora:
>
> | Componente | Chi firma | Quando |
> |---|---|---|
> | Moduli NVIDIA open, pacchetto `dkms-nvidia` ([§10](#s10)) | DKMS, in automatico a ogni ricompilazione | installazione driver e ogni nuovo kernel, CachyOS compreso |
> | Kernel CachyOS ([§11](#s11)) | hook `kernel-install` con `sbsign`, stessa chiave (certificato convertito in `mok.pem`) | installazione e ogni aggiornamento del kernel |

</details>

<details open>
<summary>Dove sta la chiave</summary>

> La crea `02b` in `/var/lib/dkms/mok.key` (privata, `0600`) e `/var/lib/dkms/mok.pub` (certificato DER). È il percorso che la DKMS di Fedora usa di default, ribadito comunque in `/etc/dkms/framework.conf.d/90-fedora-guide.conf`. Nel firmware e in shim va solo la parte pubblica (`mok.pub`).
>
> Se la perdi, generane una nuova e registrala: i moduli si rifirmano alla prossima ricompilazione DKMS.

</details>

<details open>
<summary><b>Problema:</b> se la registrazione al primo avvio è stata saltata</summary>

> Rimettila in coda e riavvia:
>
> ```bash
> sudo mokutil --import /var/lib/dkms/mok.pub && sudo reboot   # password temporanea: solo cifre
> # al riavvio, MokManager: Enroll MOK -> Continue -> Yes -> password
> ```
>
> La password serve una sola volta, in MokManager, che legge la tastiera con il layout US: con la tastiera italiana lettere e simboli finirebbero su tasti diversi, con solo cifre non ci sono sorprese.

</details>

<sub>*[ritorna ad inizio sezione](#s7-dettagli)*</sub>

</dd></dl>
</details>

<a id="s7-1"></a>

### 7.1 Dopo un aggiornamento del BIOS&nbsp;[↑](#indice)

Un aggiornamento del BIOS può riportare il firmware alle impostazioni di fabbrica e cancellare la chiave personale, sia la MOK sia quella aggiunta al `db`. Dipende dalla scheda madre: controlla ogni volta. Senza chiave il kernel Fedora parte, quello CachyOS (il predefinito, [§11](#s11)) no:

- GRUB mostra `bad shim signature` e `you need to load the kernel first`, poi *Press any key to continue*;
- premuto un tasto, compare il menu di GRUB, che resta fermo: non passa da solo a un altro kernel;
- scegli un kernel Fedora (senza `cachyos` nel nome): parte, ma senza il driver NVIDIA ([§10](#s10)).

Da lì:

1. Nel BIOS ricontrolla Secure Boot **attivo**, CSM **spento**, e Fedora prima di Windows nell'ordine di avvio. Se la voce Fedora è sparita, avvia una volta dal disco Fedora con il menu di avvio del firmware: shim la ricrea da solo.
2. Registra di nuovo la chiave, nello stesso posto di prima:
   - **MOK**: `sudo mokutil --import /var/lib/dkms/mok.pub && sudo reboot`, con una password temporanea di **sole cifre**; poi in MokManager *Enroll MOK* → *Continue* → *Yes* → password;
   - **`db`**: ripeti i passi 1–3 di [§7.3](#s7-3). Non registrarla come MOK nel frattempo, se vuoi giocare con EAC v2.
3. Se usi il kernel OGC ([§51](#s51)), controlla anche la chiave *ublue kernel*: rilancia `sudo bash scripts/51-ogc-kernel.sh`, che la rimette in coda se manca.
4. Al riavvio partono di nuovo il kernel CachyOS e il driver NVIDIA, già firmati con la stessa chiave. Conferma con `sudo bash scripts/99-verify.sh`.

In alternativa si può spegnere Secure Boot nel BIOS il tempo di riparare: nessuna firma viene controllata e parte tutto. **Riaccendilo subito dopo**: il lockdown del kernel e la verifica delle firme dei moduli dipendono da Secure Boot attivo ([§11](#s11)).

<a id="s7-2"></a>

### 7.2 Aggiornamenti firmware (fwupd)&nbsp;[↑](#indice)

fwupd, già installato e usato anche da Discover, aggiorna il firmware dei dispositivi pubblicati su LVFS:

```bash
fwupdmgr refresh
fwupdmgr get-updates
fwupdmgr update
```

Il BIOS della scheda madre di solito non è su LVFS e si aggiorna dal BIOS stesso ([§7.1](#s7-1)).

<details>
<summary>Chiavi Microsoft del 2023: perché servono e come controllarle</summary>

> Tra gli aggiornamenti ci sono anche le chiavi di Secure Boot del firmware: KEK, db (le CA Microsoft) e dbx (la lista di revoca). Le MOK invece stanno in shim e fwupd non le tocca.
>
> Le CA Microsoft del 2011, che firmano shim, sono scadute nel 2026 e vengono sostituite da quelle del 2023. Lo shim di Fedora 45 è firmato con entrambe, quindi oggi parte con le une o con le altre. I prossimi shim potrebbero avere solo la firma 2023: `99-verify.sh` segnala con una nota se il firmware non ha ancora le chiavi 2023. Si controlla anche a mano:
>
> ```bash
> mokutil --kek | grep 'CN='   # atteso anche: Microsoft Corporation KEK 2K CA 2023
> mokutil --db | grep 'CN='    # atteso anche: Microsoft UEFI CA 2023
> ```
>
> Se mancano, arrivano con `fwupdmgr update` (se il produttore le ha pubblicate su LVFS), con un aggiornamento del BIOS o da Windows Update.

</details>

<a id="s7-3"></a>

### 7.3 Spostare la chiave nel db del firmware&nbsp;[↑](#indice)

Serve **solo per i giochi con EAC v2** ([§51](#s51)): Epic [indica esplicitamente](https://onlineservices.epicgames.com/news/introducing-easy-anti-cheat-linux-v2) che le chiavi personali vanno nel `db` del firmware, non tra le MOK.

L'ordine conta: **prima la chiave nel `db`, poi il kernel di [§11.B](#s11-b), per ultima la rimozione della MOK**. Togliendo subito la MOK, il kernel CachyOS non partirebbe e il driver NVIDIA verrebbe rifiutato. Se qualcosa va storto resta il kernel Fedora in GRUB.

> [!WARNING]
> **Windows con BitLocker:** cambiare il `db` può fargli chiedere la chiave di ripristino. Tienila a portata di mano, o sospendi BitLocker prima.

**1. Copia il certificato** dove il BIOS può leggerlo. Solo la parte pubblica, **mai `mok.key`**:

```bash
sudo cp /var/lib/dkms/mok.pub /boot/efi/guida-db.cer
systemctl reboot --firmware-setup
```

**2. Aggiungilo al `db` dal BIOS.** Sulle Gigabyte AORUS, i nomi possono cambiare un po' con la versione:

1. *Boot* → *Secure Boot*: imposta *Secure Boot Mode* su **Custom** e apri **Key Management**;
2. **Authorized Signatures (db)** → **Append**. Non *Update*, che sostituisce tutte le chiavi;
3. se chiede di caricare i valori di fabbrica rispondi **No**, poi scegli il disco e `guida-db.cer`, di tipo *Public Key Certificate*;
4. controlla che le chiavi nel `db` siano aumentate di una, salva ed esci.

Lascia la modalità su *Custom*: tornando a *Standard* il BIOS può ripristinare le chiavi di fabbrica.

**3. Verifica da Fedora**, e fermati se il risultato è diverso:

```bash
mokutil --sb-state                         # SecureBoot enabled
mokutil --test-key /var/lib/dkms/mok.pub   # "... is already in db"
sudo rm /boot/efi/guida-db.cer
```

**4. Installa il kernel CachyOS con la patch** ([§11.B](#s11-b)) e riavvia. La MOK è ancora registrata, ed è giusto così: quel kernel accetta la chiave in entrambi i posti.

```bash
sudo CACHY_PLATFORM=1 bash scripts/11-cachyos-kernel.sh && sudo reboot
uname -r        # dopo il riavvio: deve contenere "platform"
nvidia-smi
```

**5. Togli la MOK.** `mokutil` chiede una password temporanea (solo cifre), da ripetere nella schermata blu di MokManager: *Delete MOK* → *Continue* → *Yes* → password → *Reboot*.

```bash
sudo mokutil --delete /var/lib/dkms/mok.pub && sudo reboot
```

**6. Controlla le MOK rimaste:**

```bash
mokutil --list-enrolled | grep 'Subject:'
nvidia-smi
```

Devono restare solo la CA di Fedora (`CN=fedoraca`), che shim aggiunge da solo, e *ublue kernel* se hai già installato OGC. Qui `mokutil --test-key` non basta: guarda prima il `db` e risponde `already in db` anche se la chiave è ancora registrata come MOK. `99-verify.sh` distingue i due casi.

<details>
<summary>Tornare alla MOK (procedura non provata)</summary>

> `mokutil` rifiuta di importare una chiave che è già nel `db`, quindi va prima tolta da lì. La procedura è ricavata dal comportamento di `mokutil`, **non provata**:
>
> 1. nel BIOS, *Key Management* → **Restore Factory Keys**, che riporta il `db` alle sole chiavi di fabbrica;
> 2. avvia il kernel **Fedora** da GRUB: CachyOS non parte, e senza driver NVIDIA il desktop usa simpledrm ([dettagli della §10](#s10-dettagli));
> 3. rimetti in coda la MOK con `sudo mokutil --import /var/lib/dkms/mok.pub`, riavvia e scegli *Enroll MOK*;
> 4. se vuoi tornare al COPR ufficiale: `sudo CACHY_PLATFORM=0 bash scripts/11-cachyos-kernel.sh` ([§11.A](#s11-a)).

</details>

---

<a id="s8"></a>

## 8. Sicurezza: YubiKey, Firewall&nbsp;[↑](#indice)

<a id="s8-1"></a>

### 8.1 YubiKey — autenticazione U2F&nbsp;[↑](#indice)

Da utente normale (il file delle chiavi va nella tua home). Controlla prima le feature authselect già attive con `authselect current` e riportale nel comando `select`, che le sostituisce tutte:

```bash
sudo dnf install -y pam-u2f pamu2fcfg
mkdir -p ~/.config/Yubico
pamu2fcfg > ~/.config/Yubico/u2f_keys          # tocca la YubiKey quando lampeggia
authselect current
sudo authselect select local with-silent-lastlog with-mdns4 with-pam-u2f
```

> [!WARNING]
> Prima di chiudere la sessione, prova `sudo -k && sudo true` in un nuovo terminale, tenendo aperto quello attuale come rete di sicurezza.

<details>
<summary>Programmi grafici come root</summary>

> Una voce di menu con `sudo` o `kdesu` non mostra la richiesta della YubiKey: la chiave lampeggia, ma nessuna finestra lo dice, e senza un tocco resta in attesa o fallisce in silenzio. La finestra di autenticazione di polkit invece mostra "Please touch the FIDO authenticator". Quindi:
>
> - **file e cartelle di sistema**: niente file manager come root. In Dolphin c'è "Act as Administrator"; in Dolphin e Krusader si apre il percorso `admin:/etc` (kio-admin, già installato). Ogni operazione passa da polkit;
> - **altri programmi** (es. Filelight su `/`): `run0-gui` ([configs/bin/run0-gui](configs/bin/run0-gui)) li avvia come root con `run0` di systemd, che autentica con polkit. Si installa dalla cartella del repo:
>
> ```bash
> sudo install -m 755 configs/bin/run0-gui /usr/local/bin/run0-gui
> ```
>
> Nella voce di menu (tasto destro sul menu → Modifica applicazioni, duplicando la voce originale): **Program** `run0-gui`, **Command-line arguments** il comando originale (`filelight %u`, `krusader -qwindowtitle %c %u`).
>
> Il programma gira come servizio transitorio `root-gui-<programma>-<pid>`, il nome che compare nella finestra di polkit, con `HOME=/root` (configurazione di root, non la tua) e tramite XWayland.

</details>

<a id="s8-2"></a>

### 8.2 Firewall — Safing Portmaster&nbsp;[↑](#indice)

Installa Portmaster v2 al posto di firewalld:

```bash
sudo bash scripts/08-security--portmaster.sh
```

**Poi riavvia il computer**: Portmaster parte solo al riavvio, che lo script non esegue ma ricorda alla fine. Fino ad allora resta attivo firewalld. Verifica dopo il riavvio: `systemctl is-active portmaster`.

- **Connessioni in entrata**: Portmaster le blocca in modo predefinito, SSH compreso. Se amministri il PC da remoto, consenti `sshd` dall'interfaccia prima di averne bisogno.
- **Se la rete smette di funzionare**: `sudo systemctl stop portmaster`. Arrestandosi, il servizio ripristina le regole iptables (`--recover-iptables`).
- **Per aggiornare il pacchetto** rilancia lo script: non c'è un repo, quindi `dnf upgrade` non lo aggiorna.

> [!WARNING]
> Dopo un aggiornamento del pacchetto **il traffico non è filtrato fino al riavvio del computer**: l'installazione ferma il servizio e non lo riavvia.

<details id="s8-2-dettagli">
<summary><b>Dettagli</b>: download e integrità, firewalld e reti NAT, VM libvirt e DNS, dipendenze non dichiarate, aggiornamenti, disinstallazione, altro</summary>
<dl><dd>

<details open>
<summary>Download e integrità</summary>

> Safing pubblica l'RPM solo con il numero di versione nel nome, e non offre un repository dnf. Lo script legge l'ultima versione stabile dall'indice delle release (`stable.v3.json`), poi installa l'RPM.
>
> Il download è protetto solo da HTTPS. L'RPM non è firmato e né l'indice né l'URL ne pubblicano lo SHA-256: dnf5 avvisa `skipped OpenPGP checks`, ed è atteso.

</details>

<details open>
<summary>firewalld e reti NAT</summary>

> `portmaster.service` dichiara `Conflicts=firewalld.service`, quindi i due non possono girare insieme: avviandone uno, systemd ferma l'altro. Lo script disabilita firewalld senza fermarlo: continua a filtrare fino al riavvio, poi il firewall è Portmaster, senza ambiguità.
>
> Le reti NAT di libvirt ([§14](#s14)) e i container Podman, senza firewalld, usano direttamente nftables.

</details>

<details open>
<summary><b>Problema:</b> se una VM libvirt non risolve i nomi</summary>

> Portmaster blocca le connessioni in entrata, quindi una VM sulla rete NAT `default` riceve l'indirizzo (DHCP) ed esce su Internet, ma non raggiunge il DNS dell'host (`192.168.122.1`). Basta impostare nella VM un DNS esterno (es. `9.9.9.9`).

</details>

<details open>
<summary>Dipendenze che l'RPM non dichiara</summary>

> **iptables.** `portmaster-core` intercetta il traffico con iptables e NFQUEUE, tramite la libreria go-iptables che **esegue il comando `iptables`**. Non è garantito che sia installato, per questo lo script installa `iptables-nft` (l'iptables di Fedora, che usa nftables).
>
> **OpenSSL 3.** L'interfaccia (`/usr/bin/portmaster` nell'RPM, che lo scriptlet sposta in `/usr/lib/portmaster/`) è collegata a `libssl.so.3`. Fedora 45 è passata a OpenSSL 4 (`openssl-libs` contiene solo `libssl.so.4`) e la vecchia versione sta nel pacchetto di compatibilità `openssl3-libs`: senza, `portmaster` esce subito con `error while loading shared libraries: libssl.so.3`. Il servizio `portmaster-core` è statico e filtra comunque il traffico.
>
> Lo script estrae l'interfaccia dall'RPM scaricato e installa `openssl3-libs` **solo se** la richiede ancora. Il problema è [safing/portmaster#2320](https://github.com/safing/portmaster/issues/2320): l'interfaccia parla solo con il servizio locale in HTTP e non le serve TLS. Quando una versione corretta sarà installata, `ldd /usr/lib/portmaster/portmaster | grep libssl.so.3` non mostrerà più nulla e la libreria si toglie con `sudo dnf remove openssl3-libs` (nient'altro la richiede).

</details>

<details open>
<summary>Aggiornamenti</summary>

> Dopo l'installazione Portmaster aggiorna da solo i propri componenti, all'avvio e poi ogni ora. Gli aggiornamenti sono firmati da Safing, e `stable.v3.json` riporta lo SHA-256 di ogni componente. Rilanciare lo script serve solo per aggiornare il pacchetto RPM in sé: dnf installa la versione nuova sopra la precedente.

</details>

<details open>
<summary>Disinstallazione</summary>

> `sudo dnf remove portmaster && sudo systemctl enable --now firewalld`. Lo scriptlet rimuove anche `/usr/lib/portmaster` e `/var/lib/portmaster`.

</details>

<details open>
<summary>Servizio, Secure Boot, SELinux e DNS</summary>

> - **Servizio**: lo scriptlet del pacchetto abilita da solo `portmaster.service` e aggiunge l'avvio automatico dell'interfaccia (`/etc/xdg/autostart/portmaster.desktop`).
> - **Secure Boot**: nessun modulo kernel, quindi niente da firmare ([§7](#s7)).
> - **SELinux**: lo scriptlet assegna a `portmaster-core` il contesto `bin_t` (`semanage fcontext`) e lo rimuove alla disinstallazione.
> - **DNS**: le richieste che le app fanno a systemd-resolved via D-Bus vengono attribuite a systemd-resolved, non all'app. Le connessioni vengono comunque riconosciute per indirizzo IP.

</details>

<sub>*[ritorna ad inizio sezione](#s8-2-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/08-security--portmaster.sh`](scripts/08-security--portmaster.sh) (solo [§8.2](#s8-2))

---

<a id="s9"></a>

## 9. Snapshot: Snapper + grub-btrfs + Btrfs Assistant&nbsp;[↑](#indice)

Snapshot automatici del sistema: uno al giorno, più uno prima e uno dopo ogni transazione dnf, anche da Discover. Si avviano dal menu di GRUB (voce *Fedora Linux snapshots*) e si gestiscono dalla GUI Btrfs Assistant.

```bash
sudo bash scripts/09-btrfs-snapper.sh
```

Il sistema (`root`) ne tiene al massimo una ventina, perché per il ripristino di file e dati ci sono i backup ([§15](#s15)):

| Tipo | Quanti | Variabile |
|---|---|---|
| Giornalieri (timeline) | ultimi **8** giorni, uno al giorno | `SNAP_DAILY` |
| Pre/post di dnf | ultimi **12** (6 transazioni: uno prima e uno dopo) | `SNAP_NUMBER` |
| Importanti (li crea `snapper rollback`) | ultimi **4** | `SNAP_IMPORTANT` |
| Orari, settimanali, mensili, annuali | nessuno | — |

`home` ha solo gli snapshot fatti a mano. Verifica:

```bash
snapper ls
snapper -c home ls
```

<details id="s9-dettagli">
<summary><b>Dettagli</b>: cosa configura lo script, submodule fissati a un commit, timer e pulizia, altri limiti, subvolumi esclusi</summary>
<dl><dd>

<details open>
<summary>Cosa configura lo script</summary>

> - **Snapper**, con le config `root` e `home`.
> - **[grub-btrfs](https://github.com/Antynea/grub-btrfs)**, che permette di avviare uno snapshot direttamente dal menu di GRUB.
> - **Gli hook DNF5 di [SysGuides](https://github.com/SysGuides/sysguides-snapper-fedora)**, che fanno gli snapshot prima e dopo ogni transazione.
> - **Btrfs Assistant**, la GUI di gestione.

</details>

<details open>
<summary>Niente codice scaricato mentre lo script gira</summary>

> grub-btrfs (non pacchettizzato in Fedora) e gli hook di SysGuides sono submodule del repo in `vendor/`, fissati a un commit verificato ([§2.1](#s2-1), passo 3). Lo script fa gli stessi passi di `install.sh` di SysGuides senza lanciarlo, perché quello clonerebbe grub-btrfs da sé, senza versione fissata.
>
> Per aggiornarli: `git -C vendor/<nome> fetch && git -C vendor/<nome> checkout <commit>`, poi leggere le modifiche e fare commit del nuovo riferimento.

</details>

<details open>
<summary>Timer e pulizia</summary>

> Il timer della timeline di Snapper è orario: lo script lo porta a una volta al giorno (drop-in `snapper-timeline.timer.d/90-fedora-guide.conf`, con `Persistent=true` per recuperare il giro saltato a PC spento).
>
> La pulizia (`snapper-cleanup.timer`) gira ogni ora e non tocca gli snapshot più giovani di un'ora: dopo una transazione dnf il limite può essere superato per poco.
>
> Le quote Btrfs restano spente: rallentano gli snapshot e qui non servono.

</details>

<details open>
<summary>Usare altri limiti</summary>

> `sudo SNAP_DAILY=5 SNAP_NUMBER=10 bash scripts/09-btrfs-snapper.sh`.

</details>

<details open>
<summary>Subvolumi esclusi</summary>

> I subvolumi della home (`games`, `steam`, `nvcache`, `appimages`, creati in [§2.5](#s2-5)) **non hanno una config Snapper**: stanno fuori da `root` e `home`, quindi restano esclusi senza ulteriori azioni ([§1.4](#s1-4)).

</details>

<sub>*[ritorna ad inizio sezione](#s9-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/09-btrfs-snapper.sh`](scripts/09-btrfs-snapper.sh)

---

<a id="s10"></a>

## 10. Driver GPU NVIDIA (RTX 5080)&nbsp;[↑](#indice)

Il driver arriva da negativo17 come normali pacchetti RPM, con il modulo kernel **open**, l'unico che funziona con la RTX 5080 (Blackwell). **Mai** il `.run` di NVIDIA né `akmod-nvidia`.

Prima servono:

- i subvolumi della home ([§2.5](#s2-5)): dal primo login con il driver `~/.cache/nvidia` si riempie, e `02d` non la tocca più;
- il riavvio di [§3](#s3), così è in esecuzione l'ultimo kernel installato;
- il repo negativo17 ([§6](#s6)) e la chiave personale registrata ([§7](#s7)).

```bash
sudo bash scripts/10-nvidia-driver.sh && sudo reboot
```

Dopo il riavvio:

```bash
nvidia-smi
vainfo        # "VA-API NVDEC driver" e l'elenco dei profili (H.264, HEVC, AV1…)
```

**Dopo ogni aggiornamento del driver riavvia** (dnf5 lo suggerisce): modulo e librerie devono avere la stessa versione, altrimenti giochi e Steam non partono.

<details id="s10-dettagli">
<summary><b>Dettagli</b>: cosa controlla e installa lo script, cosa fa <code>nvidia-kmod-common</code>, aggiornamenti più rapidi, sospensione, modulo che non si carica, browser senza decodifica hardware</summary>
<dl><dd>

<details open>
<summary>Cosa controlla e installa lo script</summary>

> Controlla il repo, la chiave personale e che sia in esecuzione l'ultimo kernel installato (dkms porta gli header solo per quello). Segnala anche se `~/.cache/nvidia` non è ancora il subvolume `nvcache` ([§1.4](#s1-4)). Poi installa:
>
> - `dkms-nvidia`: solo il modulo open. DKMS lo compila e lo firma con la chiave personale, anche per ogni kernel futuro. Una build fallita non ferma dnf, quindi lo script verifica per ogni kernel che il modulo ci sia, sia open e firmato, e lo compila se manca.
> - `nvidia-driver`, `nvidia-settings` e `nvidia-driver-cuda` (`nvidia-smi`, CUDA, NVENC).
> - `nvidia-driver-libs.i686`: le librerie a 32 bit per Steam ([§50.0.1](#s50-0-1)), che nessun altro pacchetto installa.
> - `libva-nvidia-driver` (dal repo Fedora) e `libva-utils`: VA-API sopra NVDEC, per la decodifica hardware nei browser.

</details>

<details open>
<summary>Cosa fa da solo <code>nvidia-kmod-common</code></summary>

> Senza configurazione a mano: blacklist di `nouveau` e `nova-core` (anche sulla riga di comando del kernel), modeset attivo, moduli fuori dall'initramfs (niente `dracut -f`), `nvidia-persistenced` avviato da udev e salvataggio della memoria video in sospensione.

</details>

<details open>
<summary>Aggiornamenti più rapidi</summary>

> A ogni aggiornamento di `dkms-nvidia` DKMS ricompila il modulo per tutti i kernel con gli header installati (circa 45 secondi l'uno): serve, perché è il file che viene caricato dal disco. Per ridurre questo tempo, rimuovi i kernel che non usi più.
>
> Di default rigenera anche gli initramfs di tutti i kernel, due volte, e con molti kernel sono minuti sprecati: il driver non sta nell'initramfs. Lo script lo disattiva solo per il modulo `nvidia`, con `/etc/dkms/framework.conf.d/95-nvidia-no-dracut.conf`: gli altri moduli DKMS (es. ZFS, VMware, VirtualBox) mantengono il comportamento predefinito, e ogni kernel nuovo crea comunque il proprio initramfs.
>
> Gli aggiornamenti arrivano con `dnf`, con gli snapshot Snapper prima e dopo ([§9](#s9)).

</details>

<details open>
<summary>Sospensione</summary>

> Non c'è nulla da abilitare: le unità `nvidia-suspend`/`nvidia-resume` delle guide più vecchie non esistono più. Prima di sospendere, il modulo salva la memoria video in un file temporaneo in `/var/tmp` (subvolume `tmp`, fuori dagli snapshot): servono fino a circa 17 GB liberi. Solo sospensione in RAM, niente ibernazione ([§11.5](#s11-5)).
>
> Da provare una volta con un gioco aperto: `systemctl suspend`, poi `journalctl -b -k | grep -i nvrm` non deve mostrare errori.

</details>

<details open>
<summary><b>Problema:</b> se il modulo non si carica</summary>

> Il desktop parte comunque con `simpledrm` e il rendering software di Mesa: un solo schermo, senza accelerazione, abbastanza per riparare. Per questo `nvidia-boot-update` toglie `nomodeset` dalla riga di comando. nouveau non è un'alternativa: è in blacklist.
>
> Le cause possibili:
>
> - la build del modulo è fallita;
> - `Key was rejected by service`: la chiave personale non è registrata ([§7](#s7)), oppure è solo nel `db` con un kernel CachyOS senza patch ([§11.B](#s11-b)).
>
> Per tornare a un sistema funzionante: il kernel Fedora stock da GRUB (DKMS compila anche per lui) o lo snapshot precedente all'aggiornamento ([§9](#s9)).

</details>

<details open>
<summary><b>Problema:</b> se <code>vainfo</code> non trova il driver</summary>

> Se invece `LIBVA_DRIVER_NAME=nvidia vainfo` funziona, imposta quella variabile per la sessione.

</details>

<sub>*[ritorna ad inizio sezione](#s10-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/10-nvidia-driver.sh`](scripts/10-nvidia-driver.sh)

---

<a id="s11"></a>

## 11. Kernel Gaming: CachyOS&nbsp;[↑](#indice)

Il kernel CachyOS arriva da un COPR e affianca quello Fedora, che resta come riserva. Ci sono **due COPR**, e la scelta dipende solo da dove è registrata la chiave personale ([§7](#s7)):

| | [§11.A](#s11-a) COPR ufficiale | [§11.B](#s11-b) COPR con la patch |
|---|---|---|
| Quando | chiave registrata come **MOK**: è la situazione dopo l'installazione | chiave **solo nel `db`** ([§7.3](#s7-3)) |
| Giochi con EAC v2 ([§51](#s51)) | no | sì, avviando il kernel OGC |
| Chi lo pubblica | CachyOS | l'autore di questa guida, dagli stessi sorgenti più una patch |

**In breve: [§11.A](#s11-a), a meno che tu non voglia giocare a titoli con EAC v2 come Fortnite.** Configurazione e prestazioni sono le stesse: cambia solo la chiave usata per i moduli.

Prima servono la chiave personale registrata ([§7](#s7)) e il driver NVIDIA installato ([§10](#s10)). Lo script è lo stesso, tiene attivo un COPR alla volta e fa tutto da solo: resta da fare solo il riavvio.

<a id="s11-a"></a>

### 11.A Chiave registrata come MOK: COPR ufficiale&nbsp;[↑](#indice)

```bash
sudo bash scripts/11-cachyos-kernel.sh && sudo reboot
```

Usa il COPR [`bieszczaders/kernel-cachyos`](https://copr.fedorainfracloud.org/coprs/bieszczaders/kernel-cachyos/). Se la chiave è solo nel `db` lo script si ferma e rimanda a [§11.B](#s11-b): il kernel partirebbe, ma senza driver NVIDIA.

<details>
<summary>Perché con la MOK il driver NVIDIA funziona</summary>

> Dal luglio 2025 quel kernel ha le opzioni IMA che gli permettono di caricare moduli firmati con una MOK, quindi il driver NVIDIA DKMS funziona ([copr-linux-cachyos#46](https://github.com/CachyOS/copr-linux-cachyos/issues/46)).

</details>

<a id="s11-b"></a>

### 11.B Chiave nel db: COPR con la patch&nbsp;[↑](#indice)

Solo se hai spostato la chiave nel `db` per i giochi con EAC v2:

```bash
sudo CACHY_PLATFORM=1 bash scripts/11-cachyos-kernel.sh && sudo reboot
```

Usa il COPR personale [`davidedg/kernel-cachyos-platform-keyring`](https://copr.fedorainfracloud.org/coprs/davidedg/kernel-cachyos-platform-keyring/): il kernel CachyOS con la sola patch di Fedora che accetta le chiavi del `db`. Rilanciato senza variabile, lo script resta sul COPR già attivo.

<details id="s11-b-dettagli">
<summary><b>Dettagli</b>: perché serve la patch, cosa comporta, kernel ufficiali rimasti, quando la patch arriverà in CachyOS</summary>
<dl><dd>

<details open>
<summary>Perché serve la patch</summary>

> Il kernel mette le chiavi del `db` in un portachiavi separato (*platform keyring*), che quello di Linus e quello CachyOS non consultano per i moduli: il driver NVIDIA viene rifiutato con `Loading of module with unavailable key is rejected`. Fedora ha da anni una patch che aggiunge quel controllo.
>
> Il COPR ricompila il kernel CachyOS con quella patch, e i suoi pacchetti hanno `platform` nella versione. La richiesta di includerla è aperta: [copr-linux-cachyos#101](https://github.com/CachyOS/copr-linux-cachyos/issues/101).

</details>

<details open>
<summary>Cosa comporta</summary>

> - Il kernel accetta moduli firmati con **qualunque** chiave del `db`, comprese quelle Microsoft: è lo stesso comportamento del kernel Fedora.
> - È un COPR personale. Un'[automazione](https://github.com/davidedg/copr-linux-cachyos/tree/autobuild) controlla ogni tre ore se CachyOS ha pubblicato un kernel nuovo e lo ricompila: gli aggiornamenti arrivano qualche ora dopo quelli ufficiali. Se smettono di arrivare, guarda le [esecuzioni](https://github.com/davidedg/copr-linux-cachyos/actions).

</details>

<details open>
<summary>Kernel ufficiali rimasti</summary>

> Se arrivi da [§11.A](#s11-a), quelli già installati non hanno la patch: tolta la MOK si avviano senza driver NVIDIA. Lo script li elenca con il comando per rimuoverli. Fallo dopo aver provato il kernel nuovo.

</details>

<details open>
<summary>Quando la patch arriverà in CachyOS</summary>

> Questa procedura è provvisoria: quando la patch entrerà nel kernel CachyOS ne resterà una sola. Si torna al COPR ufficiale, anche con la chiave nel `db`; lo script andrà aggiornato, perché oggi in quel caso si ferma. A parità di versione quello con la patch risulta più recente per dnf, quindi il passaggio avviene alla versione successiva.

</details>

<sub>*[ritorna ad inizio sezione](#s11-b-dettagli)*</sub>

</dd></dl>
</details>

<a id="s11-1"></a>

### 11.1 Cosa fa lo script&nbsp;[↑](#indice)

Ogni verifica stampa `[ OK ]` o `[WARN]`, e la checklist di [§99](#s99) le ripete. Dopo il riavvio controlla:

```bash
uname -r                              # deve contenere "cachyos" (e "platform" con §11.B)
cat /sys/kernel/security/lockdown     # atteso: none [integrity] confidentiality
cat /sys/module/zswap/parameters/enabled   # atteso: N
```

<details>
<summary>I passi dello script, in ordine</summary>

> 1. Controlla dov'è registrata la chiave e se il COPR scelto è quello adatto.
> 2. Installa `sbsigntools` e converte il certificato in PEM (`/var/lib/dkms/mok.pem`): `sbsign` non legge il DER di `mok.pub`.
> 3. Installa l'hook di firma in `/etc/kernel/postinst.d/`, **prima** del kernel: così è la stessa transazione dnf a firmarlo.
> 4. Disattiva l'altro COPR, abilita quello scelto, lo limita ai pacchetti `kernel-cachyos*` ([§6](#s6)) e installa `kernel-cachyos` e `kernel-cachyos-devel-matched`.
> 5. Verifica la firma di ogni kernel CachyOS e attiva il booleano SELinux `domain_kernel_load_modules`, richiesto dal kernel CachyOS.
> 6. Verifica il modulo NVIDIA per ogni kernel CachyOS (compilato, open, firmato) e lo compila se manca.
> 7. Rende predefinito l'ultimo kernel CachyOS, anche dopo gli aggiornamenti futuri ([§11.4](#s11-4)).
> 8. Aggiunge `lockdown=integrity` e `zswap.enabled=0` alla riga di comando di tutti i kernel, presenti e futuri ([§11.5](#s11-5), [§11.6](#s11-6)).

</details>

<a id="s11-2"></a>

### 11.2 Firma del kernel&nbsp;[↑](#indice)

Il kernel CachyOS dei COPR **non è firmato**: con Secure Boot attivo shim lo rifiuta (`bad shim signature`). Lo script lo firma con la chiave personale e installa un hook, [`configs/kernel/00-sign-kernel.sh`](configs/kernel/00-sign-kernel.sh), che firma anche ogni aggiornamento.

`dnf` **ignora** gli errori dell'hook: una firma fallita non blocca l'aggiornamento. Dopo un aggiornamento del kernel CachyOS controlla l'esito:

```bash
journalctl -t sign-kernel-mok
sudo sbverify --cert /var/lib/dkms/mok.pem /boot/vmlinuz-<versione>    # atteso: Signature verification OK
```

<details>
<summary>Come lavora l'hook</summary>

> - A ogni installazione o aggiornamento di un kernel, `kernel-install` (tramite `95-kernel-hooks.install`) lancia gli script in `/etc/kernel/postinst.d/` con versione e percorso di `/boot/vmlinuz-<versione>`, dopo che l'immagine è stata copiata in `/boot`.
> - Firma **solo i kernel senza alcuna firma**. I kernel Fedora (firmati dalla CA Fedora) non vengono toccati: il fallback stock resta identico al pacchetto, e un errore dell'hook non può rompere entrambi i kernel.
> - Firma su un file temporaneo, lo sostituisce all'originale solo se non è vuoto, poi riverifica. È idempotente: rilanciarlo su un kernel già firmato non fa nulla.

</details>

<details>
<summary><b>Problema:</b> se un kernel è rimasto senza firma</summary>

> Si firma a mano con `sudo /etc/kernel/postinst.d/00-sign-kernel.sh <versione> /boot/vmlinuz-<versione>`.

</details>

<a id="s11-3"></a>

### 11.3 Modulo NVIDIA&nbsp;[↑](#indice)

DKMS lo compila e lo firma per ogni kernel CachyOS: non c'è nulla da fare.

<details>
<summary>Header e compilatore</summary>

> Gli header arrivano da `kernel-cachyos-devel-matched`. Il plugin DKMS può girare prima che siano installati nella stessa transazione, quindi lo script verifica il modulo per ogni kernel CachyOS e lo compila se manca.
>
> Il COPR compila con GCC e senza LTO (`CONFIG_CC_IS_GCC=y`, `CONFIG_LTO_NONE=y`), lo stesso compilatore che usa DKMS: lo script avvisa se un giorno passasse a clang (`grep CC_IS_CLANG /usr/src/kernels/*cachyos*/.config`).

</details>

<a id="s11-4"></a>

### 11.4 Kernel predefinito e di riserva&nbsp;[↑](#indice)

Il predefinito è sempre l'ultimo kernel CachyOS, anche dopo gli aggiornamenti: `sudo grubby --default-kernel`.

> [!WARNING]
> **Non rimuovere il kernel Fedora stock**: è la riserva. Se un kernel CachyOS non parte, per esempio per una firma mancante ([§11.2](#s11-2)) o un modulo NVIDIA non compilato, al riavvio scegli dal menu GRUB il kernel stock o uno snapshot ([§9](#s9)).

<details>
<summary>Come viene scelto il predefinito</summary>

> Fedora rende predefinito il kernel aggiornato più di recente da dnf: con due famiglie di kernel installate, dopo un aggiornamento del kernel stock partirebbe quello. Lo script applica la soluzione indicata nel [README del COPR](https://github.com/CachyOS/copr-linux-cachyos#default-kernel): un'azione DNF5 (`/etc/dnf/libdnf5-plugins/actions.d/cachy-default.actions`) che, dopo ogni transazione su pacchetti `kernel*`, rende predefinito l'ultimo kernel CachyOS. Con [§11.B](#s11-b) conta solo l'ultimo kernel con la patch.
>
> Lo imposta anche subito, quindi non serve un primo avvio di prova.

</details>

<a id="s11-5"></a>

### 11.5 Lockdown&nbsp;[↑](#indice)

Il lockdown impedisce anche a root di modificare il kernel in esecuzione: niente `/dev/mem`, scritture nei registri MSR della CPU, `kexec` di kernel non firmati, ibernazione. Il kernel Fedora lo attiva da solo con Secure Boot, sul CachyOS lo attiva lo script. Quindi, su entrambi i kernel:

- **niente ibernazione** (`cat /sys/power/state` non elenca `disk`); la sospensione in RAM non è toccata;
- non funzionano gli strumenti che scrivono nei registri MSR (undervolting e simili).

<details>
<summary>Come lo attiva lo script, e i suoi limiti</summary>

> Il kernel Fedora entra da solo nel livello `integrity` quando Secure Boot è attivo, grazie a una patch di Fedora (`CONFIG_LOCK_DOWN_IN_EFI_SECURE_BOOT`). Il kernel CachyOS non ha quella patch e partirebbe in `none`: impone comunque le firme dei moduli (`cat /sys/module/module/parameters/sig_enforce` → `Y`, per `CONFIG_IMA_ARCH_POLICY`), ma lascia aperto il resto.
>
> Lo script lo allinea con il parametro `lockdown=integrity`, applicato con `grubby --update-kernel=ALL`: vale per le voci esistenti e per i kernel futuri (`/etc/kernel/cmdline`), e sul kernel Fedora non cambia nulla. Il modulo NVIDIA firmato con la chiave personale si carica anche in lockdown.
>
> **È più debole della patch di Fedora.** Il parametro sta nella configurazione di GRUB, che non è firmata: chi è già root può toglierlo e riavviare, e dal menu di GRUB si può modificare la riga. Protegge il kernel in esecuzione, non l'avvio.

</details>

<details>
<summary>Come toglierlo</summary>

> `sudo grubby --update-kernel=ALL --remove-args="lockdown=integrity"` e riavvio.

</details>

<a id="s11-6"></a>

### 11.6 zswap&nbsp;[↑](#indice)

Lo script spegne zswap, che il kernel CachyOS accende di default: con zram comprimerebbe le stesse pagine due volte.

<details>
<summary>Differenza tra zram e zswap</summary>

> Lo swap di Fedora è zram: un dispositivo di swap compresso che sta in RAM (`swapon --show` → `/dev/zram0`). zswap è un'altra cosa: una cache compressa che si mette davanti a qualunque swap, zram compreso. Il kernel Fedora lo tiene spento, il CachyOS lo accende di default (`CONFIG_ZSWAP_DEFAULT_ON=y`): le pagine verrebbero compresse prima da zswap e poi di nuovo da zram.
>
> Lo script lo spegne con `zswap.enabled=0`, nella stessa chiamata a `grubby` del lockdown, così i due kernel si comportano allo stesso modo. Con 64 GB di RAM lo swap resta quasi sempre vuoto: è una questione di coerenza più che di prestazioni.

</details>

Script: [`scripts/11-cachyos-kernel.sh`](scripts/11-cachyos-kernel.sh)

---

<a id="s12"></a>

## 12. Monitor: Profilo Colore ICC, HDR, VRR&nbsp;[↑](#indice)

<a id="s12-1"></a>

### 12.1 Profilo ICC e gaming fullscreen&nbsp;[↑](#indice)

Il profilo ICC del monitor si imposta in System Settings → Display → Color Profile e sul desktop funziona normalmente. Nei **giochi fullscreen** può costare prestazioni: Plasma 6.7 o successivo riduce molto il problema, su driver e hardware compatibili. Controlla con `plasmashell --version` e, se serve, aggiorna.

<details>
<summary>Perché conta la versione di Plasma</summary>

> Storicamente KWin, con un profilo ICC attivo, disattivava il "direct scanout" (il gioco salta il compositor, per la minima latenza): un compromesso prestazionale reale. Da Plasma 6.7/6.8 in poi KWin può delegare la trasformazione colore alla LUT hardware della GPU, su driver e hardware compatibili, e il problema si riduce molto. È il miglior compromesso tra ICC, HDR e prestazioni insieme.

</details>

<a id="s12-2"></a>

### 12.2 HDR&nbsp;[↑](#indice)

Si attiva in System Settings → Display & Monitor (dalla 6.2 in poi). Richiede un driver NVIDIA con explicit sync: le versioni correnti per Blackwell lo hanno. Per l'HDR nei giochi vedi [§50.6](#s50-6).

<a id="s12-3"></a>

### 12.3 VRR / FreeSync 240Hz&nbsp;[↑](#indice)

System Settings → Display & Monitor → Display Configuration → **Adaptive Sync: Automatic**. Applica il VRR solo alle finestre fullscreen opache: è l'impostazione consigliata per il gaming (il default di Plasma è "Never").

<details>
<summary><b>Problema:</b> se con più monitor l'immagine sfarfalla</summary>

> Con più monitor sono segnalati occasionali flicker: prova a lasciare il VRR attivo solo sul monitor principale.

</details>

---

<a id="s13"></a>

## 13. Periferiche&nbsp;[↑](#indice)

Uno script per periferica, `13-devices--<nome>.sh`: sono indipendenti, si lanciano in qualsiasi ordine e solo per le periferiche che servono. Tutti insieme:

```bash
for s in scripts/13-devices--*.sh; do sudo bash "$s"; done
```

| § | Periferica | Tool | Script |
|---|---|---|---|
| [13.1](#s13-1) | Tastiera Corsair K95 RGB Platinum | ckb-next-ddg | [`13-devices--ckbnextddg.sh`](scripts/13-devices--ckbnextddg.sh) |
| [13.2](#s13-2) | Corsair: AIO, pompa, ventole, LED | OpenLinkHub | [`13-devices--openlinkhub.sh`](scripts/13-devices--openlinkhub.sh) |
| [13.3](#s13-3) | Mouse MX Master 3S e webcam C920 | OpenLogi | [`13-devices--openlogi.sh`](scripts/13-devices--openlogi.sh) |
| [13.4](#s13-4) | Cuffie Arctis Nova Pro Wireless | Arctis Sound Manager | [`13-devices--arctissoundmanager.sh`](scripts/13-devices--arctissoundmanager.sh) |
| [13.5](#s13-5) | Controller Xbox (cablato) | driver kernel `xpad` | nessuno: è già nel sistema |
| [13.6](#s13-6) | Stampante/Scanner HP OfficeJet 6500A | HPLIP | [`13-devices--hplip.sh`](scripts/13-devices--hplip.sh) |
| [13.7](#s13-7) | UPS CyberPower | NUT | [`13-devices--nut.sh`](scripts/13-devices--nut.sh) |

<a id="s13-1"></a>

### 13.1 Tastiera Corsair K95 RGB Platinum — ckb-next-ddg&nbsp;[↑](#indice)

```bash
sudo bash scripts/13-devices--ckbnextddg.sh
```

[ckb-next-ddg](https://github.com/davidedg/ckb-next-ddg) è un fork personale di ckb-next, dal COPR `davidedg/ckb-next-ddg` (limitato ai pacchetti `ckb-next-ddg*`, [§6](#s6)). Sostituisce il `ckb-next` di Fedora (`Conflicts`/`Provides: ckb-next`): se è installato, lo script fa lo scambio con `dnf swap`.

Lo script chiede se attivare i profili on-board, una funzione **sperimentale**: nel dubbio rispondi no.

<details>
<summary>Profili on-board (sperimentale)</summary>

> Rispondendo sì, lo script crea il drop-in `/etc/systemd/system/ckb-next-daemon.service.d/90-experimental.conf`, che avvia il demone con `--enable-experimental` ([README del fork](https://github.com/davidedg/ckb-next-ddg#k95-rgb-platinum-on-board-profiles-experimental)). I rischi li elenca lo script prima di chiedere: scrive nella memoria flash della tastiera.
>
> Rilanciando lo script e rispondendo no, il drop-in viene tolto. Senza domanda: `sudo CKB_EXPERIMENTAL=yes bash scripts/13-devices--ckbnextddg.sh` (oppure `no`).

</details>

<a id="s13-2"></a>

### 13.2 Corsair: AIO, pompa, ventole, LED — OpenLinkHub&nbsp;[↑](#indice)

```bash
sudo bash scripts/13-devices--openlinkhub.sh
```

Installa OpenLinkHub dal COPR `jurkovic-nikola/OpenLinkHub`, limitato al pacchetto `OpenLinkHub` ([§6](#s6)), e ne avvia il servizio. La dashboard è su `http://localhost:27003`.

**Poi disattiva le periferiche gestite da ckb-next-ddg.** OpenLinkHub prende il controllo di ogni dispositivo Corsair che riconosce, K95 RGB Platinum compresa, e due programmi sulla stessa periferica si disturbano:

1. nella dashboard apri *Settings → Supported Devices* e cerca il modello (`K95`);
2. spegni *Enabled* sulla riga giusta (K95 PLATINUM, ID `6957` = `0x1B2D`) e premi *Save*;
3. riavvia il servizio:

   ```bash
   sudo systemctl restart OpenLinkHub
   ```

A fine installazione lo script lo ricorda ed elenca i dispositivi Corsair collegati, con l'ID prodotto in decimale ed esadecimale come nella dashboard.

<details>
<summary>Se il COPR non ha ancora build per la tua Fedora</summary>

> Lo script lo rileva e usa le build della release precedente (`dnf copr enable jurkovic-nikola/OpenLinkHub fedora-44-x86_64`). Rilanciandolo quando arrivano quelle giuste, il repo torna da solo alla release corrente.

</details>

<a id="s13-3"></a>

### 13.3 Mouse MX Master 3S e webcam C920 — OpenLogi&nbsp;[↑](#indice)

```bash
sudo bash scripts/13-devices--openlogi.sh
```

[OpenLogi](https://github.com/AprilNEA/OpenLogi) gestisce il mouse (HID++) e la webcam (UVC). Non c'è un repo: **per aggiornare si rilancia lo script**. Il progetto è in sviluppo attivo: leggi il changelog prima di aggiornare.

<details>
<summary>Da dove arriva e come viene verificato</summary>

> Lo script scarica l'ultima release dall'URL ufficiale `https://openlogi.org/download/linux-rpm`, che reindirizza alla release GitHub. L'RPM non ha firma RPM: lo script verifica la **firma minisign** della release con la chiave pubblica di OpenLogi, fissata nello script, e rifiuta un file alterato.
>
> Abilita poi l'agente `openlogi-agent` per tutti gli utenti (`systemctl --global`).

</details>

<a id="s13-4"></a>

### 13.4 Cuffie Arctis Nova Pro Wireless — Arctis Sound Manager&nbsp;[↑](#indice)

```bash
sudo bash scripts/13-devices--arctissoundmanager.sh
asm-setup     # da utente normale: configura PipeWire per il tuo utente
```

Interfaccia PipeWire in stile SteelSeries Sonar: equalizzatore, mixer a 4 canali, livello della batteria. Arriva dal COPR `loteran/arctis-sound-manager`.

<details>
<summary>Il secondo COPR, aggiunto dal pacchetto</summary>

> Durante l'installazione il pacchetto aggiunge da sé un altro COPR, `lkiesow/noise-suppression-for-voice` (file `/etc/yum.repos.d/_asm-noise-suppression-for-voice.repo`), e installa in background il plugin LADSPA per la soppressione del rumore del microfono (ClearCast). Lo script limita entrambi i COPR ai rispettivi pacchetti ([§6](#s6)).

</details>

<a id="s13-5"></a>

### 13.5 Controller Xbox (cablato)&nbsp;[↑](#indice)

Nessuno script: non c'è nulla da installare. Il controller funziona collegandolo, e Steam Input lo gestisce nativamente. Verifica: `modinfo -F filename xpad`.

Il driver `xpad` sta in `kernel-modules-extra`, che Fedora 45 KDE installa di default e aggiorna insieme a ogni kernel; nel kernel CachyOS ([§11](#s11)) è in `kernel-cachyos-modules`.

<a id="s13-6"></a>

### 13.6 Stampante/Scanner HP OfficeJet 6500A&nbsp;[↑](#indice)

```bash
sudo bash scripts/13-devices--hplip.sh
hp-setup -i   # da utente normale, interattivo: rileva il dispositivo, configura CUPS, scarica il plugin proprietario HP
```

`hp-setup` scarica il **plugin proprietario** di HP, non incluso in `hplip` per licenza: senza, lo scanner non funziona. Per la scansione lo script installa **Skanlite** (nativo KDE/KSane).

<details>
<summary><b>Problema:</b> se la scansione non vede l'alimentatore dei documenti (ADF)</summary>

> La community lo segnala su alcune unità 6500A: l'ADF funziona per la copia ma non per la scansione. In quel caso usa il piano dello scanner, che è affidabile.

</details>

<a id="s13-7"></a>

### 13.7 UPS CyberPower (NUT)&nbsp;[↑](#indice)

Si usa **NUT**, dai repo Fedora, invece del tool proprietario CyberPower (`PowerPanel Personal`): non installarli entrambi. Collega l'UPS con il cavo USB, poi:

```bash
sudo bash scripts/13-devices--nut.sh
```

Il PC controlla l'UPS e si spegne da solo quando la batteria sta per finire. Verifica:

```bash
upsc cyberpower@localhost ups.status   # OL = rete, OB = batteria, LB = batteria scarica
upsc -c cyberpower@localhost           # client collegati: deve comparire upsmon (127.0.0.1 o ::1)
```

Perché il PC si riaccenda da solo al ritorno della corrente, nel BIOS imposta "Restore on AC Power Loss" su *Power On*.

> [!WARNING]
> `sudo upsmon -c fsd`, la prova di spegnimento, **spegne subito il sistema** e poi toglie corrente a tutto ciò che è collegato all'UPS. Non lanciarla in una VM con l'UPS passato in USB: anche il PC host resterebbe senza corrente, senza uno shutdown pulito.

<details id="s13-7-dettagli">
<summary><b>Dettagli</b>: perché NUT, cosa configura lo script, soglie e ritardi, prova di mancanza rete, prova di spegnimento</summary>
<dl><dd>

<details open>
<summary>Perché NUT</summary>

> Supporta i CyberPower con il driver `usbhid-ups`, si integra con systemd ed è pacchettizzato da Fedora.

</details>

<details open>
<summary>Cosa configura lo script</summary>

> NUT lavora in modalità **standalone**: l'UPS è collegato a questa macchina, che lo controlla e si spegne da sola. Lo script aggiunge righe ai file del pacchetto in `/etc/ups/`, senza sostituirli:
>
> - `ups.conf`: la sezione `[cyberpower]` presa dall'autodetect USB di `nut-scanner -U`, con driver e ID del dispositivo. Se non trova nessun UPS si ferma; se ne trova più di uno elenca le sezioni da scegliere a mano. Il nome si cambia con `sudo UPS_NAME=nome bash scripts/13-devices--nut.sh`.
> - `nut.conf`: `MODE=standalone` (il default `none` non avvia nulla).
> - `upsd.users`: l'utente `monuser` con password casuale, usato da upsmon.
> - `upsmon.conf`: la sola riga `MONITOR cyberpower@localhost … primary`. Il resto del file resta quello del pacchetto, compreso `POWERDOWNFLAG`, che a fine shutdown dice all'UPS di togliere l'alimentazione.
>
> Poi abilita i servizi, che le preset di Fedora lasciano disabilitati (`nut-driver-enumerator` crea un `nut-driver@cyberpower` per ogni sezione di `ups.conf`, più `nut-server` e `nut-monitor`), e controlla che l'UPS risponda e che upsmon sia collegato. Si può rilanciare: i passi già fatti vengono saltati.

</details>

<details open>
<summary>Soglie e ritardi</summary>

> ```bash
> upsc cyberpower@localhost | grep -E 'battery\.(charge|runtime)|\.low|ups\.(status|load)|ups\.delay'
> ```
>
> - `battery.charge.low` / `battery.runtime.low` (sul CP1500EPFCLCD 10% e 300 s): sotto una delle due l'UPS segnala `LB` e upsmon avvia lo spegnimento.
> - `ups.delay.shutdown` (60 s): dopo lo spegnimento del PC, l'UPS aspetta questo tempo prima di togliere corrente alle prese.
> - `ups.delay.start` (120 s): l'attesa prima di ridarla quando torna la rete.

</details>

<details open>
<summary>Prova di mancanza rete (sicura: non spegne nulla)</summary>

> In un terminale lascia aperto `journalctl -f -u nut-monitor -u nut-driver@cyberpower`, poi stacca l'UPS dalla presa a muro per 30–60 secondi e ricollegalo.
>
> - Staccando, lo stato diventa `OB DISCHRG` e nel journal compare `UPS cyberpower@localhost on battery`, più un messaggio `wall` nei terminali aperti.
> - Ricollegando torna `OL`, con `on line power`.

</details>

<details open>
<summary>Prova di spegnimento (solo sulla macchina reale)</summary>

> `sudo upsmon -c fsd` simula la batteria scarica. Dopo uno shutdown pulito l'UPS toglie corrente alle prese per circa `ups.delay.shutdown` e la ridà quando c'è la rete: per un attimo si spegne tutto ciò che è collegato all'UPS.

</details>

<sub>*[ritorna ad inizio sezione](#s13-7-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/13-devices--*.sh`](scripts/) (uno per periferica, vedi tabella)

---

<a id="s14"></a>

## 14. Virtualizzazione&nbsp;[↑](#indice)

**virt-manager + QEMU/KVM**, il sostituto di VMware Workstation più vicino per funzionalità: nativo, integrazione SELinux via `svirt`, snapshot qcow2, cartelle condivise via virtiofs, accelerazione 3D via VirtIO-GPU, passthrough GPU opzionale.

```bash
sudo bash scripts/14-virtualization.sh
```

Lo script aggiunge il tuo utente al gruppo `libvirt`: **esci e rientra** perché abbia effetto.

**Non abilitare `libvirtd`**: entrerebbe in conflitto con i demoni che Fedora usa al suo posto.

<details>
<summary>I demoni libvirt modulari</summary>

> Lo script installa il gruppo `@virtualization` e abilita i socket dei demoni modulari, che partono quando servono: `virtqemud` per le VM, `virtnetworkd` per le reti, `virtstoraged` per i dischi, `virtproxyd` per i client. Il socket di `libvirtd` (`/run/libvirt/libvirt-sock`) è lo stesso di `virtproxyd`: per questo i due insiemi di demoni non convivono.

</details>

<details>
<summary>Dove stanno i dischi delle VM</summary>

> In `/var/lib/libvirt/images`, già un subvolume Btrfs separato ed escluso dagli snapshot di sistema ([§1.3](#s1-3)). Se servono, vanno salvati a parte ([§15](#s15)).

</details>

Script: [`scripts/14-virtualization.sh`](scripts/14-virtualization.sh)

---

<a id="s15"></a>

## 15. Backup&nbsp;[↑](#indice)

Uno script per strumento, `15-backup--<nome>.sh`: sono indipendenti, si lanciano in qualsiasi ordine e solo per gli strumenti che servono. Tutti insieme:

```bash
for s in scripts/15-backup--*.sh; do sudo bash "$s"; done
```

| § | Strumento | Uso | Script |
|---|---|---|---|
| [15.1](#s15-1) | Veeam Agent for Linux (variante `nosnap`) | Backup immagine, `nosnap` perché Veeam non supporta nativamente gli snapshot Btrfs | [`15-backup--veeam.sh`](scripts/15-backup--veeam.sh) |
| [15.2](#s15-2) | restic / Backrest | Backup incrementale cifrato, granulare, con interfaccia web (Backrest) | [`15-backup--restic.sh`](scripts/15-backup--restic.sh) |
| [15.3](#s15-3) | MEGA / OneDrive / GDrive / Dropbox | Sync dei soli file più importanti (documenti, non l'intero sistema) | nessuno: istruzioni sotto |

**Da escludere in ogni job di backup:**

- i subvolumi della home ([§1.4](#s1-4)): `~/Games`, `~/.local/share/Steam/steamapps`, `~/.cache/nvidia`, `~/AppImages` e ogni altra voce di `configs/btrfs/home-subvolumes.conf`. Gli script stampano l'elenco completo, di tutti gli utenti;
- le cache dei Flatpak, `~/.var/app/*/cache`: contengono le cache shader dei launcher (Heroic, Bottles, Faugus), che si ricreano da sole;
- `/var/swap`, se hai creato lo swap su disco ([§2.4](#s2-4)).

> [!WARNING]
> `/var/lib/dkms/mok.key` (chiave personale, [§7](#s7)) apre la catena Secure Boot. Escludila dai backup non cifrati, oppure usa solo destinazioni cifrate (restic lo è sempre).

<details>
<summary>Perché vanno esclusi a mano</summary>

> Veeam e restic lavorano per percorso e non rispettano da soli i confini dei subvolumi Btrfs, come invece fa Snapper. L'elenco stampato dagli script viene dalle righe di `/etc/fstab` che montano `users/<utente>/<nome>`.

</details>

<a id="s15-1"></a>

### 15.1 Veeam Agent for Linux (nosnap)&nbsp;[↑](#indice)

```bash
sudo bash scripts/15-backup--veeam.sh
sudo veeam    # primo avvio: accetta la EULA e crea il job, con le esclusioni indicate sopra
```

<details>
<summary>Repository, chiave e variante <code>nosnap</code></summary>

> - **Repository**: Veeam non ne ha uno per Fedora. Lo script usa quello ufficiale per RHEL 10 (`agent-13`), lo stesso che configurerebbe il pacchetto `veeam-release-el10`. Per passare a una nuova versione maggiore (Veeam Agent 14) va aggiornato l'URL nello script.
> - **Chiave**: importata solo se l'impronta coincide con quella fissata nello script. Il `.repo` punta alla copia locale, quindi un'eventuale chiave nuova non viene importata in automatico durante gli aggiornamenti.
> - **`veeam-nosnap`** non usa il modulo kernel `blksnap`: niente DKMS né firma MOK. Il servizio `veeamservice` resta attivo.

</details>

<a id="s15-2"></a>

### 15.2 restic e Backrest&nbsp;[↑](#indice)

```bash
sudo bash scripts/15-backup--restic.sh
```

restic arriva dai repo Fedora. Backrest, l'interfaccia web di restic, per ora va installato a mano dalla pagina ufficiale del progetto.

<a id="s15-3"></a>

### 15.3 Sync cloud&nbsp;[↑](#indice)

Nessuno script: per questi client non c'è un repo da installare in modo verificato.

- **OneDrive** non ha un client ufficiale per Linux: usa il client open source [`abraunegg/onedrive`](https://github.com/abraunegg/onedrive) (disponibile via COPR; verifica nella sua documentazione quello corrente per Fedora).
- **Google Drive** non ha un client ufficiale per Linux: `rclone` o GNOME Online Accounts sono le opzioni più pragmatiche.
- **Dropbox** ha un repo RPM ufficiale: segui le istruzioni aggiornate su [dropbox.com/install-linux](https://www.dropbox.com/install-linux) (l'URL del repo può cambiare).
- **MEGA** (`megasync`) non viene da RPM Fusion ([§6](#s6)): usa il pacchetto ufficiale per Fedora da [mega.io/desktop](https://mega.io/desktop), che aggiunge il repo `mega.nz/linux/repo/Fedora_45/`.

Script: [`scripts/15-backup--*.sh`](scripts/) (uno per strumento, vedi tabella)

---

<a id="s16"></a>

## 16. Applicativi di Produttività&nbsp;[↑](#indice)

Uno script per programma, `16-apps--<nome>.sh`: sono indipendenti e si lanciano solo per i programmi che servono. Prima vanno i prerequisiti ([§16.0](#s16-0): Flathub e font), che nel ciclo "tutti insieme" partono già per primi:

```bash
for s in scripts/16-apps--*.sh; do sudo bash "$s"; done
```

| § | Programma | Metodo | Script |
|---|---|---|---|
| [16.0.1](#s16-0-1) | Flathub | Remote Flatpak di sistema | [`16-apps--0-1-flathub.sh`](scripts/16-apps--0-1-flathub.sh) |
| [16.0.2](#s16-0-2) | Font: Carlito, Caladea, core fonts Microsoft | Pacchetti Fedora + RPM costruiti in locale | [`16-apps--0-2-fonts.sh`](scripts/16-apps--0-2-fonts.sh) |
| [16.1](#s16-1) | OnlyOffice | Flatpak | [`16-apps--onlyoffice.sh`](scripts/16-apps--onlyoffice.sh) |
| [16.2](#s16-2) | Visual Studio Code | Repo ufficiale Microsoft | [`16-apps--vscode.sh`](scripts/16-apps--vscode.sh) |
| [16.3](#s16-3) | Ferdium (Discord/WhatsApp/Telegram) | Flatpak | [`16-apps--ferdium.sh`](scripts/16-apps--ferdium.sh) |
| [16.4](#s16-4) | TeamSpeak | Archivio autonomo da teamspeak.com | nessuno: istruzioni sotto |
| [16.5](#s16-5) | Code Caged (VS Code in sandbox) | Flatpak dal remote del progetto | [`16-apps--codecaged.sh`](scripts/16-apps--codecaged.sh) |
| [16.6](#s16-6) | Discord | Flatpak | [`16-apps--discord.sh`](scripts/16-apps--discord.sh) |
| [16.7](#s16-7) | Flatseal (permessi dei Flatpak) | Flatpak | [`16-apps--flatseal.sh`](scripts/16-apps--flatseal.sh) |
| [16.8](#s16-8) | Warehouse (gestione dei Flatpak) | Flatpak | [`16-apps--warehouse.sh`](scripts/16-apps--warehouse.sh) |
| [16.9](#s16-9) | Gear Lever (gestione degli AppImage) | Flatpak + `fuse-libs` Fedora | [`16-apps--gearlever.sh`](scripts/16-apps--gearlever.sh) |

Yakuake, Kate e KeePassXC sono nel software di base ([§5](#s5)).

<a id="s16-0"></a>

### 16.0 Prerequisiti&nbsp;[↑](#indice)

<a id="s16-0-1"></a>

#### 16.0.1 Flathub&nbsp;[↑](#indice)

```bash
sudo bash scripts/16-apps--0-1-flathub.sh
```

Attiva [Flathub](https://flathub.org), da cui arrivano le app Flatpak di questa guida. Serve per averlo subito anche in Discover: gli script che installano Flatpak lo attivano comunque da soli.

<details>
<summary>Perché Flathub è spento, e perché <code>remote-add</code> non basta</summary>

> Fedora preinstalla il remote `flathub`, ma **spento** (pacchetto `fedora-flathub-remote`), e `fedora-third-party disable` della [§6](#s6) lo lascia così. Il classico `flatpak remote-add --if-not-exists flathub …` trova il remote già presente, non lo riaccende, e l'installazione fallisce con `Can't fetch summary from disabled remote 'flathub'`. Lo script aggiunge il remote se manca e lo abilita (`flatpak remote-modify --enable flathub`).
>
> Rilanciare lo script della [§6](#s6) non spegne di nuovo Flathub.

</details>

<a id="s16-0-2"></a>

#### 16.0.2 Font&nbsp;[↑](#indice)

```bash
sudo bash scripts/16-apps--0-2-fonts.sh
```

Installa i font che servono a mantenere l'impaginazione dei documenti Office:

- **Carlito e Caladea**, compatibili con Calibri e Cambria;
- i **"core fonts" Microsoft** (Arial, Times New Roman, Courier New, Verdana, Georgia, Trebuchet, Comic Sans, Impact, Andale Mono, Webdings), costruiti in locale.

Per saltare i font Microsoft: `sudo MS_FONTS=no bash scripts/16-apps--0-2-fonts.sh`.

<details id="s16-0-2-dettagli">
<summary><b>Dettagli</b>: perché si costruiscono in locale, i passi dello script, provenienza e controlli, Calibri e Cambria, rimozione</summary>
<dl><dd>

<details open>
<summary>Perché si costruiscono in locale</summary>

> I core fonts non si possono ridistribuire, quindi nessun repository li pubblica già pronti. RPM Fusion offre `lpf-mscore-fonts`, una ricetta che li costruisce sul PC: lo script fa lo stesso **senza abilitare RPM Fusion** ([§6](#s6)).

</details>

<details open>
<summary>I passi dello script</summary>

> 1. Scarica il solo `lpf-mscore-fonts` dal repo RPM Fusion nonfree, con un repo temporaneo valido solo per quel `dnf download`.
> 2. Ne verifica la firma con la chiave RPM Fusion presa dal pacchetto Fedora `distribution-gpg-keys`, usando un portachiavi temporaneo: la chiave non entra nel portachiavi di sistema.
> 3. Ne estrae lo spec `ms-core-fonts` e le configurazioni fontconfig, poi scarica i font originali da SourceForge e ne verifica gli SHA-256.
> 4. Costruisce con `rpmbuild`, da utente normale, 12 veri RPM `ms-core-*-fonts` e li installa. `lpf` e `lpf-mscore-fonts` non vengono installati.
> 5. Alla fine, anche se si è fermato con un errore, rimuove gli strumenti di costruzione che ha installato lui (`rpm-build`, `cabextract`, `cpio`, `distribution-gpg-keys`, `fonts-rpm-macros`), non quelli già presenti. Se anche uno solo è richiesto nel frattempo da un altro pacchetto (lutris richiede `cabextract`), li lascia tutti installati. Le dipendenze dei font (`fontconfig`, `xorg-x11-font-utils`) le porta dnf e restano.

</details>

<details open>
<summary>Provenienza e controlli</summary>

> - Gli SHA-256 dei font sono fissati nello script. I 7 file corefonts coincidono con il PKGBUILD AUR `ttf-ms-fonts`; `EUupdate.EXE`, che porta Arial, Times, Trebuchet e Verdana aggiornati, con l'MD5 pubblicato da SourceForge.
> - I file `.exe` non vengono eseguiti: sono archivi da cui `cabextract` estrae i font.
> - dnf5 avvisa `skipped OpenPGP checks` perché i pacchetti costruiti in locale non sono firmati: l'integrità è garantita dai controlli dei passi 2 e 3.
> - Lo spec di RPM Fusion usa ancora le macro font obsolete (`%_font_pkg`): gli avvisi di `rpmbuild` finiscono in un log, mostrato solo se la costruzione fallisce. Fallirà quando Fedora toglierà quelle macro.

</details>

<details open>
<summary>Calibri e Cambria</summary>

> I font "ClearType" di Office non fanno parte dei core fonts. Lo script installa `google-carlito-fonts` e `google-crosextra-caladea-fonts`, metricamente compatibili: `fc-match Calibri` → Carlito. I documenti mantengono quindi la stessa impaginazione.

</details>

<details open>
<summary>Dove finiscono e come si rimuovono</summary>

> I font Microsoft vanno in `/usr/share/fonts/ms-core`, visibili anche alle app Flatpak come OnlyOffice. Sono RPM normali: si rimuovono con `sudo dnf remove 'ms-core-*'`.

</details>

<sub>*[ritorna ad inizio sezione](#s16-0-2-dettagli)*</sub>

</dd></dl>
</details>

<a id="s16-1"></a>

### 16.1 OnlyOffice&nbsp;[↑](#indice)

```bash
sudo bash scripts/16-apps--onlyoffice.sh
```

OnlyOffice Desktop Editors, Flatpak da Flathub (`org.onlyoffice.desktopeditors`). Usa i font di sistema: con quelli della [§16.0.2](#s16-0-2) i documenti Office mantengono l'impaginazione originale.

<a id="s16-2"></a>

### 16.2 Visual Studio Code&nbsp;[↑](#indice)

```bash
sudo bash scripts/16-apps--vscode.sh
```

Pacchetto `code` dal repo ufficiale Microsoft: si aggiorna con `dnf`, insieme al sistema. È nativo e non Flatpak perché la sandbox ostacolerebbe terminale integrato, toolchain e debugger; per Remote-SSH c'è in più la versione in sandbox della [§16.5](#s16-5).

<details>
<summary>Come viene verificata la chiave</summary>

> Lo script importa la chiave Microsoft solo se l'impronta coincide con quella fissata nello script, poi scrive `/etc/yum.repos.d/vscode.repo` con `gpgcheck=1` legato a quella chiave.

</details>

<a id="s16-3"></a>

### 16.3 Ferdium&nbsp;[↑](#indice)

```bash
sudo bash scripts/16-apps--ferdium.sh
```

Flatpak da Flathub (`org.ferdium.Ferdium`): raccoglie Discord, WhatsApp, Telegram e altri servizi di messaggistica in un'unica finestra.

<a id="s16-4"></a>

### 16.4 TeamSpeak&nbsp;[↑](#indice)

Nessuno script: il client non ha un repository. Si scarica l'archivio da [teamspeak.com/en/downloads](https://teamspeak.com/en/downloads/) e si estrae in una cartella della home: non richiede installazione via package manager.

<a id="s16-5"></a>

### 16.5 Code Caged&nbsp;[↑](#indice)

```bash
sudo bash scripts/16-apps--codecaged.sh
```

[Code Caged](https://github.com/davidedg/codecaged) è il VS Code ufficiale Microsoft in un Flatpak con permessi minimi (`io.github.davidedg.CodeCaged`). Usalo per le **macchine remote** (Remote-SSH), e quello nativo della [§16.2](#s16-2) per lo sviluppo locale: convivono, con dati separati.

Lo script gli affida anche i link `vscode://` (accesso a GitHub, "Open in VS Code"). Per lasciarli al VS Code nativo: `sudo CODECAGED_URL_HANDLER=no bash scripts/16-apps--codecaged.sh`.

<details id="s16-5-dettagli">
<summary><b>Dettagli</b>: a cosa serve la sandbox, da dove arriva, link <code>vscode://</code>, cose da sapere</summary>
<dl><dd>

<details open>
<summary>A cosa serve la sandbox</summary>

> I permessi sono fissi: rete, Wayland e GPU, nient'altro. Niente home, X11, audio, agent SSH/GPG, portachiavi KWallet né comandi sull'host.
>
> Serve a contenere un'estensione compromessa quando si lavora con Remote-SSH: le estensioni "UI" girano comunque in locale, e con il VS Code nativo avrebbero tutti i diritti dell'utente.

</details>

<details open>
<summary>Da dove arriva</summary>

> Il Flatpak non contiene VS Code: è un `extra-data` che Flatpak scarica da Microsoft all'installazione e verifica con lo SHA-256 del manifest.
>
> Lo script attiva Flathub ([§16.0.1](#s16-0-1)), da cui arriva il runtime `org.freedesktop.Sdk`, e aggiunge il remote `codecaged` solo se l'impronta della chiave incorporata nel `.flatpakrepo` coincide con quella fissata nello script (`18E6 0CA9 D582 188F 8254 614D 7907 58E0 B15C FDFD`, la stessa del README del progetto). Da lì si aggiorna con `flatpak update` o Discover, e i permessi restano quelli del manifest.

</details>

<details open>
<summary>Link <code>vscode://</code></summary>

> Lo script scrive la voce in `~/.config/mimeapps.list` dell'utente: vale anche se il VS Code nativo è installato, prima o dopo. Se la voce c'è già e vuoi tornare al nativo, da utente: `xdg-mime default code-url-handler.desktop x-scheme-handler/vscode`.

</details>

<details open>
<summary>Cose da sapere</summary>

> - SSH usa solo chiavi e config in `~/.var/app/io.github.davidedg.CodeCaged/.ssh/`: conviene una chiave dedicata agli host di sviluppo.
> - I token (es. accesso a GitHub) sono salvati nella cartella dati dell'app (`--password-store=basic`), non in KWallet.
> - Il terminale integrato è una shell **dentro** la sandbox, non quella dell'host; con Remote-SSH i terminali si aprono sull'host remoto come al solito.
> - I file fuori dalla sandbox si aprono uno alla volta dal selettore file (portale documenti).

</details>

<sub>*[ritorna ad inizio sezione](#s16-5-dettagli)*</sub>

</dd></dl>
</details>

<a id="s16-6"></a>

### 16.6 Discord&nbsp;[↑](#indice)

```bash
sudo bash scripts/16-apps--discord.sh
```

Client ufficiale di Discord in Flatpak da Flathub (`com.discordapp.Discord`), per chiamate vocali e condivisione dello schermo. Affianca Ferdium ([§16.3](#s16-3)), che mostra la versione web. RPM Fusion avrebbe il pacchetto nativo `discord`, ma qui RPM Fusion non si usa ([§6](#s6)).

<details>
<summary>Rich Presence: mostrare su Discord il gioco in corso</summary>

> Nella sandbox Discord non vede i processi del sistema: il rilevamento automatico dei giochi in corso (*Game Activity*) non funziona, e non c'è rimedio. Funziona invece la Rich Presence, in cui è il gioco o il programma a dire a Discord cosa sta facendo, attraverso il socket `discord-ipc-0`.
>
> Il Flatpak lo crea in `$XDG_RUNTIME_DIR/app/com.discordapp.Discord/`, mentre i programmi nativi lo cercano direttamente in `$XDG_RUNTIME_DIR` (`/run/user/<uid>`): serve un collegamento, che systemd-tmpfiles ricrea a ogni login ([istruzioni del pacchetto Flathub](https://github.com/flathub/com.discordapp.Discord/wiki/Rich-Precense-(discord-rpc))). Da utente normale, senza `sudo`:
>
> ```bash
> mkdir -p ~/.config/user-tmpfiles.d
> echo 'L %t/discord-ipc-0 - - - - app/com.discordapp.Discord/discord-ipc-0' > ~/.config/user-tmpfiles.d/discord-rpc.conf
> systemctl --user enable --now systemd-tmpfiles-setup.service
> ```
>
> `%t` è `$XDG_RUNTIME_DIR`. Verifica, con Discord aperto: `ls -lL $XDG_RUNTIME_DIR/discord-ipc-0` deve mostrare un socket (`s` in testa ai permessi). Le altre app Flatpak non vedono il collegamento: devono prevederlo i loro manutentori.

</details>

<a id="s16-7"></a>

### 16.7 Flatseal&nbsp;[↑](#indice)

```bash
sudo bash scripts/16-apps--flatseal.sh
```

Flatpak da Flathub (`com.github.tchx84.Flatseal`): mostra e modifica i permessi della sandbox di ogni app Flatpak.

<a id="s16-8"></a>

### 16.8 Warehouse&nbsp;[↑](#indice)

```bash
sudo bash scripts/16-apps--warehouse.sh
```

Flatpak da Flathub (`io.github.flattool.Warehouse`): gestisce le app Flatpak installate, con il ritorno a una versione precedente, i dati delle app e quelli lasciati dalle app disinstallate.

<a id="s16-9"></a>

### 16.9 Gear Lever&nbsp;[↑](#indice)

Integra gli AppImage nel menu delle applicazioni e li aggiorna. Va installato **dopo [§2.5](#s2-5)**, con `~/AppImages` ancora vuota: lo script lo controlla e, se manca, lo segnala.

```bash
sudo bash scripts/16-apps--gearlever.sh
```

Trascina un AppImage nella finestra: Gear Lever lo **sposta** in `~/AppImages` e crea la voce di menu. Gli aggiornamenti si lanciano da Gear Lever, su richiesta.

<details id="s16-9-dettagli">
<summary><b>Dettagli</b>: come lavora Gear Lever, <code>fuse-libs</code>, dove stanno i dati, AppImage da conservare</summary>
<dl><dd>

<details open>
<summary>Come lavora Gear Lever</summary>

> Flatpak da Flathub (`it.mijorus.gearlever`): crea voce `.desktop` e icona, e aggiorna gli AppImage dalla loro sorgente (release GitHub/GitLab, URL fisso). `~/AppImages` è la cartella predefinita e si cambia nelle preferenze.
>
> Ha accesso in lettura e scrittura a tutto il filesystem (`--filesystem=host:rw`): è un gestore di file eseguibili, la sandbox qui non contiene nulla.

</details>

<details open>
<summary><code>fuse-libs</code></summary>

> Lo script lo installa dai repo Fedora: gli AppImage partono sull'host, fuori dalla sandbox di Gear Lever, e quelli costruiti con il runtime classico montano la propria immagine con `libfuse.so.2`, che Fedora KDE non installa. I più recenti, con runtime statico, non ne hanno bisogno.

</details>

<details open>
<summary>Dove stanno i dati</summary>

> Un AppImage non è in sandbox: è un programma nativo in un solo file, e scrive configurazione, dati e cache nella home come un programma installato con `dnf` (`~/.config/<app>`, `~/.local/share/<app>`, `~/.cache/<app>`). Sono quindi inclusi in snapshot ([§9](#s9)) e backup ([§15](#s15)).
>
> Fa eccezione solo chi crea accanto al file una cartella `<nome>.AppImage.home` o `<nome>.AppImage.config` (modalità portatile, `--appimage-portable-home`): da quel momento i dati vanno in `~/AppImages`, fuori da snapshot e backup. Meglio non usarla.

</details>

<details open>
<summary>AppImage da conservare</summary>

> `~/AppImages` è il subvolume `appimages` ([§1.4](#s1-4)), fuori da snapshot e backup: gli AppImage si riscaricano dalla loro sorgente. Uno che ti preme conservare anche se l'autore lo ritira, copialo a parte in una cartella inclusa nei backup.

</details>

<sub>*[ritorna ad inizio sezione](#s16-9-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/16-apps--*.sh`](scripts/) (uno per programma, vedi tabella)

---

<a id="s17"></a>

## 17. KDE: Servizi di Sessione&nbsp;[↑](#indice)

Fedora KDE avvia al login alcuni servizi che qui non servono. Lo script ne spegne due e tiene Filelight fuori dagli snapshot:

```bash
sudo bash scripts/17-kde-session.sh
```

| Voce | Cosa fa lo script | Per lasciarla com'è |
|---|---|---|
| **Promemoria del calendario e Akonadi** (KMail, Kontact, KOrganizer) | non partono più al login; Akonadi parte solo aprendo uno di quei programmi | `KDE_PIM=on` |
| **KDE Connect** (telefono collegato al PC) | rimosso | `KDE_CONNECT=keep` |
| **Snapshot in Filelight** | esclusi dall'analisi dello spazio | — |

Le variabili vanno prima di `bash`, per esempio `sudo KDE_CONNECT=keep bash scripts/17-kde-session.sh`. Le impostazioni valgono dal prossimo login.

<details id="s17-dettagli">
<summary><b>Dettagli</b>: Akonadi, KDE Connect, Filelight, cosa resta acceso, cosa non serve modificare</summary>
<dl><dd>

<details open>
<summary>Promemoria del calendario e Akonadi</summary>

> `kalendarac` (pacchetto `akonadi-calendar`) parte al login e avvia Akonadi, il motore dati di KMail, Kontact e KOrganizer, con un suo database MariaDB e una decina di agenti di posta: circa 370 MiB di memoria e 18 processi, anche senza usare quei programmi.
>
> Lo script scrive `Autostart=false` in `~/.config/kalendaracrc`, la condizione di avvio di kalendarac. Akonadi resta installato. Rilanciato con `KDE_PIM=on`, lo script lo riattiva.

</details>

<details open>
<summary>KDE Connect</summary>

> Collega il telefono al PC (notifiche, appunti, file, telecomando): senza l'app sul telefono non fa nulla. Non basta toglierlo dall'autostart, perché il demone lo attiva D-Bus al login.
>
> Lo script rimuove `kde-connect` e `kdeconnectd`, con le dipendenze rimaste senza uso (circa 10 MiB). Si riprende con `sudo dnf install kde-connect`.

</details>

<details open>
<summary>Snapshot in Filelight</summary>

> Filelight (analisi dello spazio su disco) entrerebbe in `/.snapshots` e `/home/.snapshots` ([§9](#s9)), contando più volte gli stessi file: sono subvolumi annidati non montati, e l'opzione "non attraversare i filesystem" salta solo i punti di mount.
>
> Lo script li aggiunge all'elenco "Non analizzare queste cartelle" (`skipList` nel gruppo `filelight_part` di `~/.config/filelightrc`), sia per l'utente sia per root, tenendo i percorsi già presenti.

</details>

<details open>
<summary>Cosa resta acceso, per scelta</summary>

> Il notificatore di Discover (aggiornamenti), abrt-applet (segnalazione dei crash di Fedora), DrKonqi (quelli di KDE) e Baloo (ricerca dei file in Dolphin e KRunner).

</details>

<details open>
<summary>Cosa non serve modificare</summary>

> - **Baloo** su Fedora 45 non indicizza tutta la home ma solo `Documents`, `Pictures`, `Videos` e `Music` (`balooctl6 config list includeFolders`): `~/Games` ([§1.4](#s1-4)) e i download restano già fuori. Per cambiare le cartelle: Impostazioni di sistema → Ricerca → Ricerca file.
> - **localsearch** (l'indicizzatore di GNOME) è installato come dipendenza debole di GTK 3, ma in Plasma non parte: la sua voce di autostart ha `X-systemd-skip=true`.
> - **Plugin `gamecontroller` di KWin**: trasformerebbe il controller in tastiera e mouse sul desktop (A = Invio, levette = puntatore), ma è spento di default (`EnabledByDefault: false`).

</details>

<sub>*[ritorna ad inizio sezione](#s17-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/17-kde-session.sh`](scripts/17-kde-session.sh)

---

<a id="s50"></a>

## 50. Gaming&nbsp;[↑](#indice)

Uno script per programma (launcher e strumenti), `50-gaming--<nome>.sh`: sono indipendenti e si lanciano solo per quelli che servono. Steam ([§50.0.1](#s50-0-1)) va per primo, perché porta la base Proton/32 bit, GameMode e MangoHud; nel ciclo "tutti insieme" parte già per primo:

```bash
for s in scripts/50-gaming--*.sh; do sudo bash "$s"; done
```

| § | Programma | Metodo | Script |
|---|---|---|---|
| [50.0.1](#s50-0-1) | Steam, GameMode, MangoHud | Nativo da negativo17 | [`50-gaming--0-1-steam.sh`](scripts/50-gaming--0-1-steam.sh) |
| [50.1](#s50-1) | Lutris | Nativo Fedora | [`50-gaming--lutris.sh`](scripts/50-gaming--lutris.sh) |
| [50.2](#s50-2) | Heroic Games Launcher (Epic/GOG/Amazon) | Flatpak | [`50-gaming--heroic.sh`](scripts/50-gaming--heroic.sh) |
| [50.3](#s50-3) | Bottles (prefissi Wine isolati) | Flatpak | [`50-gaming--bottles.sh`](scripts/50-gaming--bottles.sh) |
| [50.4](#s50-4) | Faugus Launcher | Flatpak | [`50-gaming--faugus.sh`](scripts/50-gaming--faugus.sh) |
| [50.5](#s50-5) | ProtonPlus | Flatpak | [`50-gaming--protonplus.sh`](scripts/50-gaming--protonplus.sh) |
| [50.6](#s50-6) | Giocare: opzioni di lancio, Proton, HDR | Solo testo | — |
| [50.7](#s50-7) | Ludusavi (backup dei salvataggi) | Flatpak | [`50-gaming--ludusavi.sh`](scripts/50-gaming--ludusavi.sh) |
| [50.8](#s50-8) | Epic Games Launcher (nativo, anteprima) | AppImage di Epic con Gear Lever | [`50-gaming--epic.sh`](scripts/50-gaming--epic.sh) |

Il kernel per i giochi con Easy Anti-Cheat v2 (Fortnite) è a parte, in [§51](#s51): non fa parte del ciclo qui sopra.

I Flatpak arrivano da Flathub: ogni script lo attiva da solo se serve ([§16.0.1](#s16-0-1)). I dati dei launcher vanno in `~/Games`, che è già un subvolume dedicato ([§1.4](#s1-4)).

<a id="s50-0"></a>

### 50.0 Prerequisiti&nbsp;[↑](#indice)

<a id="s50-0-1"></a>

#### 50.0.1 Steam&nbsp;[↑](#indice)

Prima servono i subvolumi della home ([§2.5](#s2-5)), il repo negativo17 ([§6](#s6)) e il driver NVIDIA ([§10](#s10)).

```bash
sudo bash scripts/50-gaming--0-1-steam.sh
```

Installa Steam nativo da negativo17, mai Flatpak, con GameMode e MangoHud. Le impostazioni della cache degli shader valgono dal prossimo riavvio. La libreria predefinita (`~/.local/share/Steam/steamapps`) è già un subvolume dedicato ([§1.4](#s1-4)): non serve aggiungere altre cartelle.

Poi, in Steam → *Impostazioni* → *Download* → *Pre-caching degli shader*, lascia **attivi** sia il pre-caching sia l'elaborazione in background degli shader Vulkan.

<details id="s50-0-1-dettagli">
<summary><b>Dettagli</b>: librerie a 32 bit, limite della cache degli shader, pre-caching, dove stanno le cache, shader elaborati a ogni avvio</summary>
<dl><dd>

<details open>
<summary>Client a 64 bit, librerie a 32 bit</summary>

> Dall'aggiornamento stabile dell'11/11/2026 il **client Linux è a 64 bit** e gira in un container Steam Runtime. Le librerie a 32 bit restano obbligatorie (giochi a 32 bit, parti di Steam Runtime 1): il pacchetto `steam` porta le sue dipendenze i686, ma **non** `nvidia-driver-libs.i686`, che installa [§10](#s10). Senza, Steam dà "GLX error".
>
> Il container usa le librerie NVIDIA dell'host: dopo un aggiornamento del driver va riavviato il sistema ([§10](#s10)).

</details>

<details open>
<summary>Limite della cache degli shader</summary>

> Il driver NVIDIA tiene al massimo 1 GiB di shader compilati per cache. I giochi con molti shader lo superano: il driver sfoltisce e ricompila a ogni avvio (scatti, CPU al 100%, *Processing Vulkan shaders* ripetuto prima di ogni partita).
>
> Lo script installa [`configs/environment.d/90-nvidia-shader-cache.conf`](configs/environment.d/90-nvidia-shader-cache.conf) in `/etc/environment.d/`: porta il limite a 10 GiB (`__GL_SHADER_DISK_CACHE_SIZE`) e spegne lo sfoltimento (`__GL_SHADER_DISK_CACHE_SKIP_CLEANUP=1`) per tutta la sessione, quindi anche per Lutris, Heroic e gli altri launcher. Vale dal prossimo riavvio: uscire e rientrare non basta se il gestore systemd dell'utente resta attivo.
>
> Messe solo nelle opzioni di avvio di un gioco non sempre bastano: in alcune segnalazioni la cache veniva sfoltita lo stesso tra un avvio e l'altro.

</details>

<details open>
<summary>Cosa fa il pre-caching</summary>

> Steam scarica le pipeline Vulkan registrate da altri giocatori (Fossilize) e le compila in locale per la tua GPU e il tuo driver prima del lancio: è il passo *Processing Vulkan shaders*.

</details>

<details open>
<summary>Dove stanno le cache</summary>

> | Giochi | Cartella | Fuori da snapshot e backup |
> |---|---|---|
> | Steam, con il pre-caching attivo | `steamapps/shadercache/<appid>` | sì: subvolume `steam` ([§1.4](#s1-4)) |
> | Fuori da Steam | `~/.cache/nvidia` | sì: subvolume `nvcache` ([§1.4](#s1-4)) |
> | Launcher Flatpak | `~/.var/app/<id>/cache` | da escludere a mano dai backup ([§15](#s15)) |

</details>

<details open>
<summary><b>Problema:</b> se un gioco elabora gli shader a ogni avvio</summary>

> Se succede anche con il limite alzato, spegni il pre-caching (vale per tutti i giochi, non per uno solo). Steam non indica più al driver la sua cartella, e ogni gioco compila i propri shader una volta sola al primo avvio, in `~/.cache/nvidia`.
>
> Su NVIDIA è un problema noto e ancora aperto ([steam-for-linux#11392](https://github.com/ValveSoftware/steam-for-linux/issues/11392), con segnalazioni di ottobre 2026 su RTX 5080 e Fedora).

</details>

<sub>*[ritorna ad inizio sezione](#s50-0-1-dettagli)*</sub>

</dd></dl>
</details>

<a id="s50-1"></a>

### 50.1 Lutris&nbsp;[↑](#indice)

```bash
sudo bash scripts/50-gaming--lutris.sh
```

Pacchetto nativo dei repo Fedora.

<a id="s50-2"></a>

### 50.2 Heroic Games Launcher&nbsp;[↑](#indice)

```bash
sudo bash scripts/50-gaming--heroic.sh
```

Epic, GOG e Amazon. Flatpak `com.heroicgameslauncher.hgl`; la libreria predefinita è `~/Games/Heroic`, quindi già nel subvolume dei giochi.

<a id="s50-3"></a>

### 50.3 Bottles&nbsp;[↑](#indice)

```bash
sudo bash scripts/50-gaming--bottles.sh
```

Prefissi Wine isolati, uno per programma. Flatpak `com.usebottles.bottles`.

<a id="s50-4"></a>

### 50.4 Faugus Launcher&nbsp;[↑](#indice)

```bash
sudo bash scripts/50-gaming--faugus.sh
```

Avvia giochi Windows con umu-launcher (Proton fuori da Steam). Flatpak `io.github.Faugus.faugus-launcher`, che porta con sé umu-launcher.

<details>
<summary>Perché non il COPR</summary>

> `psychaos/faugus-launcher` ha solo una build fc42, e il suo `umu-launcher` richiede Python 3.13: su Fedora 45 non si installa.

</details>

<a id="s50-5"></a>

### 50.5 ProtonPlus&nbsp;[↑](#indice)

```bash
sudo bash scripts/50-gaming--protonplus.sh
```

Scarica e aggiorna versioni alternative di Proton, Wine, DXVK e VKD3D (es. Proton-GE) per Steam, Lutris, Heroic e Bottles, sia nativi sia Flatpak. Flatpak `com.vysp3r.ProtonPlus`.

<a id="s50-6"></a>

### 50.6 Giocare: opzioni di lancio, Proton, HDR&nbsp;[↑](#indice)

Niente script: sono impostazioni per gioco, in Steam → clic destro sul gioco → *Proprietà* → *Opzioni di avvio*. Le variabili vanno prima di `%command%`, i programmi che avvolgono il gioco subito prima.

**Base**, con GameMode e MangoHud di [§50.0.1](#s50-0-1):

```text
gamemoderun mangohud %command%
```

GameMode alza le prestazioni di CPU e processo solo mentre il gioco gira. MangoHud mostra FPS, tempo di frame e temperature: si nasconde e si mostra con **Shift destro + F12**.

**HDR.** Servono GE-Proton ([§50.5](#s50-5)), l'HDR acceso in Plasma su quel monitor ([§12.2](#s12-2)) e un gioco che lo supporti (DirectX 11 tramite DXVK, DirectX 12 tramite VKD3D-Proton). Passa dal driver Wayland di Wine e viene rilevato da solo:

```text
PROTON_ENABLE_WAYLAND=1 gamemoderun mangohud %command%
```

Le variabili disponibili, da usare solo se servono:

| Variabile | Proton | Effetto |
|---|---|---|
| `PROTON_ENABLE_WAYLAND=1` | GE-Proton | driver Wayland di Wine: finestra nativa Wayland e HDR |
| `PROTON_DLSS_UPGRADE=1` | GE-Proton | scarica e usa le DLL DLSS più recenti; con un valore (es. `="310.2"`) una versione precisa |
| `PROTON_ENABLE_NGX_UPDATER=1` | GE-Proton | con driver R620 o successivi lascia aggiornare il DLSS all'updater NGX del driver |
| `PROTON_NO_NTSYNC=1` | entrambi | spegne NTSync per quel gioco, se dà problemi |
| `PROTON_DISABLE_NVAPI=1` | entrambi | spegne NVAPI, per i rari giochi che si bloccano con DLSS o Reflex |
| `DXVK_NO_HDR=1` | entrambi | nasconde l'HDR al gioco, se ne sbaglia la resa |

Cambiano spesso tra una versione e l'altra: in caso di dubbio fa fede il README della versione in uso, [Proton](https://github.com/ValveSoftware/Proton) o [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom) (qui GE-Proton 11-15, novembre 2026).

<details id="s50-6-dettagli">
<summary><b>Dettagli</b>: quale Proton, variabili che non servono più, NTSync, gamescope</summary>
<dl><dd>

<details open>
<summary>Quale Proton</summary>

> Il Proton di Valve (quello predefinito di Steam) va bene per la maggior parte dei giochi. **GE-Proton**, scaricato con ProtonPlus ([§50.5](#s50-5)) e scelto per gioco in *Proprietà* → *Compatibilità*, serve per due cose che il Proton di Valve non documenta: l'HDR con il driver Wayland e l'aggiornamento automatico del DLSS.

</details>

<details open>
<summary>Variabili delle vecchie guide che non servono più</summary>

> - `PROTON_ENABLE_NVAPI=1` e `DXVK_ENABLE_NVAPI=1`: NVAPI (DLSS, Reflex) è già attivo. Il Proton di Valve offre solo l'opzione per spegnerlo.
> - `PROTON_ENABLE_HDR=1` e `PROTON_USE_HDR=1`: con il driver Wayland l'HDR viene rilevato da solo.

</details>

<details open>
<summary>NTSync</summary>

> È la sincronizzazione dei thread di Windows fatta dal kernel invece che da Wine: meno lavoro per la CPU e tempi di frame più regolari. È già attivo: lo usano sia il Proton di Valve sia GE-Proton, appena trovano `/dev/ntsync`.
>
> Il modulo lo carica all'avvio `ntsync-autoload`, che arriva con Steam ([§50.0.1](#s50-0-1)); lo script lo carica anche subito, senza aspettare il riavvio, e `99-verify.sh` controlla che il device sia apribile dal tuo utente.

</details>

<details open>
<summary>gamescope (opzionale, non installato dagli script)</summary>

> È il compositor di Valve, quello di Steam Deck: avvia il gioco in una finestra a risoluzione e refresh fissati, con un suo HDR. Serve solo se un gioco non gestisce bene risoluzione o refresh.
>
> Si installa con `sudo dnf install gamescope`; il pacchetto Fedora ha già il permesso per la priorità in tempo reale (`--rt`), quindi niente `setcap`. Opzioni di lancio, per esempio: `gamescope -W 3840 -H 2160 -r 240 --hdr-enabled -- %command%`. Dentro gamescope non si aggiunge `PROTON_ENABLE_WAYLAND`.

</details>

<sub>*[ritorna ad inizio sezione](#s50-6-dettagli)*</sub>

</dd></dl>
</details>

<a id="s50-7"></a>

### 50.7 Ludusavi&nbsp;[↑](#indice)

```bash
sudo bash scripts/50-gaming--ludusavi.sh
```

Copia i salvataggi dei giochi in una cartella di backup. Serve perché molti stanno nei prefissi Proton (`steamapps/compatdata`, Heroic, Lutris), nei subvolumi esclusi da snapshot e backup ([§1.4](#s1-4)).

1. Al primo avvio scegli la cartella di backup: nella home, ma **fuori** da `~/Games` e da `~/.local/share/Steam/steamapps`, così i backup di [§15](#s15) la includono.
2. Nella scheda delle cartelle (*roots*) controlla che ci siano Steam (`~/.local/share/Steam`), Heroic e Lutris: Ludusavi le cerca da solo, ma non sempre le trova tutte.
3. Lancia il backup a mano dall'interfaccia, oppure da terminale (anche da un timer systemd dell'utente, se lo vuoi periodico):

   ```bash
   flatpak run com.github.mtkennerly.ludusavi backup --force
   ```

Ludusavi serve anche a ripristinare i salvataggi dopo una reinstallazione o su un altro PC. Li riconosce dal database di PCGamingWiki. Flatpak `com.github.mtkennerly.ludusavi`, con accesso a tutta la home.

<a id="s50-8"></a>

### 50.8 Epic Games Launcher&nbsp;[↑](#indice)

Il nuovo launcher di Epic gira **nativo su Linux**, in anteprima ([launcher.epicgames.com](https://launcher.epicgames.com/)). Serve per Fortnite e gli altri giochi con Easy Anti-Cheat v2, insieme al kernel OGC ([§51](#s51)); per il resto della libreria Epic resta Heroic ([§50.2](#s50-2)).

Dal tuo terminale, **dopo Gear Lever ([§16.9](#s16-9))**:

```bash
sudo bash scripts/50-gaming--epic.sh
```

Trovi *Epic Games Launcher* nel menu Giochi; si aggiorna da Gear Lever, su richiesta.

**Al primo avvio di un gioco protetto** Epic chiede di installare il proprio servizio anti-cheat di sistema: accetta lì, non usare installatori trovati altrove e non avviare il launcher come root. EAC v2 su Linux è in beta.

<details id="s50-8-dettagli">
<summary><b>Dettagli</b>: download e integrazione, giochi Windows, disinstallazione</summary>
<dl><dd>

<details open>
<summary>Download e integrazione</summary>

> Epic distribuisce il launcher come `.deb` per Ubuntu e Debian e come **AppImage** per Fedora 43 o successive, niente RPM né Flatpak. Non pubblica firme né checksum: lo script lo scarica solo in HTTPS e solo dai domini `epicgames.com`, ne stampa lo SHA-256 e controlla che sia davvero un AppImage.
>
> Poi lo integra con Gear Lever: il file va in `~/AppImages` ([§1.4](#s1-4)), con la voce di menu, il protocollo `com.epicgames.launcher://` (serve per tornare al launcher dopo il login nel browser) e l'URL di download di Epic come sorgente degli aggiornamenti. Rilanciato, se è già integrato non fa nulla.
>
> Il runtime dell'AppImage è statico: `fuse-libs` ([dettagli della §16.9](#s16-9-dettagli)) non gli serve.

</details>

<details open>
<summary>Giochi Windows</summary>

> Non va installato nulla a mano, né Proton da ProtonPlus ([§50.5](#s50-5)) né umu. Il launcher non contiene Wine né Proton, ma al primo gioco Windows chiede il consenso e scarica **GE-Proton** dalle release GitHub, in una versione scelta e fissata da Epic (dalla 0.129.0 è GE-Proton 11-14). Controlla l'archivio con SHA-512, lo tiene in `~/.local/share/com.epicgames.eglv2/compat/runtime` e lo aggiorna in background; la versione non si sceglie dall'app.
>
> Al sistema servono solo i driver Vulkan anche a 32 bit: `vulkan-loader.i686`, che arriva con Steam ([§50.0.1](#s50-0-1)), e `nvidia-driver-libs.i686`, che arriva con il driver ([§10](#s10)). Lo script avvisa se ne manca uno.

</details>

<details open>
<summary>Disinstallazione</summary>

> `sudo EPIC_REMOVE=1 bash scripts/50-gaming--epic.sh` toglie la voce dal menu e cancella l'AppImage; dati e giochi installati restano nella home.

</details>

<sub>*[ritorna ad inizio sezione](#s50-8-dettagli)*</sub>

</dd></dl>
</details>

Script: [`scripts/50-gaming--*.sh`](scripts/) (uno per programma, vedi tabella; [§50.6](#s50-6) non ha script)

---

<a id="s51"></a>

## 51. Kernel Gaming OGC per EPIC EACv2&nbsp;[↑](#indice)

Serve **solo per i giochi con Easy Anti-Cheat v2**, come Fortnite. EAC v2 accetta un avvio solo se conosce chi ha firmato kernel e moduli, quindi il kernel CachyOS ([§11](#s11)) e il modulo NVIDIA di DKMS ([§10](#s10)), firmati con la chiave personale, non vanno bene.

La soluzione è un secondo kernel, da scegliere in GRUB quando si vuole giocare: **OGC** (Open Gaming Collective, lo stesso di Bazzite) con il suo modulo NVIDIA, entrambi firmati da Universal Blue con la chiave *ublue kernel*. CachyOS resta il predefinito. A differenza del kernel EAC di Nobara, OGC ha SELinux: nessun relabel al ritorno su CachyOS.

<a id="s51-1"></a>

### 51.1 Requisiti e chiavi&nbsp;[↑](#indice)

| Requisito ([elenco di Epic](https://www.easy.ac/support/articles#linux-setup)) | Chi se ne occupa |
|---|---|
| Secure Boot attivo | già così ([§7](#s7)) |
| TPM 2.0 attivo e measured boot | BIOS: *AMD CPU fTPM* attivo |
| Kernel e moduli firmati da chiavi note (Fedora, Universal Blue, Canonical, …) | lo script ([§51.2](#s51-2)) |
| Argomenti del kernel richiesti | lo script ([§51.3](#s51-3)) |
| **Nessuna MOK sconosciuta registrata** | **tu, con [§7.3](#s7-3)** |

**La chiave personale non può restare tra le MOK.** EAC v2 rifiuta l'avvio se ne trova anche una sola che non conosce, pur inutilizzata. Togliendola e basta, però, smettono di funzionare CachyOS e il suo driver NVIDIA: va spostata nel `db` del firmware, dove EAC la accetta. Situazione finale:

| Chiave | Dove | A cosa serve |
|---|---|---|
| Personale | solo `db` | kernel CachyOS ([§11.B](#s11-b)) e moduli DKMS, per l'uso quotidiano |
| *ublue kernel* | MOK | kernel OGC e il suo modulo NVIDIA |

<a id="s51-2"></a>

### 51.2 Installazione&nbsp;[↑](#indice)

1. **Sposta la chiave personale nel `db`** seguendo [§7.3](#s7-3), che comprende il passaggio al kernel CachyOS di [§11.B](#s11-b).
2. **Installa il kernel OGC** e riavvia:

   ```bash
   sudo bash scripts/51-ogc-kernel.sh && sudo reboot
   ```

3. **Registra la chiave di Universal Blue** nella schermata blu di MokManager: *Enroll MOK* → *Continue* → *Yes* → password `universalblue` → *Reboot*. L'impronta è `4E:5C:68:47:…:70:D1`, la stessa di Bazzite.
4. **Controlla le MOK:** `mokutil --list-enrolled | grep 'Subject:'` deve mostrare solo `fedoraca` e `ublue kernel`.
5. **Installa Epic Games Launcher** ([§50.8](#s50-8)) e avvia OGC ([§51.4](#s51-4)).

L'ordine dei primi due passi si può invertire: lo script avvisa se trova MOK che EAC non accetta, e `99-verify.sh` ripete il controllo.

<a id="s51-3"></a>

### 51.3 Cosa imposta lo script&nbsp;[↑](#indice)

Installa kernel e modulo NVIDIA già firmati, dopo averne verificato la provenienza, e adatta il sistema perché convivano con quelli di tutti i giorni.

> [!WARNING]
> **Non installare `kernel-devel` di OGC:** DKMS compilerebbe un secondo `nvidia.ko` firmato con la chiave personale, che EAC non accetta.

<details>
<summary>Provenienza e controlli</summary>

> Lo script scarica l'immagine `ghcr.io/ublue-os/akmods-nvidia-open:ogc-45-…` (senza driver NVIDIA, `akmods:ogc-45-…`) e la accetta solo se la firma sigstore è valida per la chiave pubblica di Universal Blue, verificata da `skopeo`.
>
> Chiave e certificato *ublue kernel* vengono dal repo [ublue-os/akmods](https://github.com/ublue-os/akmods) e devono coincidere con gli SHA-256 fissati nello script. Prima di installare controlla che `vmlinuz` e `nvidia.ko` siano firmati con *ublue kernel*. Gli RPM non hanno una firma GPG propria: la garanzia è la firma dell'immagine.

</details>

<details>
<summary>Impostazioni, una per una</summary>

> | Cosa | Impostazione | Perché |
> |---|---|---|
> | Riga di comando, solo voce OGC | `iommu.passthrough=0 intel_iommu=on sysctl.kernel.kexec_load_disabled=1` | li chiede EAC, `intel_iommu` anche su AMD; `lockdown=integrity` c'è già ([§11.5](#s11-5)) |
> | Driver NVIDIA | versione bloccata con `dnf versionlock` su `nvidia-kmod-common` | il modulo OGC e il driver di negativo17 ([§10](#s10)) devono avere la stessa versione, o nell'avvio OGC la GPU non parte |
> | DKMS | kernel OGC esclusi (`/etc/kernel/install.d/40-dkms.install` e un drop-in di `dkms.service`) | non hanno header e il loro modulo è già pronto |
> | mcelog | servizio saltato con OGC, sugli AMD Zen | OGC crea `/dev/mcelog`, ma `mcelog` non supporta quei processori |
> | Limite dei kernel | `installonly_limit=5` (`/etc/dnf/libdnf5.conf.d/91-ogc-kernel.conf`) | il pacchetto si chiama `kernel` come quello Fedora: con il limite di default (3) verrebbe rimosso dopo due aggiornamenti |

</details>

<a id="s51-4"></a>

### 51.4 Avvio e aggiornamenti&nbsp;[↑](#indice)

**Avviare OGC.** Sceglilo nel menu di GRUB, oppure solo per il prossimo avvio:

```bash
sudo grub2-reboot "$(cat /etc/machine-id)-<versione>" && sudo systemctl reboot
```

Lo script stampa il comando già completo. Il riavvio successivo torna su CachyOS.

**Aggiornare.** `dnf upgrade` non aggiorna né il kernel OGC né il driver NVIDIA, che resta bloccato: **rilancia ogni tanto lo script**. Installa l'ultima versione OGC, toglie le precedenti e aggiorna insieme il driver. Se Universal Blue non ha ancora pubblicato il modulo per la versione nuova di negativo17, si ferma: riprova più avanti.

Per una versione precisa: `sudo OGC_TAG=ogc-45-<versione>.x86_64 bash scripts/51-ogc-kernel.sh`.

<details>
<summary><b>Problema:</b> se EAC rifiuta l'avvio</summary>

> Controlla nell'ordine:
>
> ```bash
> uname -r                                     # deve contenere "ogc"
> mokutil --sb-state                           # SecureBoot enabled
> ls /dev/tpmrm0                               # TPM 2.0 presente
> mokutil --list-enrolled | grep 'Subject:'    # solo fedoraca e ublue kernel
> modinfo -F signer nvidia                     # ublue kernel
> ```

</details>

<a id="s51-5"></a>

### 51.5 Disinstallazione&nbsp;[↑](#indice)

Da un kernel non OGC:

```bash
sudo OGC_REMOVE=1 bash scripts/51-ogc-kernel.sh
```

Toglie kernel e modulo OGC, il blocco del driver e le impostazioni di [§51.3](#s51-3). Chiede se mettere in coda anche la rimozione della chiave *ublue kernel*: lasciala se sullo stesso PC c'è Bazzite. La chiave personale non viene toccata e può restare nel `db`; per riportarla tra le MOK vedi [§7.3](#s7-3).

Script: [`scripts/51-ogc-kernel.sh`](scripts/51-ogc-kernel.sh)

---

<a id="s99"></a>

## 99. Checklist di Verifica Finale&nbsp;[↑](#indice)

```bash
sudo bash scripts/99-verify.sh
```

Lo script legge e basta, non modifica nulla. Per ogni controllo stampa una riga:

- `[ OK ]`: come lo lasciano gli script della guida;
- `[ERR ]`: il sistema è diverso da così. Lo script conta gli errori e, se ce n'è almeno uno, esce con codice 1;
- `[NOTA]`: da guardare, ma non è un guasto: riavvio in sospeso dopo un aggiornamento, file `.rpmnew`/`.rpmsave` in `/etc`, unità utente fallite, avvisi di `virt-host-validate`.

<details>
<summary>Componenti opzionali e output completo</summary>

> I componenti opzionali (swap su disco [§2.4](#s2-4), KeePassXC come portachiavi [§5.1.1](#s5-1-1), font [§16.0.2](#s16-0-2), gaming [§50](#s50), kernel OGC [§51](#s51), virtualizzazione [§14](#s14)) si controllano solo se installati. La sezione NVIDIA si salta se non c'è una scheda NVIDIA, per esempio in una VM di prova.
>
> Con `sudo VERBOSE=1 bash scripts/99-verify.sh` lo script stampa anche l'output completo di `lsblk`, `snapper ls`, `nvidia-smi`, `dkms status` e `virt-host-validate`.

</details>

<details>
<summary>Ripetere a mano ogni controllo: comandi e risultati attesi</summary>

> | Area | Comando | Atteso |
> |---|---|---|
> | Btrfs | `lsblk -f` | `btrfs` su `nvme1n1p2`, subvolumi montati, nessuna `/boot` separata |
> | Mount | `findmnt --verify`, `findmnt --mountpoint <percorso>` | ogni riga di `/etc/fstab` montata, salvo swap e `noauto` |
> | Snapper | `snapper ls && snapper -c home ls` | configurazioni `root`/`home` attive ([§9](#s9)) |
> | Swap | `swapon --show` | `/dev/zram0` con priorità 100; se hai fatto [§2.4](#s2-4), anche `/var/swap/swapfile` con priorità più bassa |
> | Subvolumi della home | `findmnt --mountpoint ~/Games`, `findmnt --mountpoint ~/.local/share/Steam/steamapps`, `findmnt --mountpoint ~/.cache/nvidia`, `findmnt --mountpoint ~/AppImages` (uno alla volta: con due argomenti `findmnt` li legge come sorgente e destinazione) | montati da `[/users/<utente>/games]`, `[/users/<utente>/steam]`, `[/users/<utente>/nvcache]` e `[/users/<utente>/appimages]`; i primi tre con `chattr +C` ([§1.4](#s1-4)) |
> | Secure Boot | `mokutil --sb-state` | `SecureBoot enabled` |
> | Chiave personale | `mokutil --test-key /var/lib/dkms/mok.pub` | `is already enrolled` (MOK) o `is already in db` ([§7.3](#s7-3)); se manca dopo un aggiornamento del BIOS: [§7.1](#s7-1) |
> | Chiavi Microsoft 2023 | `mokutil --kek`, `mokutil --db` | `Microsoft Corporation KEK 2K CA 2023` e `Microsoft UEFI CA 2023`; se mancano è solo una nota ([§7.2](#s7-2)) |
> | SELinux | `getenforce`, `getsebool domain_kernel_load_modules` | `Enforcing`, `on` ([§11](#s11)) |
> | inotify | `sysctl fs.inotify.max_user_instances` | `256` ([§3](#s3)) |
> | Protezione da ptrace | `sysctl kernel.yama.ptrace_scope` | `1`; se è `0` è solo una nota ([§3.2](#s3-2)) |
> | Orologio | `timedatectl` | `RTC in local TZ: no`: orologio hardware in UTC, come Windows ([§1.1](#s1-1)) |
> | Portachiavi di Brave | `grep -- --password-store ~/.local/share/applications/brave-origin.desktop`, `busctl --user status org.freedesktop.secrets` | solo se hai fatto [§5.1.1](#s5-1-1): opzioni presenti, database esistente, e il Secret Service (se attivo) in mano a `keepassxc` |
> | Formati regionali | `localectl status` | `LANG` inglese, `LC_TIME` = `en_GB.UTF-8`, `LC_MONETARY`, `LC_PAPER`, ecc. = `it_IT.UTF-8` ([§4](#s4)) |
> | Repository | `fedora-third-party query`, `rpm -q rpmfusion-free-release` | repo di terze parti disattivati, RPM Fusion assente, `excludepkgs` su `fedora-multimedia` ([§6](#s6)) |
> | COPR | `grep -r includepkgs /etc/dnf/repos.override.d` | una riga `includepkgs` per ogni COPR attivo ([§6](#s6)) |
> | Codec | `rpm -q ffmpeg --qf '%{vendor}'` | `negativo17.org` |
> | GPU | `nvidia-smi` | driver e RTX 5080 rilevati |
> | Modulo NVIDIA | `dkms status`, `modinfo -k <kernel> -F license nvidia`, `modinfo -k <kernel> -F signer nvidia` | `Dual MIT/GPL` e signer = CN della chiave personale per il kernel in esecuzione e per quello del prossimo avvio (`grubby --default-kernel`), che deve esserci **prima** di riavviare ([§10](#s10)) |
> | Driver caricato | `cat /sys/module/nvidia/version`, `modinfo -F version nvidia` | stessa versione; se diversa, il driver è stato aggiornato e manca il riavvio |
> | Sospensione NVIDIA | `grep -E 'PreserveVideo\|TemporaryFile' /proc/driver/nvidia/params`, `df -h /var/tmp` | `PreserveVideoMemoryAllocations: 1`, `TemporaryFilePath: "/var/tmp"`, almeno 17 GB liberi ([dettagli della §10](#s10-dettagli)) |
> | VA-API | `rpm -q libva-nvidia-driver`, `vainfo` | pacchetto installato, `VA-API NVDEC driver` con l'elenco dei profili ([§10](#s10)) |
> | Riga di comando | `cat /proc/cmdline` | contiene `rd.driver.blacklist=nouveau`, nessun `nomodeset` ([dettagli della §10](#s10-dettagli)) |
> | Flathub | `flatpak remotes` | `flathub` presente, non `disabled` ([§16.0.1](#s16-0-1)) |
> | Font | `fc-match 'Times New Roman'`, `fc-match Calibri` | `Times.ttf`, `Carlito` ([§16.0.2](#s16-0-2)) |
> | Kernel | `uname -r`, `grubby --default-kernel` | kernel CachyOS attivo (o stock in fallback); predefinito l'ultimo CachyOS installato, con [§11.B](#s11-b) l'ultimo che contiene `platform` ([§11](#s11)) |
> | Kernel OGC | `mokutil --list-enrolled \| grep 'Subject:'` | solo se hai fatto [§51](#s51): `ublue kernel` presente e nessuna MOK personale (è una nota: gli altri kernel funzionano comunque) |
> | Lockdown | `cat /sys/kernel/security/lockdown` | `[integrity]` su tutti i kernel ([§11.5](#s11-5)) |
> | zswap | `cat /sys/module/zswap/parameters/enabled` | `N` su entrambi i kernel: lo swap è solo zram ([§11.6](#s11-6)) |
> | Firma kernel CachyOS | `sudo sbverify --cert /var/lib/dkms/mok.pem /boot/vmlinuz-<versione-cachyos>` | `Signature verification OK` per ogni kernel CachyOS ([§11](#s11)) |
> | Gaming | `rpm -q gamemode`, `ls -l /dev/ntsync` | GameMode installato (si attiva solo con un gioco in corso); `/dev/ntsync` presente e apribile dall'utente ([§50](#s50)) |
> | Virtualizzazione | `virt-host-validate qemu` | nessun `FAIL` ([§14](#s14)) |
> | Servizi falliti | `systemctl --failed`, `systemctl --user --failed` | vuoto (le unità utente fallite sono solo note, come le `drkonqi-coredump-processor@…` lasciate da un crash al logout: il crash si vede con `coredumpctl list`) |
> | Configurazioni | `sudo find /etc -name '*.rpmnew' -o -name '*.rpmsave'` | idealmente vuoto: altrimenti confronta e unisci a mano |
> | Riavvio | `dnf needs-restarting` | nessun riavvio richiesto |

</details>

Script: [`scripts/99-verify.sh`](scripts/99-verify.sh)

---

## Fonti e Crediti

- Struttura/formato: [26zl/fedora-kde-setup](https://github.com/26zl/fedora-kde-setup)
- Filesystem/Btrfs: [SysGuides/sysguides-snapper-fedora](https://github.com/SysGuides/sysguides-snapper-fedora), [grub-btrfs](https://github.com/Antynea/grub-btrfs), [guida Btrfs con /boot nel subvolume root](https://sysguides.com/fedora-44-full-disk-encryption-with-btrfs-snapshot-and-rollback-support) (scritta per Fedora 44, valida anche per la 45; ripresa senza cifratura)
- Installer: [configurazione Anaconda (`anaconda.conf`, profili)](https://github.com/rhinstaller/anaconda/tree/main/data), [`liveinst`: kickstart non supportato sulle live](https://github.com/rhinstaller/anaconda/blob/main/data/liveinst/liveinst)
- Codec, driver NVIDIA, Steam: [negativo17 — Multimedia](https://negativo17.org/multimedia/), [NVIDIA driver](https://negativo17.org/nvidia-driver/), [Changes to the NVIDIA driver packages (1/10/2026)](https://negativo17.org/changes-to-the-nvidia-driver-packages/), [Updates to the Steam package (21/5/2026)](https://negativo17.org/updates-to-the-steam-package/)
- Steam client Linux a 64 bit: [GamingOnLinux, aggiornamento dell'11/11/2026](https://www.gamingonlinux.com/2026/11/steam-update-for-november-11-brings-a-64bit-linux-client-steam-achievement-sets-and-more/)
- Cache shader NVIDIA e pre-caching di Steam: [README del driver NVIDIA, variabili OpenGL](https://download.nvidia.com/XFree86/Linux-x86_64/580.95.05/README/openglenvvariables.html) (percorso predefinito `~/.cache/nvidia/GLCache`), [steam-for-linux#11392](https://github.com/ValveSoftware/steam-for-linux/issues/11392) (aperto, commenti fino a ottobre 2026), [steam-for-linux#9803](https://github.com/ValveSoftware/steam-for-linux/issues/9803)
- Gear Lever: [repository](https://github.com/mijorus/gearlever) (cartella predefinita `~/AppImages` nello schema GSettings), [manifest Flathub](https://github.com/flathub/it.mijorus.gearlever) (permessi), [Flathub](https://flathub.org/apps/it.mijorus.gearlever) (v4.6.2)
- Ludusavi: [repository e documentazione](https://github.com/mtkennerly/ludusavi) (v0.31.0, aprile 2026), [Flathub](https://flathub.org/apps/com.github.mtkennerly.ludusavi)
- Font Microsoft: `lpf-mscore-fonts` di [RPM Fusion](https://rpmfusion.org) (solo lo spec), checksum incrociati con [AUR ttf-ms-fonts](https://aur.archlinux.org/packages/ttf-ms-fonts)
- Firme RPM obbligatorie da Fedora 45: [Changes/Enforcing signature checking by default](https://fedoraproject.org/wiki/Changes/Enforcing_signature_checking_by_default)
- Protezione da ptrace: [Yama, documentazione del kernel](https://docs.kernel.org/admin-guide/LSM/Yama.html), [Changes/Restrict ptrace by default](https://fedoraproject.org/wiki/Changes/Restrict_ptrace_by_default), [eccezione di Wine](https://github.com/wine-mirror/wine/blob/master/dlls/ntdll/unix/server.c)
- Kernel gaming: [CachyOS/copr-linux-cachyos](https://github.com/CachyOS/copr-linux-cachyos), [firma MOK del kernel CachyOS su Fedora (gist)](https://gist.github.com/mikaeldui/bf3cd9b6932ff3a2d49b924def778ebb), [patch "platform keyring": issue copr-linux-cachyos#101](https://github.com/CachyOS/copr-linux-cachyos/issues/101)
- Easy Anti-Cheat v2 e kernel OGC: [requisiti di EAC su Linux](https://www.easy.ac/support/articles#linux-setup), [FAQ di Epic su MOK e db](https://onlineservices.epicgames.com/news/introducing-easy-anti-cheat-linux-v2), [ublue-os/akmods](https://github.com/ublue-os/akmods), [Fortnite su Fedora (Chris Titus)](https://christitus.com/play-fortnite-on-fedora-linux-with-eac-v2/), [chiavi nel db sulle schede Aorus](https://github.com/perez987/OpenCore-and-UEFI-Secure-Boot/blob/main/guide/Insert%20keys%20into%20the%20firmware.md)
- YubiKey U2F: [video guida](https://www.youtube.com/watch?v=6VSxwr09Rf0)
- Tastiera: [ckb-next](https://github.com/ckb-next/ckb-next), fork [ckb-next-ddg](https://github.com/davidedg/ckb-next-ddg), [COPR davidedg/ckb-next-ddg](https://copr.fedorainfracloud.org/coprs/davidedg/ckb-next-ddg/)
- Sensori Corsair: [OpenLinkHub](https://github.com/jurkovic-nikola/OpenLinkHub)
- Mouse/webcam: [OpenLogi](https://github.com/AprilNEA/OpenLogi)
- Cuffie: [Arctis Sound Manager](https://github.com/loteran/Arctis-Sound-Manager)
- Editor: [Visual Studio Code su Linux](https://code.visualstudio.com/docs/setup/linux), [Code Caged](https://github.com/davidedg/codecaged)
- Firewall: [Safing Portmaster](https://safing.io)
- UPS: [Network UPS Tools](https://networkupstools.org)
- Stampante: [HPLIP](https://developers.hp.com/hp-linux-imaging-and-printing)
- Color management/HDR: [This Week in Plasma — ICC profiles + HDR](https://blogs.kde.org/2026/05/09/this-week-in-plasma-icc-profiles-%EF%B8%8F-hdr/)
