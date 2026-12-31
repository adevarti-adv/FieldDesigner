# Stile dei manuali dell'utente

Questo documento descrive impostazione, stile e procedura di produzione del manuale PDF di FieldDesigner, perché
tutti i manuali dei miei progetti abbiano lo stesso aspetto e la stessa struttura. I valori numerici sono quelli
usati dal generatore (`Manuale/main.swift`): per un nuovo progetto si copia quel file e si cambiano solo i dati
indicati nella sezione «Cosa cambiare in un nuovo progetto».

## 1. Principio: una sola fonte per guida in linea e manuale

Il contenuto si scrive **una volta sola**, in un file Swift (`HelpContent.swift`), come dati strutturati. Da lì
derivano:

- la **guida in linea** dell'app (`HelpView.swift`, menu Aiuto, ⌘?);
- il **manuale PDF**, generato da uno script (`Manuale/genera.sh` → `Manuale/main.swift`).

Così guida e manuale non si possono contraddire, e per aggiornare il manuale basta modificare il testo e rilanciare
lo script. Il PDF si rigenera **ogni volta che cambia `HelpContent.swift`**.

### Modello dei contenuti

```swift
enum HelpBlock {
    case heading(String)                          // sottotitolo dentro un argomento
    case paragraph(String)                        // paragrafo di testo
    case bullets([String])                        // elenco puntato
    case steps([String])                          // elenco numerato (procedura)
    case note(String)                             // riquadro di avvertenza o precisazione
    case formula(String)                          // formula centrata, in corsivo
    case table(header: [String], rows: [[String]])// tabella con intestazione
}
struct HelpTopic { id, title, symbol, blocks: [HelpBlock] }   // un argomento = un capitolo
enum HelpContent { appName, manualTitle, subtitle, topics: [HelpTopic] }
```

`HelpContent.swift` deve essere **autosufficiente** (solo `Foundation`): lo script lo compila insieme a `main.swift`
senza il resto del progetto. Le dichiarazioni vanno marcate `nonisolated` se il progetto usa l'isolamento
`MainActor` di default.

## 2. Struttura del documento

1. **Copertina** (senza piè di pagina): nome dell'applicazione, titolo «Manuale dell'utente», sottotitolo
   descrittivo, data (mese e anno) in basso.
2. **Indice**: «Indice», un elenco numerato degli argomenti con puntini di guida e numero di pagina a destra.
3. **Argomenti**, numerati «1.  Titolo», in questo ordine tipico:

   | Posizione | Argomento |
   |---|---|
   | 1 | Introduzione (che cosa fa il programma, unità e convenzioni, panoramica) |
   | 2 | Primi passi (finestra, un esempio guidato, barra degli strumenti) |
   | 3… | Funzioni, dalla più usata alla più specialistica (una per argomento) |
   | penultimi | Note tecniche o teoriche (formule, metodi numerici) |
   | penultimo | Scorciatoie da tastiera e mouse |
   | ultimo | Domande frequenti (problemi comuni, ciascuno con titolo e risposta) |

Regole di impaginazione:

- ogni argomento comincia a metà pagina o più in basso solo se resta almeno **un terzo di pagina**; altrimenti va a
  pagina nuova;
- un titolo non resta mai solo in fondo alla pagina (si sposta alla pagina seguente se mancano meno di ~60 pt
  dopo di lui);
- le tabelle ripetono l'intestazione quando proseguono sulla pagina successiva, e non si spezzano nella prima riga;
- note e formule non si spezzano fra due pagine.

## 3. Pagina

| Elemento | Valore |
|---|---|
| Formato | A4 verticale, 595,28 × 841,89 pt |
| Margini | sinistro e destro 64 pt, alto 70 pt, basso 72 pt |
| Larghezza del testo | 467,28 pt |
| Piè di pagina | filetto grigio sopra il testo; a sinistra «Nome app – Manuale dell'utente», a destra il numero di pagina; Arial 8,5 pt, grigio secondario |
| Numerazione | dalla copertina (che non la mostra) in poi |
| Metadati PDF | titolo «Nome app – Manuale dell'utente», autore, oggetto = sottotitolo |

## 4. Carattere e dimensioni

**Solo Arial** (`ArialMT`, `Arial-BoldMT`, `Arial-ItalicMT`); lo script termina con un errore se non sono
installati. Interlinea del testo corrente: **1,38** volte il corpo.

| Elemento | Carattere | Corpo | Note |
|---|---|---|---|
| Nome app (copertina) | Arial Bold | 40 pt | colore d'accento |
| Titolo «Manuale dell'utente» | Arial Bold | 24 pt | colore testo |
| Sottotitolo (copertina) | Arial | 13 pt | grigio, larghezza 80 % |
| Titolo «Indice» | Arial Bold | 22 pt | |
| Titolo di argomento | Arial Bold | 19 pt | colore d'accento; spazio prima 22 pt, dopo 10 pt |
| Sottotitolo (`heading`) | Arial Bold | 12,5 pt | spazio prima 10 pt, dopo 5 pt |
| Paragrafo | Arial | 10,5 pt | spazio dopo 8 pt |
| Elenchi | Arial | 10,5 pt | rientro 20 pt; punto «•» o numero «1.» in colore d'accento (numero in grassetto); 3 pt fra le voci, 5 pt dopo l'elenco |
| Riquadro (`note`) | Arial | 10 pt | vedi sotto |
| Formula | Arial Italic | 11,5 pt | centrata |
| Tabella | Arial | 9,5 pt | prima colonna e intestazione in grassetto |
| Voci dell'indice | Arial | 11 pt | |
| Piè di pagina | Arial | 8,5 pt | grigio secondario |

## 5. Colori

| Uso | Valore (RGB 0–1 o grigio) |
|---|---|
| Testo | grigio 0,08 |
| Testo secondario (sottotitolo, data, piè di pagina, puntini) | grigio 0,40 |
| Accento (titoli di argomento, nome app, puntatori degli elenchi) | rosso 0,10 · verde 0,28 · blu 0,62 |
| Intestazione di tabella | grigio 0,90 |
| Filetti (tabelle, piè di pagina) | grigio 0,75 |
| Riquadro `note`: sfondo | 1,00 · 0,95 · 0,82 |
| Riquadro `note`: barra laterale | 0,93 · 0,60 · 0,10 |

## 6. Blocchi

- **Paragrafo**: testo allineato a sinistra (bandiera), senza sillabazione né rientro di prima riga.
- **Elenco puntato / numerato**: per voci brevi e parallele; la procedura passo-passo usa sempre l'elenco numerato
  (`steps`), con una frase all'imperativo per voce.
- **Riquadro (`note`)**: sfondo crema, barra arancione di 3,5 pt a sinistra, margine interno 12 pt. Per
  avvertenze, eccezioni o precisazioni che il lettore non deve perdere; al massimo una o due per argomento.
- **Formula**: una riga centrata in corsivo, scritta in testo semplice (`E = k q r / |r|³`), senza composizione
  matematica. Pedici e apici solo se esistono in Arial (vedi sezione 7).
- **Tabella**: intestazione su fondo grigio, righe separate da filetti sottili, nessun bordo verticale. Le colonne
  hanno la larghezza naturale del contenuto; se non c'è spazio, la prima colonna (i nomi) non supera il 30 % e le
  altre si dividono il resto in proporzione. Si usa per elenchi «nome → significato» e per i confronti; non per
  testo continuo.

## 7. Convenzioni di scrittura

- **Lingua**: italiano, forma impersonale o seconda persona singolare («premi», «scegli»), tono diretto e
  concreto. Frasi brevi; un concetto per paragrafo.
- **Nomi dell'interfaccia** (pulsanti, menu, sezioni) scritti **esattamente come appaiono nell'app**, con le
  iniziali maiuscole come lì, senza virgolette: «premi Aggiungi», «sezione Unità e disegno». Per un percorso di
  menu si usa «>»: «Inserisci > Carica di prova».
- **Termini fra virgolette caporali** «così» per etichette di stato o citazioni di messaggi dell'app.
- **Unità** del Sistema Internazionale, con il simbolo dopo uno spazio (`2,5 µC`, `8,99 × 10⁹ N·m²/C²`).
  Numeri decimali con la virgola.
- **Struttura di ogni argomento**: una frase che dice a che cosa serve la funzione; poi come si usa (passi o
  tabella); poi eccezioni e dettagli (riquadro). Gli argomenti operativi vengono prima di quelli teorici.
- **Struttura delle domande frequenti**: titolo = il sintomo con le parole dell'utente («Non vedo nessuna linea di
  campo»); sotto, la causa e il rimedio in uno o due paragrafi.
- **Estensioni di funzione**: quando una funzione ha varianti (per esempio campo elettrico / gravitazionale) il
  testo comune usa la forma «carica (o massa)» e un argomento apposito spiega le corrispondenze.

### Caratteri non presenti in Arial

Arial non contiene i simboli dei tasti del Mac né gli apici/pedici non comuni. Nel testo sorgente si possono usare
ugualmente (nell'app si vedono bene); lo script li **sostituisce a parole nel PDF**:

| Nel testo | Nel PDF |
|---|---|
| `⌘` | `Cmd+` (es. `Cmd+Z`) |
| `⇧⌘` | `Maiusc+Cmd+` |
| `⇧` | `Maiusc` |
| `⌥` / `⌥ (Opzione)` | `Opzione` |
| `⁹` | `^9` |

All'avvio lo script segnala con «ATTENZIONE: caratteri non presenti in Arial: …» ogni altro carattere privo di
glifo (per esempio `⁻`). In quel caso si riscrive il testo con caratteri esistenti (`e-11`, `^-11`, ecc.) finché
compare «Tutti i caratteri sono in Arial». Sono invece disponibili in Arial: lettere greche (λ σ ρ ε θ φ π Φ),
`²`, `³`, `·`, `×`, `−`, `°`, `µ`, `≥`, `≤`, `∑`, `√`, `→`, `∞`.

## 8. Procedura di produzione

1. Modificare `HelpContent.swift` (testo, argomenti, tabelle).
2. Eseguire `Manuale/genera.sh` (compila `main.swift` + `HelpContent.swift` con `swiftc` e produce il PDF):

   ```sh
   cd Manuale && ./genera.sh
   ```

3. Controllare l'avviso sui caratteri e il numero di pagine stampato.
4. Aprire il PDF e verificare: copertina, indice con i numeri giusti, titoli non orfani, tabelle intere, assenza
   di caratteri sostitutivi.
5. Ricostruire l'app (la guida in linea usa lo stesso file).

Il generatore fa **due passate**: la prima su un file temporaneo per conoscere la pagina di ogni argomento, la
seconda per scrivere il PDF con l'indice completo. Non servono librerie esterne: solo `Foundation`, `CoreGraphics`
e `CoreText` (macOS).

File del progetto:

```
Manuale/
  genera.sh                    # compila e lancia il generatore
  main.swift                   # impaginazione (stile descritto qui)
  Manuale <App>.pdf            # risultato (si versiona insieme al codice)
  Stile del manuale.md         # questo documento
<App>/HelpContent.swift        # contenuto (unica fonte)
<App>/HelpView.swift           # guida in linea (stesso contenuto)
```

## 9. Cosa cambiare in un nuovo progetto

1. Copiare `Manuale/main.swift` e `Manuale/genera.sh` nella cartella `Manuale/` del nuovo progetto, e questo
   documento accanto a essi.
2. In `genera.sh`: il percorso di `HelpContent.swift` e il nome del PDF.
3. In `main.swift` solo questi punti, e nient'altro (così l'aspetto resta identico):
   - nome dell'autore in `makeContext` (`kCGPDFContextAuthor`);
   - data in copertina (`"Dicembre 2026"`);
   - nome del file di uscita predefinito;
   - eventuale lista di sostituzioni in `pdfText` se il progetto usa altri simboli non presenti in Arial.
4. Scrivere `HelpContent.swift` con `appName`, `manualTitle` («Manuale dell'utente»), `subtitle` e `topics`,
   seguendo l'ordine degli argomenti della sezione 2.
5. Verificare che `Arial`, `Arial Bold` e `Arial Italic` siano installati (per default su macOS lo sono).

Se serve un cambiamento di stile valido per tutti i manuali (corpo, colori, margini), si modifica **questo
documento e `main.swift` insieme**, e lo si riporta negli altri progetti.

## 10. Lista di controllo prima di consegnare un manuale

- [ ] «Tutti i caratteri sono in Arial» nell'output dello script.
- [ ] Copertina senza piè di pagina; indice con i numeri di pagina corretti.
- [ ] Argomenti nell'ordine: introduzione, primi passi, funzioni, note tecniche, scorciatoie, domande frequenti.
- [ ] I nomi di pulsanti e menu coincidono con quelli dell'app.
- [ ] Nessuna tabella spezzata male, nessun titolo solo in fondo alla pagina.
- [ ] Le scorciatoie elencate nel manuale funzionano davvero nell'app.
- [ ] Data della copertina aggiornata; PDF rigenerato dopo l'ultima modifica a `HelpContent.swift`.
