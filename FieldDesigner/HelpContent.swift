//
//  HelpContent.swift
//  FieldDesigner
//

import Foundation

/// Elemento di un argomento della guida. Lo stesso contenuto alimenta la guida in linea (`HelpView`) e il manuale
/// PDF (`Manuale/GeneraManuale.swift`, che compila anche questo file): per modificare un testo basta cambiarlo qui.
nonisolated enum HelpBlock {
    /// Sottotitolo all'interno di un argomento.
    case heading(String)
    case paragraph(String)
    case bullets([String])
    /// Elenco numerato di passi.
    case steps([String])
    /// Avvertenza o suggerimento in evidenza.
    case note(String)
    /// Formula, in una riga centrata.
    case formula(String)
    /// Tabella con intestazione; la prima colonna è il nome della riga.
    case table(header: [String], rows: [[String]])
}

nonisolated struct HelpTopic: Identifiable {
    let id: String
    let title: String
    /// Simbolo SF per la guida in linea.
    let symbol: String
    let blocks: [HelpBlock]
}

nonisolated enum HelpContent {
    static let appName = "FieldDesigner"
    static let manualTitle = "Manuale dell'utente"
    static let subtitle = "Linee di campo elettrico e gravitazionale di sorgenti puntiformi e di distribuzioni lineari, superficiali e volumiche"

    static let topics: [HelpTopic] = [
        introduction, firstSteps, views, pointCharges, lineDistributions, surfaceDistributions, volumeDistributions,
        insertion, probe, gravity, knownValues, calculations, animations, tablet, editing, settings, files, physics, shortcuts, troubleshooting
    ]

    // MARK: - Introduzione

    static let introduction = HelpTopic(
        id: "introduzione", title: "Introduzione", symbol: "info.circle",
        blocks: [
            .paragraph("FieldDesigner disegna le linee del campo elettrico generato da cariche puntiformi e da distribuzioni continue di carica, oppure del campo gravitazionale generato da masse, e mostra il valore del campo e del potenziale in qualunque punto. Tutte le grandezze sono in unità del Sistema Internazionale: distanze in metri (m), cariche in coulomb (C) o suoi sottomultipli, campo elettrico in newton su coulomb (N/C); masse in chilogrammi (kg) o multipli, campo gravitazionale in newton su chilogrammo (N/kg)."),
            .paragraph("Si possono combinare liberamente cariche puntiformi, distribuzioni lineari (segmento, anello, filo infinito), superficiali (piano, rettangolo, disco, guscio sferico, toro) e volumiche (sfera piena, cilindro, lastra, parallelepipedo, toro pieno). Le densità sono sempre uniformi; nel campo elettrico il loro segno può essere positivo o negativo, nel campo gravitazionale è sempre positivo. Il selettore Campo della barra degli strumenti passa dall'uno all'altro (vedi Il campo gravitazionale): in questa guida, dove si parla di «carica», nel campo gravitazionale si intende la «massa»."),
            .paragraph("Il programma offre due modi di vedere la stessa scena:"),
            .bullets([
                "2D: sezione piana, cioè le linee di campo sul piano xy, xz o yz alla quota scelta;",
                "3D: vista spaziale prospettica, con camera orbitale, in cui le linee di campo sono tracciate nello spazio."
            ]),
            .paragraph("Nel campo elettrico le linee escono dalle cariche positive e finiscono su quelle negative (o vanno all'infinito); nel campo gravitazionale entrano sempre nelle masse. Dove le linee sono più fitte il campo è più intenso. Il campo è calcolato con formule esatte quando esistono (carica puntiforme, filo, segmento, piano, disco sull'asse, sfera, cilindro, lastra, parallelepipedo, anello) e con quadrature numeriche accurate negli altri casi (disco fuori asse, toro).")
        ])

    // MARK: - Primi passi

    static let firstSteps = HelpTopic(
        id: "primi-passi", title: "Primi passi", symbol: "play.circle",
        blocks: [
            .paragraph("La finestra ha tre parti: la barra laterale a sinistra, con l'elenco di tutto ciò che compone la scena; l'area di disegno al centro; la barra degli strumenti in alto, con i comandi di uso frequente. Un nuovo documento parte vuoto."),
            .paragraph("La barra laterale è divisa in quattro schede, scelte dal selettore in alto, e ogni sezione si può chiudere o riaprire toccando la sua intestazione (sul Mac la freccia compare passandoci sopra con il mouse):"),
            .table(header: ["Scheda", "Contenuto"], rows: [
                ["Scena", "Cariche (o masse) puntiformi, distribuzioni lineari, superficiali e volumiche, distanza fra due sorgenti."],
                ["Calcoli", "Tabelle di valori noti e calcolo dell'orbita circolare, con la preparazione della simulazione."],
                ["Animazioni", "Flusso lungo le linee, carica (o massa) di prova e percorso della sonda."],
                ["Vista", "Unità, numero di linee, aggancio alla griglia, piano di proiezione e sonda."]
            ]),
            .heading("Una prima configurazione: il dipolo"),
            .steps([
                "Nella barra laterale premi Aggiungi (+) e scegli Carica puntiforme > Positiva. Poi ripeti con Negativa. (Nel campo gravitazionale: Massa puntiforme > Massa.)",
                "Nella barra laterale, per ciascuna carica, modifica il valore (nell'unità scelta, per esempio µC) e le coordinate x, y, z.",
                "Le linee di campo compaiono subito nell'area di disegno. Con due cariche uguali e opposte vedi il campo di un dipolo.",
                "Fai click nell'area di disegno con la sonda attiva per leggere il campo in un punto.",
                "Prova a trascinare una carica con il mouse: le linee si ridisegnano mentre la sposti."
            ]),
            .note("Con Annulla (⌘Z) si torna indietro di una modifica alla volta, e con Ripristina (⇧⌘Z) si rifà ciò che è stato annullato. Ogni modifica alle cariche si può annullare."),
            .heading("Barra degli strumenti"),
            .table(header: ["Comando", "Funzione"], rows: [
                ["Campo", "Passa dal campo elettrico a quello gravitazionale e viceversa; ognuno conserva il proprio scenario."],
                ["2D / 3D", "Passa dalla sezione piana alla vista spaziale."],
                ["Sonda", "Con la sonda attiva il click mostra il valore del campo nel punto."],
                ["Sorgenti disattivate", "Mostra in grigio chiaro (o nasconde) le sorgenti disattivate. È utilizzabile solo se almeno una sorgente è disattivata."],
                ["Inserisci", "Sceglie l'elemento da inserire con il mouse; disattiva la sonda."],
                ["Annulla, Ripristina", "Annullano e ripristinano le modifiche (⌘Z e ⇧⌘Z)."],
                ["Cancella tutto", "Elimina tutte le cariche (o masse) e le distribuzioni del campo in uso, dopo una conferma."],
                ["Nascondi sonda", "Toglie il mirino e il pannello dei valori."],
                ["Reimposta vista", "Riporta zoom, posizione e camera ai valori iniziali (⌘0)."],
                ["Guida", "Apre questa guida."],
                ["Dimostrazione", "Avvia una dimostrazione animata delle funzioni principali (vedi sotto)."]
            ]),
            .heading("La dimostrazione animata"),
            .paragraph("Il pulsante Dimostrazione della barra degli strumenti costruisce sulla finestra stessa una scena di prova e ne mostra le funzioni principali, con una didascalia per ogni passo: cariche e dipolo, spostamento, valore della carica, sonda, vista 3D, cubo di orientamento, quota di cariche e sonda, linee del solo piano della sonda, sorgenti disattivate e distribuzioni di carica."),
            .bullets([
                "La dimostrazione usa il campo elettrico: se stavi lavorando con il campo gravitazionale, alla fine si torna a esso. Durante la dimostrazione i comandi della finestra sono bloccati. Con Passo successivo si salta al passo seguente, con Interrompi si termina subito.",
                "La tua scena (cariche o masse, distribuzioni, vista, sonda) viene salvata prima di cominciare e ripristinata alla fine, anche se interrompi.",
                "Le modifiche fatte dalla dimostrazione non entrano nella cronologia di Annulla."
            ])
        ])

    // MARK: - Viste

    static let views = HelpTopic(
        id: "viste", title: "Le viste 2D e 3D", symbol: "cube.transparent",
        blocks: [
            .heading("Vista 2D"),
            .paragraph("La vista piana rappresenta un piano di proiezione, scelto nella barra laterale (sezione Unità e disegno): xy, xz oppure yz. La coordinata perpendicolare al piano è quella indicata alla voce Click sul piano della sezione Sonda (per esempio z = 0 per il piano xy). Le distribuzioni di carica sono disegnate come la loro sezione con quel piano: un anello appare come due punti, una sfera piena come un cerchio, un toro come un anello o come due cerchi."),
            .paragraph("Il comando Osserva da sceglie da quale lato del piano si guarda. Cambiando lato la figura appare speculare, perché l'asse orizzontale si inverte."),
            .table(header: ["Azione", "Effetto"], rows: [
                ["Click sinistro (sonda attiva)", "Mostra il campo nel punto, alla quota scelta."],
                ["Trascinare una carica (o massa) puntiforme", "La sposta nel piano."],
                ["Tasto destro e trascinamento", "Sposta la vista (pan)."],
                ["Rotella o trackpad", "Zoom attorno al puntatore."],
                ["Strumento di inserimento attivo", "Click o trascinamento con il tasto sinistro inseriscono l'elemento scelto."]
            ]),
            .heading("Vista 3D"),
            .paragraph("La vista spaziale mostra gli assi x (rosso), y (verde) e z (blu), un piano di riferimento a quadretti e le linee di campo nello spazio. Con la camera si può girare attorno alla scena e avvicinarsi o allontanarsi."),
            .table(header: ["Azione", "Effetto"], rows: [
                ["Trascinare lo sfondo", "Ruota la camera attorno alla scena."],
                ["Click su una faccia del cubo (in alto a sinistra)", "Guarda la scena da +x, −x, +y, −y, +z o −z, con una breve animazione."],
                ["Trascinare il cubo", "Ruota la camera, come trascinando lo sfondo."],
                ["Click sullo sfondo (sonda attiva)", "Sonda sul piano orizzontale alla quota scelta."],
                ["Trascinare una carica (o massa)", "La sposta nel piano orizzontale alla sua quota."],
                ["⇧ + trascinare una carica (o massa)", "La sposta in verticale (cambia la quota z)."],
                ["Trascinare il mirino della sonda", "Sposta la sonda nel piano orizzontale alla sua quota."],
                ["⇧ + trascinare (sonda attiva)", "Sposta la sonda in verticale."],
                ["Tasto destro e trascinamento", "Sposta il punto osservato (pan)."],
                ["Rotella o trackpad", "Zoom: avvicina o allontana la camera."],
                ["⌘ + trascinare (con uno strumento di inserimento)", "Ruota la camera senza inserire nulla."]
            ]),
            .paragraph("Il cubo di orientamento, in alto a sinistra, ruota insieme alla scena e mostra da che parte si sta guardando: le facce sono rosse per x, verdi per y e blu per z. Cliccando su una faccia la camera si porta su quella direzione, guardando verso il punto osservato e mantenendo la distanza. Dall'alto (+z) e dal basso (−z) l'asse x resta verso destra, come nella vista 2D. Trascinando il cubo con il mouse si ruota la camera, come trascinando lo sfondo; se prendi la camera mentre è in corso l'animazione, questa si interrompe."),
            .note("In 3D le distribuzioni sono disegnate come facce e reticoli trasparenti: dove se ne sovrappongono di più il colore si addensa. La sfera piena è un disco con sfumatura, più pieno di quello del guscio sferico.")
        ])

    // MARK: - Cariche puntiformi

    static let pointCharges = HelpTopic(
        id: "cariche-puntiformi", title: "Cariche puntiformi", symbol: "plus.circle",
        blocks: [
            .paragraph("Dal menu Aggiungi (nella barra laterale) o dallo strumento Inserisci si aggiungono cariche positive e negative. Il valore si digita nell'unità scelta (pC, nC, µC, mC, C) e si può cambiare con le frecce accanto al campo; qualunque numero, anche decimale o negativo, è ammesso. Il segno del valore determina il colore: rosso per le positive, blu per le negative."),
            .paragraph("Nel campo gravitazionale si aggiungono masse (kg, t, kt, Mt, Gt), sempre arancioni e contrassegnate da una «m»; i valori negativi non sono previsti dagli strumenti di inserimento."),
            .paragraph("La posizione si inserisce in coordinate cartesiane (x, y, z) oppure, con il comando Coordinate, in coordinate polari (r, θ) nel piano di proiezione (2D) o sferiche (r, θ, φ) (3D). La posizione resta comunque memorizzata in coordinate cartesiane."),
            .paragraph("Se ci sono esattamente due cariche (o masse) compare la sezione Distanza fra le cariche (o masse), che permette di cambiare la distanza mantenendo il punto medio."),
            .bullets([
                "L'interruttore accanto a ogni carica (o massa) la disattiva senza eliminarla: una sorgente disattivata non genera campo ma resta nello scenario, e si può riattivare in qualunque momento.",
                "Il cestino elimina la carica o la massa (l'operazione si può annullare)."
            ])
        ])

    // MARK: - Distribuzioni lineari

    static let lineDistributions = HelpTopic(
        id: "distribuzioni-lineari", title: "Distribuzioni lineari", symbol: "line.diagonal",
        blocks: [
            .paragraph("Una distribuzione lineare ha densità uniforme λ, in C/m (o nel sottomultiplo scelto per metro); nel campo gravitazionale è una densità di massa, in kg/m (o nel multiplo scelto). Si inserisce dal menu Aggiungi oppure con il mouse, e sono disponibili tre forme."),
            .table(header: ["Forma", "Parametri", "Note"], rows: [
                ["Segmento", "Inizio e Fine (x, y, z)", "Lunghezza finita. Il campo è esatto."],
                ["Anello", "Centro, Normale, raggio R", "La normale è l'asse dell'anello. Il campo fuori dall'asse usa gli integrali ellittici completi."],
                ["Filo infinito", "Punto e Direzione", "Campo radiale E = 2kλ/d, dove d è la distanza dal filo (g = −2Gλ/d nel campo gravitazionale)."]
            ]),
            .paragraph("Dal segno di λ dipende il verso delle linee di campo (nel campo gravitazionale λ è positiva e le linee entrano nella distribuzione). Nella vista 2D un filo che attraversa il piano appare come un punto; un filo parallelo al piano appare come una linea.")
        ])

    // MARK: - Distribuzioni superficiali

    static let surfaceDistributions = HelpTopic(
        id: "distribuzioni-superficiali", title: "Distribuzioni superficiali", symbol: "square.on.square",
        blocks: [
            .paragraph("Una distribuzione superficiale ha densità uniforme σ, in C/m² (in kg/m² nel campo gravitazionale). Le forme disponibili sono cinque."),
            .table(header: ["Forma", "Parametri", "Note"], rows: [
                ["Piano infinito", "Punto e Normale", "Campo uniforme σ/(2ε0), di verso opposto sui due lati."],
                ["Rettangolo", "Centro, Normale, L1, L2", "Formula chiusa con arcotangenti e logaritmi."],
                ["Disco", "Centro, Normale, R", "Formula sull'asse; fuori asse somma di anelli concentrici."],
                ["Guscio sferico", "Centro, R", "Fuori come una carica puntiforme al centro; dentro il campo è nullo."],
                ["Toro", "Centro, Asse, R, r", "R è il raggio maggiore e r quello del tubo, con r minore di R."]
            ]),
            .heading("Il salto del campo attraverso la superficie"),
            .paragraph("Attraversando una superficie carica (o massiva) la componente del campo perpendicolare alla superficie cambia bruscamente di σ/ε0, mentre la componente parallela non cambia. Per questo, su una superficie carica, il campo non ha un valore solo."),
            .note("Se con la sonda ti metti su una superficie carica (o massiva), il pannello mostra i due valori limite, uno per ciascun lato (per esempio lato esterno e lato interno). Questo è il comportamento corretto, non un errore."),
            .heading("Il toro (superficie)"),
            .paragraph("Il toro è la superficie di una ciambella: R è la distanza dall'asse al centro del tubo e r il raggio del tubo. Il programma tiene r al di sotto di R, perché altrimenti la superficie si intersecherebbe. Nella vista 2D la sezione con un piano contenente l'asse è composta da due cerchi; con un piano perpendicolare all'asse è un anello (due circonferenze concentriche).")
        ])

    // MARK: - Distribuzioni volumiche

    static let volumeDistributions = HelpTopic(
        id: "distribuzioni-volumiche", title: "Distribuzioni volumiche", symbol: "cube",
        blocks: [
            .paragraph("Una distribuzione volumica ha densità uniforme ρ, in C/m³ (in kg/m³ nel campo gravitazionale). Nel campo elettrico le linee di campo partono (ρ > 0) o arrivano (ρ < 0) in tutto il volume, quindi nascono da punti all'interno del corpo; nel campo gravitazionale arrivano sempre."),
            .table(header: ["Forma", "Parametri", "Note"], rows: [
                ["Sfera piena", "Centro, R", "Campo esatto (teorema di Gauss): dentro cresce linearmente con la distanza dal centro, E = ρr/(3ε0); fuori è quello di una carica puntiforme."],
                ["Cilindro infinito", "Punto dell'asse, Asse, R", "Campo esatto, radiale rispetto all'asse."],
                ["Lastra", "Punto, Normale, Spessore", "Estensione infinita nel piano; campo lungo la normale, lineare dentro e costante fuori."],
                ["Parallelepipedo", "Centro, Normale, L1, L2, L3", "Formula chiusa. L3 è la dimensione lungo la normale."],
                ["Toro pieno", "Centro, Asse, R, r", "Somma esatta di anelli carichi, calcolata per quadratura (errore dell'ordine di 0,1 %)."]
            ]),
            .paragraph("Il campo di un volume carico (o massivo) è continuo: non ha salti attraversando la superficie del corpo. Nella vista 2D il volume è mostrato come la sua sezione con il piano di proiezione, con riempimento trasparente; il toro pieno può dare due cerchi o un anello, riempiti correttamente."),
            .note("Per le forme infinite (cilindro, lastra) la carica (o massa) totale non è definita: il programma usa una lunghezza di riferimento legata alla scena per stabilire quante linee di campo assegnare a ciascuna distribuzione.")
        ])

    // MARK: - Inserimento con il mouse

    static let insertion = HelpTopic(
        id: "inserimento", title: "Inserire con il mouse", symbol: "cursorarrow.click",
        blocks: [
            .paragraph("Il menu Inserisci, nella barra degli strumenti, sceglie l'elemento da disegnare con il tasto sinistro. Scegliendo un elemento la sonda si disattiva, e premendo la sonda si disattiva l'inserimento. In 2D l'elemento è disposto nel piano di proiezione; in 3D sul piano orizzontale (con z uguale a quella impostata per la sonda)."),
            .table(header: ["Strumento", "Gesto"], rows: [
                ["Carica positiva / negativa (Massa puntiforme)", "Click nel punto desiderato. Trascinare una carica o una massa esistente la sposta."],
                ["Segmento", "Trascina dal primo al secondo estremo."],
                ["Anello", "Click sul centro e trascina fino al raggio."],
                ["Filo infinito", "Click su un punto e trascina nella direzione del filo."],
                ["Rettangolo", "Trascina da un angolo all'angolo opposto."],
                ["Disco, Guscio sferico, Sfera piena", "Click sul centro e trascina fino al raggio."],
                ["Toro, Toro pieno", "Click sul centro e trascina fino al raggio maggiore R; il tubo ha raggio R/3 (si cambia poi nella barra laterale)."],
                ["Parallelepipedo", "Trascina da un angolo all'angolo opposto; la profondità è il lato minore."]
            ]),
            .bullets([
                "Tenendo premuto ⌥ (Opzione) durante il gesto la densità della distribuzione è negativa (solo nel campo elettrico: nel campo gravitazionale ⌥ non ha effetto).",
                "Durante il trascinamento compare un'anteprima tratteggiata.",
                "Con Aggancio alla griglia attivo le posizioni sono arrotondate ai punti della griglia: nella vista 2D i punti sono mostrati quando uno strumento di inserimento è attivo."
            ]),
            .note("Cilindro infinito e lastra si inseriscono dal menu Aggiungi della barra laterale, perché non hanno una dimensione che si possa disegnare trascinando."),
            .paragraph("Dopo l'inserimento la distribuzione compare nella barra laterale, dove si possono modificare con precisione tutti i parametri, la densità e lo stato di attivazione.")
        ])

    // MARK: - Campo gravitazionale

    static let gravity = HelpTopic(
        id: "gravitazionale", title: "Il campo gravitazionale", symbol: "globe",
        blocks: [
            .paragraph("Il selettore Campo, all'inizio della barra degli strumenti, passa dal campo elettrico (Elettrico) a quello gravitazionale (Gravitazionale). Le masse prendono il posto delle cariche, e le distribuzioni, le viste 2D e 3D, le linee di campo, la sonda e le animazioni funzionano nello stesso modo."),
            .formula("g = −G Σ m r / |r|³      Φ = −G Σ m / r      G = 6,6743e-11 N·m²/kg²"),
            .bullets([
                "Le masse sono espresse in kg, t, kt, Mt oppure Gt (stessa posizione dell'unità di carica nel menu Unità e disegno) e sono mostrate in arancione.",
                "Le masse attraggono sempre: non esistono masse negative negli strumenti di inserimento, e le linee di campo entrano nelle masse invece di uscirne.",
                "Il campo g si misura in N/kg, cioè in m/s²; il potenziale gravitazionale Φ in J/kg ed è sempre negativo per le distribuzioni finite (vale zero all'infinito).",
                "Il pannello della sonda mostra |g|, le componenti e Φ. Per i fili, i piani, i cilindri e le lastre infiniti Φ è definito a meno di una costante, come per il potenziale elettrico.",
                "Con la massa di prova l'accelerazione è g, qualunque sia la massa: per questo, nel campo gravitazionale, non si imposta la carica ma soltanto la massa (che serve solo a calcolare la forza m·g e l'energia cinetica)."
            ]),
            .note("Ogni campo conserva il proprio scenario: passando da Elettrico a Gravitazionale e tornando indietro, le cariche che avevi inserito sono ancora al loro posto. Un campo mai usato parte vuoto. Il tipo di campo viene salvato nel file di configurazione.")
        ])

    // MARK: - Valori noti

    static let knownValues = HelpTopic(
        id: "valori-noti", title: "Tabelle di valori noti", symbol: "books.vertical",
        blocks: [
            .paragraph("Per non dover cercare a parte le costanti, il programma contiene tabelle di valori noti, in unità SI, da cui scegliere le grandezze degli elementi della simulazione: particelle, nuclei e ioni nel campo elettrico; Sole, pianeti, satelliti e alcuni oggetti comuni nel campo gravitazionale. Le tabelle cambiano con il selettore Campo."),
            .table(header: ["Dove", "Cosa imposta"], rows: [
                ["Icona a libri accanto al valore di una carica (o massa) puntiforme", "Carica o massa della sorgente, in C o kg, con il segno della particella (per esempio −1,602177e-19 C per l'elettrone)."],
                ["Icona a libri sulla riga di una sfera piena", "Raggio e densità media della sfera, calcolata come carica (o massa) divisa per il volume; la vista si adatta alla sfera."],
                ["Sezione Valori noti, Aggiungi come carica (massa) puntiforme", "Aggiunge una sorgente puntiforme con il valore scelto."],
                ["Sezione Valori noti, Aggiungi come sfera con il suo raggio", "Aggiunge una sfera piena con il raggio e il valore scelti. Le sfere successive sono appoggiate a destra della precedente."],
                ["Icona a libri accanto alla massa di prova", "Massa (nel campo elettrico anche la carica) della particella di prova."],
                ["Velocità tipiche, sotto |v| nella velocità iniziale", "Modulo della velocità iniziale della particella di prova."],
                ["Icona a libri accanto alla distanza", "Distanza fra le due sorgenti (per esempio Terra - Luna)."]
            ]),
            .heading("Particelle, nuclei e ioni (campo elettrico)"),
            .table(header: ["Oggetto", "Carica (C)", "Massa (kg)", "Raggio (m)"], rows: [
                ["Elettrone", "−1,602177e-19", "9,109384e-31", "-"],
                ["Positrone", "1,602177e-19", "9,109384e-31", "-"],
                ["Muone", "−1,602177e-19", "1,883532e-28", "-"],
                ["Protone", "1,602177e-19", "1,672622e-27", "8,414e-16"],
                ["Deuterone", "1,602177e-19", "3,343584e-27", "2,128e-15"],
                ["Particella alfa", "3,204353e-19", "6,644657e-27", "1,679e-15"],
                ["Nucleo di uranio 238", "1,474001e-17", "3,9522e-25", "7,44e-15"],
                ["Ione sodio Na+", "1,602177e-19", "3,8175e-26", "1,02e-10"],
                ["Ione cloro Cl-", "−1,602177e-19", "5,887e-26", "1,81e-10"]
            ]),
            .heading("Corpi celesti e oggetti (campo gravitazionale)"),
            .table(header: ["Corpo", "Massa (kg)", "Raggio medio (m)"], rows: [
                ["Sole", "1,98847e30", "6,957e8"],
                ["Mercurio", "3,3011e23", "2,4397e6"],
                ["Venere", "4,8675e24", "6,0518e6"],
                ["Terra", "5,9722e24", "6,371e6"],
                ["Marte", "6,4171e23", "3,3895e6"],
                ["Giove", "1,8982e27", "6,9911e7"],
                ["Saturno", "5,6834e26", "5,8232e7"],
                ["Urano", "8,681e25", "2,5362e7"],
                ["Nettuno", "1,02413e26", "2,4622e7"],
                ["Plutone", "1,303e22", "1,1883e6"],
                ["Luna", "7,342e22", "1,7374e6"],
                ["Io", "8,9319e22", "1,8216e6"],
                ["Europa", "4,7998e22", "1,5608e6"],
                ["Ganimede", "1,4819e23", "2,6341e6"],
                ["Callisto", "1,0759e23", "2,4103e6"],
                ["Titano", "1,3452e23", "2,5747e6"],
                ["Persona, automobile, ISS", "70; 1500; 4,2e5", "-"]
            ]),
            .bullets([
                "Le velocità tipiche comprendono, per esempio, l'elettrone nell'atomo di idrogeno (2,18769e6 m/s) e le velocità cosmiche della Terra (prima 7,905e3 m/s, di fuga 1,1186e4 m/s). Le distanze comprendono il raggio di Bohr (5,29177e-11 m), le distanze dei pianeti dal Sole, Terra - Luna (3,844e8 m) e i raggi delle orbite della ISS e geostazionaria.",
                "I campi numerici accettano e mostrano la notazione scientifica: 1,6e-19 oppure 1,6E-19 valgono 1,6 × 10 alla meno 19. Fuori dall'intervallo da 1e-4 a 1e7 i valori sono scritti così."
            ]),
            .note("Una sfera inserita da tabella ha densità uniforme pari alla media del corpo: il campo fuori dalla sfera coincide con quello di una sorgente puntiforme, dentro è quello di Gauss (g = 9,82 N/kg sulla superficie della Terra). Le dimensioni di atomi e pianeti sono molto lontane da quelle della vista iniziale: dopo l'inserimento la vista si adatta alla sfera, e il comando Reimposta vista (⌘0) torna a quella iniziale. Se cambi campo dopo aver inquadrato un pianeta, usa Reimposta vista.")
        ])

    // MARK: - Calcoli

    static let calculations = HelpTopic(
        id: "calcoli", title: "Calcoli e simulazioni preparate", symbol: "function",
        blocks: [
            .paragraph("La sezione Calcoli: orbita circolare della barra laterale ricava le grandezze di un'orbita circolare e prepara la simulazione corrispondente. Nel campo gravitazionale è un satellite che gira attorno a un corpo (per esempio la Terra); nel campo elettrico è una carica che gira attorno a una carica fissa di segno opposto (per esempio un elettrone attorno a un protone)."),
            .steps([
                "Scegli il corpo centrale: digita la massa M (o la carica Q) e, nel campo gravitazionale, il raggio R, oppure premi l'icona a libri per prendere i valori da una tabella (Terra, Sole, Giove, protone...).",
                "Inserisci il corpo che orbita: la massa m del satellite (nel campo elettrico anche la carica q, o una particella dalla tabella).",
                "Compila i dati che conosci e lascia vuota la grandezza da calcolare: massa (o carica) del corpo centrale, quota sul suolo, raggio dell'orbita, velocità o periodo. Il programma ricava quelle mancanti con le leggi v² r = G M (per il campo elettrico k |Q q| / m al posto di G M) e T = 2 π r / v. Bastano il corpo centrale e uno fra quota, raggio, velocità e periodo; oppure due fra raggio, velocità e periodo, e si ricava anche la massa del corpo centrale (per esempio la massa della Terra dall'orbita della Luna). Le grandezze ricavate sono elencate sotto la scritta Calcolato. Se si compilano tutti i dati, il programma ne controlla la coerenza (scarto massimo 2%). L'icona a libri propone valori tipici, come l'orbita della ISS o quella geostazionaria; Azzera tutti i campi svuota tutti i dati, compresi corpo centrale e satellite, per ricominciare da zero.",
                "Leggi i risultati, che si aggiornano mentre digiti: velocità, periodo, raggio, velocità angolare, velocità di fuga, accelerazione e forza centripete, energia cinetica e totale.",
                "Premi Prepara la simulazione per costruire la scena, oppure Prepara e avvia per far partire subito il moto."
            ]),
            .formula("v = √(μ / r)      T = 2π √(r³ / μ)      μ = G M  (gravità)      μ = k |Q q| / m  (elettrico)"),
            .paragraph("La velocità di fuga da quel raggio vale √2 volte la velocità orbitale. L'energia totale è negativa, uguale a −½ m v²: il sistema è legato."),
            .heading("Che cosa prepara il programma"),
            .bullets([
                "Sostituisce lo scenario del campo in uso con il corpo centrale al centro (una sfera piena con il raggio e la densità media del corpo, oppure una sorgente puntiforme) e il corpo che orbita, nel punto (r, 0, 0), con velocità tangente verso +y, senza attrito. L'operazione si può annullare con ⌘Z.",
                "Adatta la vista all'orbita: piano xy, visto da +z, con il centro al centro della finestra.",
                "Lascia la particella ferma e pronta (i valori sono nella sezione della massa o carica di prova, e si possono ancora correggere), oppure la avvia. Con Prepara e avvia, in una simulazione corretta il corpo ripassa per il punto di partenza dopo un periodo simulato T. Il pannello della particella mostra la durata di un secondo reale in secondi simulati."
            ]),
            .note("Se i dati non hanno senso, al posto dei risultati compare un avviso: quota o raggio tali da cadere dentro il corpo centrale, valori nulli o negativi, cariche dello stesso segno (che si respingono e non possono orbitare). Le scale molto piccole, come gli atomi, sono ammesse: il programma sceglie da solo il tempo simulato. Nel campo elettrico la simulazione non considera la radiazione dell'elettrone né la meccanica quantistica: è il modello classico di Bohr.")
        ])

    // MARK: - Sonda

    static let probe = HelpTopic(
        id: "sonda", title: "La sonda del campo", symbol: "scope",
        blocks: [
            .paragraph("Con la sonda attiva un click sinistro nell'area di disegno mostra, in un pannello in alto a destra, il valore del campo nel punto. Il pannello riporta:"),
            .bullets([
                "le coordinate (x, y, z) del punto;",
                "il modulo |E| in N/C, con le tre componenti Ex, Ey, Ez (nel campo gravitazionale |g| in N/kg, con gx, gy, gz);",
                "in 2D, anche la direzione del campo nel piano, in gradi, dall'asse orizzontale verso quello verticale;",
                "il potenziale elettrico V nel punto, in volt (nel campo gravitazionale, il potenziale Φ in J/kg)."
            ]),
            .note("Il potenziale di una distribuzione finita vale zero all'infinito. Con distribuzioni infinite (filo, piano, cilindro, lastra) non è possibile: il potenziale è definito a meno di una costante, il pannello lo indica con «relativo» e si pone V = 0 a 1 m dal filo o dall'asse del cilindro, e sul piano o sul piano medio della lastra. Sulle superfici cariche il potenziale è continuo, anche se il campo ha un salto."),
            .paragraph("Il click non può essere preciso al pixel. Per questo nella sezione Sonda della barra laterale si possono digitare le coordinate esatte, e il pulsante Posiziona la sonda nell'origine la porta in (0, 0, 0). La voce Click sul piano fissa la coordinata perpendicolare al piano su cui il click posiziona la sonda (z in 3D e nella proiezione xy, y nella xz, x nella yz)."),
            .heading("Aggancio"),
            .bullets([
                "Il click vicino all'origine del piano porta la sonda esattamente nell'origine.",
                "Con Aggancia la sonda alle figure, un click vicino al bordo di una superficie o di un volume porta la sonda esattamente sul bordo. Tenendo premuto ⌥ durante il click l'aggancio non si applica.",
                "Fili, cariche e masse puntiformi, e i volumi infiniti, non sono agganciabili."
            ]),
            .paragraph("Se il punto sta su una superficie carica (o massiva) il pannello mostra i due limiti del campo, uno per ciascun lato, perché il campo ha lì un salto (vedi Distribuzioni superficiali). I due limiti sono calcolati con un'estrapolazione da piccolissime distanze dalla superficie."),
            .paragraph("Il comando Nascondi sonda, nella barra degli strumenti, toglie il mirino e il pannello. In 3D il mirino si trascina con il mouse: nel piano orizzontale normalmente, in verticale con ⇧.")
        ])

    // MARK: - Animazioni

    static let animations = HelpTopic(
        id: "animazioni", title: "Animazioni sul campo", symbol: "play.circle",
        blocks: [
            .paragraph("Con una distribuzione di cariche (o masse) ferma, tre animazioni aiutano a leggere il campo. Si controllano dalla barra laterale, nelle sezioni Animazioni, e funzionano sia in 2D sia in 3D."),
            .heading("Flusso lungo le linee"),
            .paragraph("L'opzione Punti che scorrono lungo le linee fa muovere piccoli punti arancioni, con una breve scia, lungo ogni linea di campo e nel verso del campo. Si vede subito da dove esce il campo, dove entra e come si dirama."),
            .bullets([
                "Con velocità costante i punti scorrono tutti allo stesso modo e sono equidistanziati: mostrano il verso e la forma delle linee.",
                "Con Velocità dipendente da |E| (|g| nel campo gravitazionale) i punti vanno più veloci dove il campo è più intenso (la velocità è proporzionale alla radice del modulo, limitata a un fattore da 0,15 a 6 rispetto alla media) e si addensano dove è debole: la densità dei punti segue l'inverso della velocità, come in un fluido.",
                "I punti si muovono anche se cambi le sorgenti: le linee e i punti si ricalcolano."
            ]),
            .heading("Carica di prova (massa di prova)"),
            .paragraph("Una piccola carica viene lasciata libera nel campo e si muove secondo F = qE e la legge di Newton (nel campo gravitazionale è una massa di prova, con F = mg: l'accelerazione è g qualunque sia la massa), con traccia, vettore forza F (in viola) e un pannello con tempo, velocità, campo, forza ed energia cinetica in unità SI."),
            .steps([
                "Nella sezione Carica di prova (Massa di prova nel campo gravitazionale) imposta la carica q (con segno; non serve nel campo gravitazionale), la massa m e l'attrito.",
                "Scegli Inserisci > Carica di prova (Massa di prova) e fai click dove vuoi posizionarla. La particella resta ferma e pronta: hai il tempo di impostare i valori. Se trascini, la freccia le dà una velocità iniziale proporzionale alla sua lunghezza; accanto alla freccia compare il valore in m/s.",
                "Correggi, se serve, posizione, velocità, carica, massa e attrito nella barra laterale: la freccia verde mostra la velocità iniziale e si aggiorna mentre digiti.",
                "Premi Avvia (nella barra di riproduzione sopra l'area di disegno, o nella barra laterale) per far partire la simulazione con i valori che hai impostato.",
                "Reset (nella barra di riproduzione o nella barra laterale) riporta la particella alla posizione e alla velocità iniziali, ferma e pronta: puoi cambiare qualche parametro (velocità, carica, massa, attrito, posizione) e premere di nuovo Avvia. Vale in qualunque momento, anche dopo una cattura o una fuga dalla scena.",
                "In alternativa premi Posiziona dalla sonda: la particella si mette nel punto della sonda (le cui coordinate si digitano con precisione), ferma e pronta. La velocità di default è nulla.",
                "La barra di riproduzione, che compare in alto sopra l'area di disegno in qualunque scheda quando c'è una particella o un atomo, ha i comandi Avvia/Pausa, Reset, Ferma (toglie la particella o l'atomo), Linee (nasconde o mostra le linee di campo, come l'interruttore Linee di campo della scheda Vista; restano sorgenti, particella e animazioni) e Tempo, che dimezza o raddoppia la velocità del tempo simulato; su schermi stretti mostra solo le icone. Il pannello in basso a sinistra mostra i valori.",
                "Nel campo gravitazionale le sfere piene sono corpi solidi: la massa di prova che le raggiunge si ferma sulla loro superficie (il pannello indica «Ferma sulla superficie») e non le attraversa. Reset la riporta all'inizio. Una massa posta sul bordo di una sfera, anche con un click poco preciso, parte dalla superficie; una posta più in profondità l'attraversa finché non esce."
            ]),
            .heading("Velocità iniziale precisa"),
            .paragraph("Nella sezione Carica di prova (Massa di prova) la voce Velocità iniziale permette di dare il valore esatto, in m/s. I valori sono legati fra loro: se ne cambi uno, gli altri si aggiornano."),
            .table(header: ["Campo", "Significato"], rows: [
                ["vx, vy, vz", "Componenti della velocità, in m/s. In 2D la componente perpendicolare al piano di proiezione è nulla e non si modifica."],
                ["|v|", "Modulo della velocità. Cambiandolo si mantiene la direzione."],
                ["Angolo (2D)", "Direzione nel piano di proiezione, in gradi, dall'asse orizzontale verso quello verticale (assi del mondo: nel piano xy dall'asse x verso y)."],
                ["Azimut, Elevazione (3D)", "Direzione nello spazio, in gradi: l'azimut è l'angolo nel piano xy da +x verso +y, l'elevazione l'angolo sopra il piano xy."]
            ]),
            .bullets([
                "La velocità impostata si usa quando premi Avvia. Con un posizionamento trascinato, nei campi compaiono i valori che il trascinamento ha dato alla particella, e li puoi poi correggere prima di avviare.",
                "Con Tempo simulato automatico il programma sceglie quanti secondi simulati scorrono in un secondo reale, perché il moto sia ben visibile: il valore appare nel pannello della particella. Spegnendolo puoi fissare il rapporto (per esempio 1 s reale = 0,1 s simulati per vedere il moto al rallentatore). Le grandezze fisiche non cambiano: cambia solo la velocità dell'animazione.",
                "La velocità è sempre in metri al secondo di tempo simulato, non di tempo reale."
            ]),
            .bullets([
                "Il tempo mostrato è quello simulato: il programma lo scala per rendere il moto ben visibile (circa 2 secondi per attraversare un quarto della vista), ma le grandezze sono fisiche.",
                "Con l'attrito la carica perde energia, come in un mezzo viscoso. Senza attrito l'energia totale (cinetica più potenziale) si conserva: la carica rimbalza e curva ma non si ferma.",
                "Con Segue le linee di campo (senza inerzia) la carica scorre sempre lungo la linea di campo, a velocità costante: la traccia coincide con la linea. Con inerzia di solito non coincide, e le due traiettorie si confrontano facilmente.",
                "Se la particella arriva su una carica o massa puntiforme si ferma («catturata»); se si allontana troppo, si ferma («allontanata dalla scena»).",
                "In 2D il moto resta nel piano di proiezione; in 3D è libero nello spazio."
            ]),
            .note("Una carica positiva segue il verso delle linee, una negativa il verso opposto; una massa di prova segue sempre il verso delle linee, cioè va verso le masse. Il passo di integrazione si accorcia vicino alle sorgenti, dove il campo cresce."),
            .heading("Percorso della sonda e grafico"),
            .paragraph("Nella sezione Percorso della sonda si sceglie un segmento (inizio e fine) oppure una circonferenza (centro, raggio, piano). Il percorso è mostrato tratteggiato in verde."),
            .bullets([
                "Percorri con la sonda sposta la sonda lungo il cammino in 6 secondi, mentre il pannello dei valori si aggiorna e un cursore scorre sul grafico.",
                "Solo il grafico mostra subito il campo lungo il cammino, senza muovere la sonda.",
                "Il grafico riporta |E|, Ex, Ey o Ez (|g|, gx, gy o gz nel campo gravitazionale) in funzione della distanza lungo il cammino; con |E| si può usare la scala logaritmica."
            ]),
            .paragraph("Il grafico mostra bene, per esempio, l'andamento 1/r² di una carica puntiforme, il campo nullo dentro un guscio sferico e il salto della componente normale attraversando una superficie carica (o massiva)."),
            .heading("Simulazioni predefinite"),
            .paragraph("Nella scheda Animazioni il pannello Simulazioni predefinite prepara in un colpo solo la scena, la particella di prova, la velocità iniziale e la vista. Si sceglie la simulazione dall'elenco (i comandi di avvio sono nella barra di riproduzione sopra l'area di disegno, e la scheda non cambia da sola), se ne legge la descrizione (con i valori calcolati) e si preme Prepara, per modificare ancora qualche valore prima di Avvia, oppure Prepara e avvia. La scena del campo in uso viene sostituita (si può annullare con ⌘Z). Il corpo centrale resta fermo."),
            .table(header: ["Campo", "Simulazioni"], rows: [
                ["Elettrico", "Atomi con più elettroni: elio (2 elettroni), litio (3) e ione Li+ (2), con gli elettroni che interagiscono fra loro. Atomo di idrogeno nei livelli n = 1, 2 e 3; ioni He+ (n = 1 e 2) e Li2+ (n = 1): orbite circolari del modello di Bohr, con raggio n² a0/Z e velocità Z v1/n, dove a0 = 5,29177e-11 m e v1 = 2,18769e6 m/s. Diffusione di Rutherford: una particella alfa da 5 MeV contro un nucleo d'oro, con deviazione moderata, forte o quasi frontale."],
                ["Gravitazionale", "Satellite a 400 km dalla Terra; satellite geostazionario; Luna attorno alla Terra; Terra attorno al Sole (orbita ellittica di eccentricità 0,0167, dal perielio); cometa di Halley, su un'orbita ellittica con perielio e afelio; fionda gravitazionale, con una sonda che passa vicino a Giove (vista nel sistema di riferimento del pianeta, dove la velocità all'infinito resta uguale e cambia solo la direzione: sommando il moto di Giove si ottiene il guadagno di velocità rispetto al Sole); lancio verticale da terra a 10 km/s (ricade e si ferma sulla superficie) e a 11,2 km/s (supera la velocità di fuga)."]
            ]),
            .heading("Atomi con più elettroni"),
            .paragraph("Nell'elio e nel litio il nucleo (carica +Z) è fermo nell'origine e gli elettroni si muovono nel piano xy, attratti dal nucleo e respinti fra loro; il moto è calcolato con il metodo di Runge-Kutta del quarto ordine. Gli elettroni sono disposti su gusci (2, poi 8), ciascuno su un anello con elettroni equispaziati e in moto antiorario. Un atomo classico puro non sta in piedi, perché gli elettroni cadono sul nucleo: per questo si usa il modello di Kirschbaum e Wilets, in cui ogni elettrone ha un potenziale di Heisenberg (impedisce di avere insieme posizione e quantità di moto troppo piccole rispetto alla costante di Planck) e due elettroni con lo stesso spin hanno un potenziale di Pauli (i colori blu e azzurro indicano i due spin)."),
            .formula("V(r, p) = ξ² / (4 α μ r²) · exp{ α [1 − (r p / ξ)^4] }"),
            .bullets([
                "Il pannello in basso a sinistra mostra il tempo, l'energia totale (in eV) e, quando nota, quella reale: idrogeno −13,6 eV, elio −79,0 eV, litio −203,5 eV. Partendo da una configurazione a gusci il modello dà −80,7 eV per l'elio e −202,5 eV per il litio, scarti di pochi punti percentuali.",
                "Le simulazioni sono stabili: nei controlli numerici elio e Li+ hanno mantenuto i raggi dei loro anelli per 120 periodi dell'anello esterno, il litio per 40. Il moto non si ferma mai: ne vedi le orbite; le nuvole di probabilità si disegnano con il pannello Orbitali atomici.",
                "Il berillio e gli atomi più pesanti non sono offerti perché in questo modello un elettrone dell'anello esterno finisce per essere espulso dall'atomo: servirebbe un calcolo della configurazione di equilibrio, e il risultato resterebbe comunque lontano dalla meccanica quantistica."
            ]),
            .heading("Orbitali atomici"),
            .paragraph("Nel campo elettrico, il pannello Orbitali atomici (scheda Animazioni) disegna la nuvola di probabilità degli elettroni secondo la meccanica quantistica, a differenza delle orbite classiche della simulazione. Si sceglie l'atomo dall'elenco (da 1, idrogeno, a 36, kripton) e si preme Disegna: la scena viene sostituita dal nucleo al centro, con la vista adattata alla scala atomica (si può annullare con ⌘Z). Nascondi toglie la nuvola. L'interruttore Linee di campo del pannello nasconde le linee del campo elettrico del nucleo, che altrimenti si sovrappongono alla nuvola."),
            .bullets([
                "Atomo (orbitali occupati): somma degli orbitali occupati (da 1s fino a 4p, con le eccezioni del cromo e del rame), riempiti secondo la regola di Hund. Ogni orbitale è di tipo idrogenoide con la carica nucleare efficace data dalle regole di Slater; il pannello mostra la configurazione e i valori di Z efficace.",
                "Solo un orbitale: da 1s a 4d, con le diverse orientazioni, per l'atomo scelto. Se l'orbitale è occupato nello stato fondamentale si usa la sua carica efficace di Slater; gli altri sono indicati con (eccitato) e si disegnano con la carica efficace che vedrebbe un elettrone promosso in quell'orbitale. Le zone arancioni e blu hanno funzione d'onda di segno opposto, e la superficie nodale fra loro è quella dove la probabilità è nulla.",
                "In 2D si vede la sezione della densità di probabilità sul piano di proiezione (colore più intenso dove è più probabile trovare l'elettrone, scala logaritmica). In 3D, con il comando Vista 3D del pannello, si sceglie fra la colorazione continua (la densità di probabilità proiettata sullo schermo, con gli stessi colori della sezione 2D: è l'impostazione iniziale) e la nuvola di punti, in cui ogni punto è estratto a caso con la densità di probabilità. Ruotando la camera se ne vede la forma; durante lo zoom e la rotazione la colorazione continua si mostra prima in una versione sfocata e veloce, poi si affina appena ferma. Con tutti gli orbitali occupati, ogni sottostrato ha un colore (1s rosso, 2s arancione, 2p giallo, 3s verde, 3p azzurro-verde, 3d blu, 4s viola, 4p magenta) indicato dalla legenda, mostrata in basso a destra sopra il disegno e nel pannello (per un orbitale singolo la legenda indica i due segni della funzione d'onda), e ciascuno è normalizzato sul proprio massimo, così gli strati interni restano visibili accanto a quelli esterni. Avvicinandosi al nucleo con lo zoom si entra nell'atomo: gli strati più esterni della camera scompaiono e compaiono via via quelli più interni, con forme e colori diversi; i punti lontani dalla camera appaiono più deboli, come in una nebbia, per dare l'idea della profondità. Negli atomi leggeri tutto sta entro pochi raggi di Bohr e l'effetto si vede solo molto vicino al nucleo; negli atomi pesanti gli orbitali interni sono molto più piccoli di quelli esterni e l'effetto è molto più evidente. Cambiando atomo o orbitale scelto, se la nuvola è già mostrata, viene ridisegnata subito."
            ]),
            .note("Sono modelli semplici: per gli atomi è una descrizione classica con correzioni di Bohr e di Heisenberg, non la meccanica quantistica e senza radiazione. Per le orbite e i lanci il programma simula una sola particella di prova nel campo di sorgenti ferme: il rinculo del nucleo d'oro o del Sole non è simulato.")
        ])

    // MARK: - iPad

    static let tablet = HelpTopic(
        id: "ipad", title: "Uso su iPad", symbol: "ipad",
        blocks: [
            .paragraph("La versione per iPad ha le stesse funzioni di quella per Mac. Cambia il modo di dare i comandi che sul Mac usano il tasto destro, la rotella e i tasti modificatori, perché con il tocco non esistono."),
            .table(header: ["Sul Mac", "Su iPad"], rows: [
                ["Click sinistro", "Tocco con un dito (o trascinamento)."],
                ["Tasto destro + trascinare", "Due dita che si spostano: sposta la vista."],
                ["Rotella o trackpad", "Pizzico con due dita: zoom attorno al punto fra le dita. Con un mouse o un trackpad collegati funzionano anche la rotella e lo scorrimento."],
                ["⌥ durante l'inserimento o il click della sonda", "Voce Carica negativa del menu Tocco della barra degli strumenti (solo nel campo elettrico): le distribuzioni inserite hanno densità negativa."],
                ["⇧ + trascinare", "Voce Modifica la quota del menu Tocco: con la voce attiva, trascinare una carica, una massa o la sonda ne cambia la quota z."],
                ["⌘ + trascinare (3D)", "Voce Ruota la camera del menu Tocco (solo in 3D): con uno strumento di inserimento attivo, trascinare ruota la camera invece di inserire."],
                ["Finestra della guida", "Foglio a schermo, con il pulsante Fine."]
            ]),
            .bullets([
                "Se durante un trascinamento con un dito appoggi anche il secondo, il trascinamento viene annullato e inizia lo spostamento o lo zoom: niente viene inserito per errore.",
                "Il cubo di orientamento in 3D si tocca per guardare da una faccia e si trascina per ruotare la camera.",
                "Le voci del menu Tocco restano attive finché non le spegni.",
                "I suggerimenti del mouse (tooltip) non esistono su iPad: le funzioni sono descritte in questa guida."
            ]),
            .note("Con una tastiera collegata le scorciatoie con il tasto ⌘ della barra degli strumenti (Annulla, Ripristina, Reimposta vista) funzionano anche su iPad. I tasti ⌥, ⇧ e ⌘ premuti durante un gesto non sono invece letti: si usano gli interruttori a schermo.")
        ])

    // MARK: - Modifiche

    static let editing = HelpTopic(
        id: "modifiche", title: "Disattivare, annullare, cancellare", symbol: "arrow.uturn.backward",
        blocks: [
            .heading("Disattivare una sorgente"),
            .paragraph("Ogni carica, massa e distribuzione ha un interruttore Attiva nella barra laterale. Una sorgente disattivata non genera campo e le sue linee scompaiono, ma resta nello scenario con i suoi parametri."),
            .paragraph("Le sorgenti disattivate sono disegnate in grigio chiaro, per mostrare che ci sono. Il comando Sorgenti disattivate della barra degli strumenti (accanto alla sonda) le toglie del tutto dal disegno o le fa riapparire in grigio; è utilizzabile solo se almeno una sorgente è disattivata."),
            .heading("Annulla e ripristina"),
            .paragraph("I comandi Annulla (⌘Z) e Ripristina (⇧⌘Z) agiscono su tutte le modifiche a cariche (o masse) e distribuzioni: inserimento, spostamento, cambio di un valore, attivazione, eliminazione. Le modifiche ravvicinate dello stesso tipo (un trascinamento, la digitazione di un valore) contano come un solo passo. Dopo una nuova modifica, ciò che era stato annullato non si può più ripristinare. Si conservano fino a 200 passi."),
            .heading("Cancella tutto"),
            .paragraph("Il comando Cancella tutto elimina tutte le cariche (o masse) e le distribuzioni del campo in uso, dopo una richiesta di conferma. Lo scenario dell'altro campo non viene toccato. L'operazione si può comunque annullare con ⌘Z.")
        ])

    // MARK: - Impostazioni

    static let settings = HelpTopic(
        id: "impostazioni", title: "Unità e disegno", symbol: "slider.horizontal.3",
        blocks: [
            .paragraph("La sezione Unità e disegno della barra laterale controlla come si inseriscono e si disegnano i dati."),
            .table(header: ["Voce", "Significato"], rows: [
                ["Unità di carica (Unità di massa)", "pC, nC, µC, mC o C; nel campo gravitazionale kg, t, kt, Mt o Gt. Cambia l'unità in cui si digitano e si leggono cariche (o masse) e densità; i valori salvati restano in coulomb o in kg."],
                ["Linee (carica maggiore)", "Numero di linee di campo per la sorgente più intensa (da 4 a 64). Le altre ne hanno in proporzione alla loro carica o massa. In 3D il numero è raddoppiato."],
                ["Aggancio alla griglia", "Nessuno, Automatico (il passo si adatta allo zoom) oppure Passo fisso (con il passo in metri). Vale per l'inserimento e per lo spostamento di cariche e masse, con qualunque strumento (anche con la sonda attiva). I punti di aggancio si vedono con uno strumento di inserimento attivo e mentre sposti una carica; mentre posizioni o trascini una carica compaiono un cerchio e le coordinate del punto in cui cadrà."],
                ["Piano di proiezione", "Solo in 2D: xy, xz o yz."],
                ["Osserva da", "Solo in 2D: il lato del piano da cui si guarda."],
                ["Valori delle distanze sugli assi", "Solo in 3D: mostra o nasconde i valori numerici sugli assi."],
                ["Solo le linee del piano della sonda", "Solo in 3D: mostra soltanto le linee di campo che giacciono nel piano z = quota della sonda. Sono le stesse della sezione 2D sul piano xy, per cui, guardando da +z, le due viste coincidono."]
            ]),
            .paragraph("Per aumentare il dettaglio o ridurre il tempo di calcolo, regola il numero di linee. Con molte distribuzioni di grandi dimensioni più linee richiedono più tempo.")
        ])

    // MARK: - File

    static let files = HelpTopic(
        id: "file", title: "Salvare e aprire", symbol: "folder",
        blocks: [
            .paragraph("Nella barra laterale i pulsanti Salva configurazione e Apri configurazione scrivono e leggono un file JSON con tutte le cariche (o masse) e le distribuzioni del campo in uso (posizioni in metri, cariche in coulomb o masse in kg), il numero di linee, l'unità e il tipo di campo."),
            .bullets([
                "Il file è un testo leggibile: si può aprire in un editor, ma una modifica manuale richiede attenzione ai nomi dei campi.",
                "I file salvati con versioni precedenti, senza distribuzioni lineari, superficiali o volumiche e senza tipo di campo (sono elettrici), si aprono correttamente.",
                "Lo stato di attivazione di ogni sorgente è salvato; nei file più vecchi, che non lo riportano, le sorgenti risultano attive.",
                "La vista (zoom, camera) e la sonda non fanno parte della configurazione.",
                "Si salva lo scenario del campo in uso: quello dell'altro campo non è nel file."
            ])
        ])

    // MARK: - Fisica

    static let physics = HelpTopic(
        id: "fisica", title: "Note fisiche e numeriche", symbol: "function",
        blocks: [
            .paragraph("Il campo elettrico si basa sulla legge di Coulomb. La costante è k = 1/(4π ε0) = 8,9875517923 × 10⁹ N·m²/C². Il campo gravitazionale ha la stessa forma, con k sostituita da −G (G = 6,6743e-11 N·m²/kg²) e le cariche dalle masse: nelle formule che seguono basta porre k → −G, q → m, E → g, ε0 → −1/(4πG) (per esempio un filo di densità λ ha g = −2Gλ/d, rivolto verso il filo). Il campo di più sorgenti è la somma dei campi di ciascuna (principio di sovrapposizione)."),
            .formula("E = k q r / |r|³        (carica puntiforme)      V = k q / r"),
            .table(header: ["Distribuzione", "Campo"], rows: [
                ["Filo infinito, densità λ", "E = 2kλ/d, radiale"],
                ["Piano infinito, densità σ", "E = σ/(2ε0) = 2πkσ, perpendicolare al piano"],
                ["Guscio sferico, raggio R", "Fuori: come q = 4πR²σ al centro; dentro: zero"],
                ["Sfera piena, densità ρ", "Fuori: come q = (4/3)πR³ρ al centro; dentro: ρr/(3ε0)"],
                ["Cilindro infinito, raggio R", "Fuori: ρR²/(2ε0 d); dentro: ρd/(2ε0)"],
                ["Lastra di spessore s", "Dentro: ρz/ε0; fuori: ρs/(2ε0) costante"],
                ["Anello, disco, toro", "Somma di anelli: formula chiusa con gli integrali ellittici completi K ed E"]
            ]),
            .heading("Come sono tracciate le linee"),
            .paragraph("Le linee sono ottenute integrando la direzione del campo con il metodo di Runge-Kutta del quarto ordine, con un passo che si adatta alla distanza dalla sorgente più vicina. Dalle sorgenti da cui il campo esce partono le linee in avanti; dove il campo entra (sorgenti negative, oppure tutte le masse nel campo gravitazionale) si integra all'indietro, e le linee risultano comunque orientate nel verso del campo."),
            .paragraph("Le linee si fermano quando entrano in una sorgente di segno opposto (nel campo gravitazionale, in una massa), quando escono dall'area di calcolo o quando raggiungono un punto in cui il campo è nullo (un punto di equilibrio). Le linee di sorgenti diverse non si incrociano."),
            .heading("Simmetrie"),
            .paragraph("I punti di partenza delle linee sono scelti in modo da rispettare le simmetrie della distribuzione (rotazioni e riflessioni), per cui figure simmetriche danno disegni simmetrici. Il numero di linee di una distribuzione è vicino a quello richiesto, ma può differire un poco perché la costruzione simmetrica richiede multipli di 4 punti."),
            .note("Un punto di equilibrio instabile (per esempio il centro di un anello) può far deviare da una parte o dall'altra le poche linee che vi passano esattamente: è una separatrice, e la scelta del lato dipende da minime differenze numeriche.")
        ])

    // MARK: - Scorciatoie

    static let shortcuts = HelpTopic(
        id: "scorciatoie", title: "Scorciatoie da tastiera e mouse", symbol: "keyboard",
        blocks: [
            .table(header: ["Comando", "Azione"], rows: [
                ["⌘Z", "Annulla l'ultima modifica."],
                ["⇧⌘Z", "Ripristina la modifica annullata."],
                ["⌘0", "Reimposta zoom, posizione e camera."],
                ["⌘?", "Apre la guida."],
                ["Click o trascinamento con Carica di prova (Massa di prova)", "Posiziona e lancia la carica o massa di prova."],
                ["⌥ durante l'inserimento", "La nuova distribuzione ha densità negativa (solo nel campo elettrico)."],
                ["⌥ durante il click della sonda", "Disattiva l'aggancio alle figure."],
                ["⇧ + trascinare (3D)", "Sposta una carica, una massa o la sonda in verticale."],
                ["⌘ + trascinare (3D, strumento di inserimento attivo)", "Ruota la camera."],
                ["Tasto destro + trascinare", "Sposta la vista (pan)."],
                ["Rotella o trackpad", "Zoom."]
            ])
        ])

    // MARK: - Problemi

    static let troubleshooting = HelpTopic(
        id: "problemi", title: "Domande frequenti", symbol: "questionmark.circle",
        blocks: [
            .heading("Non vedo nessuna linea di campo"),
            .paragraph("Controlla che ci sia almeno una sorgente attiva e con carica (o massa) diversa da zero, e che sia selezionato il campo giusto: ogni campo ha il proprio scenario. Se nella scena c'è solo una distribuzione in cui il campo è nullo (per esempio solo il guscio sferico e guardi dall'interno) non ci sono linee da mostrare."),
            .heading("Nella vista 2D vedo solo una parte della distribuzione"),
            .paragraph("La vista piana mostra la sezione delle distribuzioni con il piano alla quota scelta (voce Click sul piano della sezione Sonda). Cambia la quota o il piano di proiezione, oppure passa alla vista 3D per vedere la figura intera."),
            .heading("La sorgente è in grigio chiaro"),
            .paragraph("È disattivata. Riattivala con l'interruttore nella barra laterale; il comando Sorgenti disattivate della barra degli strumenti sceglie se mostrarle in grigio o nasconderle."),
            .heading("Sulla superficie il campo ha due valori"),
            .paragraph("È corretto: attraverso una superficie carica (o massiva) la componente normale del campo salta di σ/ε0 (4πGσ nel campo gravitazionale). Il pannello della sonda mostra i due limiti."),
            .heading("Il disegno è lento"),
            .paragraph("Riduci il numero di linee nella sezione Unità e disegno. I calcoli sono eseguiti in parallelo sui core disponibili, ma le scene con molte sorgenti o con distribuzioni toroidali sono più onerose."),
            .heading("Ho cancellato tutto per errore"),
            .paragraph("Premi Annulla (⌘Z): lo scenario precedente viene ripristinato.")
        ])
}
