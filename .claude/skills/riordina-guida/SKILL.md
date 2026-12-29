---
name: riordina-guida
description: Regole di struttura e formattazione del README.md di questa guida (procedura prima, dettagli richiudibili, rimandi cliccabili, ogni fatto in un solo posto). Usala quando riorganizzi, accorci, aggiungi o modifichi una sezione del README.
---

# Riordinare la guida

Il README ha due lettori: chi conosce già il contesto e vuole solo copiare i comandi, e chi parte da zero o vuole rinfrescarsi la memoria. Il primo legge ciò che è visibile, il secondo apre i dettagli. Riordinare significa spostare e accorciare, **non perdere informazioni**.

I vincoli di `CLAUDE.md` valgono sempre: italiano, numero della sezione = numero dello script, nessuna rinumerazione, README e script allineati, comandi degli script non duplicati nel testo.

## Come si lavora

1. **Scaletta.** Per ogni sezione elenca cosa resta visibile, quali blocchi di dettagli nascono, cosa si sposta e dove. Aspetta l'approvazione prima di toccare il README.
2. **Una parte alla volta**, nell'ordine approvato. Non anticipare le altre sezioni.
3. **Confronto con gli script.** Se un'affermazione del README non corrisponde allo script, segnalala: non correggerla in silenzio.
4. **Verifica** con i controlli in fondo, poi riferisci cosa è stato spostato, cosa è stato tolto e perché.

## Struttura di una sezione

Nell'ordine, saltando ciò che non serve:

1. ancora breve e titolo, con la freccia che riporta all'indice;
2. una o due frasi: cosa si ottiene, se è opzionale, cosa va fatto prima;
3. comando da copiare;
4. passaggi manuali, numerati;
5. verifica, con il risultato atteso nel commento;
6. avvisi;
7. dettagli richiudibili;
8. riga `Script: …`.

### La prova da fare prima di nascondere

**Chi legge solo la parte visibile, senza aprire nessun blocco, deve arrivare in fondo con tutto installato, configurato e controllato.** Se per riuscirci serve aprire un blocco, quel contenuto va in vista. Nei dettagli stanno solo le spiegazioni e i comandi che servono in caso di problemi, per tornare indietro o per rimuovere.

"Opzionale" non è un motivo per nascondere: un passaggio facoltativo resta in vista, con scritto che è opzionale e a cosa serve. Si nascondono solo le varianti a ciò che la guida fa già da sé (altri limiti, altri percorsi, riga di comando al posto della procedura guidata).

Quando un argomento mescola un'installazione e la sua spiegazione, si divide: il comando in vista, il perché nel blocco. Esempio: `run0-gui` (§8.1) era finito tutto in un blocco "Programmi grafici come root", e chi seguiva i comandi non lo installava.

### Cosa resta sempre visibile

- I comandi da lanciare e i passaggi manuali, anche quelli fuori dagli script: file copiati a mano, voci di menu, impostazioni nelle app, chiavi da mettere in una cartella.
- Le verifiche e le prove da fare una volta dopo l'installazione.
- Le precauzioni per operazioni normali ("prima di un balance spegni lo swapfile").
- I vincoli di ordine ("prima del §10") e i riavvii richiesti.
- Le scelte che cambiano il comando da lanciare o i pacchetti da installare.
- Gli avvisi su perdita di dati, sicurezza o sistema che non si avvia.

### Cosa va nei dettagli

- Perché si fa così, e perché non in un altro modo.
- Cosa fa lo script, passo per passo.
- Varianti a ciò che lo script fa di default, comprese le variabili per ottenerle.
- Problemi noti e rimedi: titolo nella forma `<b>Problema:</b> se …`, con il sintomo ("se in `fstab` manca…"). Senza il "se" sembra un problema che capita a tutti.
- Aggiornamento e disinstallazione.

Una sezione breve, già tutta comando e una o due frasi, resta com'è: niente dettagli per forza.

## Dettagli richiudibili

Un blocco per argomento, con un titolo che dice cosa contiene ("Perché Mesa resta quella di Fedora", non "Note"). Il contenuto sta in una citazione (`>`), che disegna la barra laterale.

**Uno o due argomenti**: blocchi singoli, chiusi.

```markdown
<details>
<summary>Titolo dell'argomento</summary>

> Testo.
>
> Altro paragrafo.

</details>
```

**Da tre argomenti in su**: un gruppo chiuso, con i blocchi interni aperti e il link di ritorno in coda. La riga "Dettagli" riassume gli argomenti.

```markdown
<details id="s6-dettagli">
<summary><b>Dettagli</b>: primo argomento, secondo, terzo</summary>
<dl><dd>

<details open>
<summary>Titolo del primo argomento</summary>

> Testo.

</details>

<sub>*[ritorna ad inizio sezione](#s6-dettagli)*</sub>

</dd></dl>
</details>
```

- Le righe vuote dopo `<summary>`, dopo `<dl><dd>` e prima dei tag di chiusura servono: senza, GitHub non interpreta il Markdown.
- Un solo livello di blocchi dentro il gruppo.
- Tabelle, elenchi e blocchi di codice funzionano dentro la citazione: ogni riga inizia con `>`.
- Prima si accorcia, poi si nasconde: un blocco non è il posto dove lasciare ripetizioni.

## Rimandi

- Ogni `§N.N` nel testo è un link: `[§6](#s6)`. Restano testo semplice solo quelli dentro i blocchi di codice.
- Ogni titolo numerato ha un'ancora breve sulla riga prima, seguita da una riga vuota: `<a id="s16-0-2"></a>`. Punti → trattini, lettere minuscole (`s11-a`). L'indice usa le stesse ancore.
- Ogni titolo numerato finisce con `&nbsp;[↑](#indice)`, attaccato al testo: `## 6. Repository e Codec Multimediali (negativo17)&nbsp;[↑](#indice)`. Con uno spazio normale al posto di `&nbsp;` GitHub cambierebbe l'indirizzo automatico del titolo, e i link esterni già in giro si romperebbero.
- Un rimando punta **sempre alla sezione o al gruppo** (`#s6`, `#s6-dettagli`), mai a un argomento interno: GitHub non apre i blocchi chiusi, e un link verso l'interno porta nel punto sbagliato e va aggiornato a ogni modifica.
- Niente `id` sui blocchi interni.

## Ogni fatto in un solo posto

Il fatto sta nella sezione in cui serve per agire; le altre lo citano in mezza frase con un link. Un avviso necessario per non sbagliare si può ripetere dove si agisce (per esempio "password di sole cifre"), la sua spiegazione no.

## Avvisi

- `> [!WARNING]` per perdita di dati, sicurezza, sistema che non si avvia; `> [!NOTE]` per il resto, con parsimonia.
- Solo al livello principale: mai dentro un blocco richiudibile.

## Stile

- Frasi brevi, un'idea per frase. Prima il fatto, poi la ragione.
- Più di tre elementi o condizioni in una frase: elenco o tabella.
- Celle di tabella brevi: le spiegazioni lunghe vanno nei dettagli.
- Una riga per paragrafo, senza andare a capo a metà frase.
- Niente note di stato ("verificato il…"). Restano i rischi reali e le date dei fatti esterni.

## Controlli

Da lanciare dalla radice del repository dopo ogni parte. Il primo argomento è il file, il secondo il commit con cui confrontarlo:

```bash
python3 -I - README.md HEAD <<'EOF'
import re, subprocess, sys
f, rev = sys.argv[1:3]
new = open(f, encoding="utf-8").read()
old = subprocess.run(["git", "show", f"{rev}:{f}"], capture_output=True, text=True, check=True).stdout
nocode = lambda t: re.sub(r"^[> ]*```.*?^[> ]*```", "", t, flags=re.M | re.S)
slug = lambda h: re.sub(r"[^\w\- ]", "", h.replace("`", "").lower()).replace(" ", "-")
body = nocode(new)
plain = re.sub(r"`[^`\n]*`", "", body)
ids = re.findall(r'\bid="([^"]+)"', plain)
ok = set(ids) | {slug(h) for h in re.findall(r"^#+ (.+)$", body, re.M)}
say = lambda k, v: print(f"{k}: {sorted(set(v)) if v else 'ok'}")
say("link interni rotti", [a for a in re.findall(r"\]\(#([^)]+)\)", plain) if a not in ok])
say("ancore doppie", [i for i in ids if ids.count(i) > 1])
say("ancore dentro un gruppo", [i for g in re.findall(r"<dl><dd>(.*?)</dd></dl>", plain, re.S) for i in re.findall(r'\bid="([^"]+)"', g)])
say("titoli senza freccia", [h for h in re.findall(r"^#{2,4} (\d.*)$", body, re.M) if not re.search(r"\S&nbsp;\[↑\]\(#indice\)$", h)])
say("blocchi non chiusi", [t for t in ("details", "dl", "dd", "summary") if len(re.findall(rf"<{t}[ >]", plain)) != plain.count(f"</{t}>")])
say("§ senza link", re.findall(r"§[\d.]*\d(?:\.[AB])?", re.sub(r"\[[^\]]*\]\([^)]*\)", "", plain)) + re.findall(r"vedi \d+\.\d+", re.sub(r"\[[^\]]*\]\([^)]*\)", "", plain)))
code = lambda t: set(re.findall(r"`([^`\n]+)`", nocode(t)))
say("codice sparito", [c for c in code(old) if c not in new])
stack, titoli = [], []
for l in new.splitlines():
    if "<details" in l: stack.append("")
    if stack and (m := re.search(r"<summary>(.*?)</summary>", l)): stack[-1] = re.sub("<[^>]+>", "", m[1])
    if stack and re.match(r"> ```\w", l) and not stack[-1].startswith("Problema:"): titoli.append(stack[-1])
    if "</details>" in l and stack: stack.pop()
say("blocchi di codice nei dettagli, da giustificare", titoli)
fenced = lambda t: {l.strip("> ") for b in re.findall(r"^[> ]*```[^\n]*\n(.*?)^[> ]*```", t, re.M | re.S) for l in b.splitlines()}
say("righe di comando sparite", fenced(old) - fenced(new) - {""})
EOF
```

"Codice sparito" e "righe di comando sparite" non sono per forza errori: ogni voce va però spiegata, perché un comando, un percorso o una variabile che scompare è di solito un'informazione persa. Lo stesso vale per "blocchi di codice nei dettagli": per ognuno chiediti se è una spiegazione, una variante, un rimedio o una rimozione; se è un passaggio da fare, va in vista. Il controllo non vede i passaggi senza blocco di codice (menu, impostazioni, comandi in riga): quelli si cercano rileggendo.
