//
//  ContentView.swift
//  FieldDesigner
//
//  Created by Antonio De Varti on 30/12/2026.
//

import SwiftUI
import UniformTypeIdentifiers

/// Schede della barra laterale, per uso.
enum SidebarTab: String, CaseIterable, Identifiable {
    case scene, calculations, animations, view

    var id: Self { self }

    var title: String {
        switch self {
        case .scene: "Scena"
        case .calculations: "Calcoli"
        case .animations: "Animazioni"
        case .view: "Vista"
        }
    }
}

struct ContentView: View {
    @State private var scene = FieldScene()
    @State private var isExporting = false
    @State private var isImporting = false
    @State private var isConfirmingClear = false
    @State private var errorMessage: String?
    @State private var demo = DemoRunner()
    // Scheda della barra laterale e pannelli chiusi (per titolo).
    @State private var sidebarTab = SidebarTab.scene
    @State private var collapsedPanels: Set<String> = ["Animazioni: flusso lungo le linee", "Animazioni: percorso della sonda"]
    // Simulazione predefinita scelta, una per campo.
    @State private var orbitalZ = 7
    @State private var orbitalSelection = OrbitalSelection.atom
    @State private var electricPresetID = SimulationPreset.electric[0].id
    @State private var gravityPresetID = SimulationPreset.gravitational[0].id
    // Dati del calcolo dell'orbita circolare, uno per campo.
    @State private var gravityOrbit = OrbitCalculation.standard(for: .gravitational)
    @State private var electricOrbit = OrbitCalculation.standard(for: .electric)
    @State private var gravityInputs = OrbitInputs.standard(for: .gravitational)
    @State private var electricInputs = OrbitInputs.standard(for: .electric)
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #else
    @State private var help = HelpPresenter.shared
    #endif

    var body: some View {
        // Durante la dimostrazione animata la finestra è bloccata e sopra compare la didascalia.
        ZStack(alignment: .bottom) {
            mainContent
                .disabled(demo.isRunning)
            if demo.isRunning {
                DemoOverlay(demo: demo)
            }
        }
    }

    private var mainContent: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 260, ideal: 300)
        } detail: {
            detail
        }
        .fileExporter(isPresented: $isExporting,
                      document: FieldConfigurationDocument(content: scene.configuration),
                      contentType: .json,
                      defaultFilename: "Configurazione \(scene.sourcePlural)") { result in
            if case .failure(let error) = result {
                errorMessage = "Salvataggio non riuscito: \(error.localizedDescription)"
            }
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json]) { result in
            load(result)
        }
        .confirmationDialog("Cancellare tutte le \(scene.sourcePlural) e le distribuzioni?",
                            isPresented: $isConfirmingClear, titleVisibility: .visible) {
            Button("Cancella tutto", role: .destructive) { scene.removeAll() }
            Button("Annulla", role: .cancel) {}
        } message: {
            Text("Potrai recuperarle con Annulla (⌘Z).")
        }
        #if !os(macOS)
        .sheet(isPresented: $help.isShown) {
            NavigationStack {
                HelpView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Fine") { help.isShown = false }
                        }
                    }
            }
        }
        #endif
        .alert("Errore", isPresented: Binding(get: { errorMessage != nil },
                                              set: { if !$0 { errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    /// Area di disegno (2D o 3D) con i comandi della vista.
    private var detail: some View {
        @Bindable var scene = scene
        return Group {
            switch scene.viewMode {
            case .planar: FieldCanvasView(scene: scene)
            case .spatial: FieldCanvas3DView(scene: scene)
            }
        }
        // Grafico del campo lungo il cammino della sonda e dati della carica di prova.
        .overlay(alignment: .bottom) {
            if !scene.pathSamples.isEmpty { PathPlotPanel(scene: scene) }
        }
        .overlay(alignment: .top) {
            PlaybackBar(scene: scene)
        }
        .overlay(alignment: .bottomTrailing) {
            OrbitalLegendOverlay(scene: scene)
        }
        .overlay(alignment: .bottomLeading) {
            ParticleReadout(scene: scene)
        }
        .overlay(alignment: .bottomLeading) {
            AtomReadout(scene: scene)
        }
        .navigationTitle(scene.model.name)
        #if os(macOS)
        .navigationSubtitle(interactionHint)
        #else
        // Prima di iOS 26 non esiste il sottotitolo della barra: il suggerimento sta in una riga sopra l'area di disegno.
        .safeAreaInset(edge: .top, spacing: 0) {
            Text(interactionHint)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(.bar)
        }
        #endif
        .toolbar {
            ToolbarItem {
                Picker("Campo", selection: Binding(get: { scene.fieldKind }, set: { scene.switchField(to: $0) })) {
                    ForEach(FieldKind.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .help("Campo elettrico (cariche) o gravitazionale (masse): ognuno conserva il proprio scenario")
            }
            ToolbarItem {
                Picker("Visualizzazione", selection: $scene.viewMode) {
                    ForEach(ViewMode.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .help("Passa dalla sezione piana (2D) alla vista spaziale (3D)")
            }
            ToolbarItemGroup {
                // Sonda e inserimento si escludono a vicenda: il click sinistro fa una cosa sola alla volta.
                // Scegliere un elemento da inserire disattiva la sonda; premere la sonda disattiva l'inserimento.
                Toggle(isOn: Binding(get: { scene.tool == .probe },
                                     set: { if $0 { scene.tool = .probe } })) {
                    Label("Sonda", systemImage: EditTool.probe.systemImage)
                }
                .toggleStyle(.button)
                #if !os(macOS)
                .labelStyle(.titleAndIcon)
                #endif
                .help("Sonda: il click mostra il valore del campo nel punto")

                // Accanto alla sonda. Sempre presente (così non sparisce quando la barra si ridisegna);
                // attivo solo se c'è almeno una sorgente disattivata.
                Toggle(isOn: $scene.showsDisabledSources) {
                    Label("Sorgenti disattivate", systemImage: scene.showsDisabledSources ? "circle.dashed" : "circle.slash")
                }
                .toggleStyle(.button)
                .disabled(!scene.hasDisabledSources)
                .help(scene.hasDisabledSources
                      ? "Sorgenti disattivate: mostrate in grigio chiaro (premi per toglierle dal disegno)"
                      : "Nessuna sorgente disattivata")

                Menu {
                    Picker("Inserisci", selection: Binding(get: { scene.tool }, set: { scene.tool = $0 })) {
                        ForEach(scene.fieldKind == .electric ? [EditTool.positive, .negative] : [EditTool.positive]) { tool in
                            Label(tool.title(for: scene.fieldKind),
                                  systemImage: tool.systemImage).tag(tool)
                        }
                        Divider()
                        ForEach([EditTool.segment, .ring, .infiniteLine]) { tool in
                            Label(tool.title, systemImage: tool.systemImage).tag(tool)
                        }
                        Divider()
                        ForEach([EditTool.rectangle, .disc, .sphere, .torus]) { tool in
                            Label(tool.title, systemImage: tool.systemImage).tag(tool)
                        }
                        Divider()
                        ForEach([EditTool.ball, .box, .torusVolume]) { tool in
                            Label(tool.title, systemImage: tool.systemImage).tag(tool)
                        }
                        Divider()
                        Label(EditTool.testCharge.title(for: scene.fieldKind), systemImage: EditTool.testCharge.systemImage)
                            .tag(EditTool.testCharge)
                    }
                    .pickerStyle(.inline)
                } label: {
                    // Con un elemento scelto il menu ne mostra il nome; con la sonda attiva resta "Inserisci".
                    if scene.tool == .probe {
                        Label("Inserisci", systemImage: "plus.square.dashed")
                    } else {
                        Label(scene.tool.title(for: scene.fieldKind), systemImage: scene.tool.systemImage)
                    }
                }
                .help("Scegli l'elemento da inserire con il click sinistro (disattiva la sonda)")
            }
            #if os(macOS)
            ToolbarItemGroup {
                Button {
                    scene.undo()
                } label: {
                    Label("Annulla", systemImage: "arrow.uturn.backward")
                }
                .disabled(!scene.canUndo)
                .keyboardShortcut("z", modifiers: .command)
                .help("Annulla l'ultima modifica a \(scene.sourcePlural) e distribuzioni (⌘Z)")
                Button {
                    scene.redo()
                } label: {
                    Label("Ripristina", systemImage: "arrow.uturn.forward")
                }
                .disabled(!scene.canRedo)
                .keyboardShortcut("z", modifiers: [.command, .shift])
                .help("Ripristina la modifica annullata (⇧⌘Z)")
                Button {
                    isConfirmingClear = true
                } label: {
                    Label("Cancella tutto", systemImage: "trash")
                }
                .disabled(scene.isEmpty)
                .help("Cancella tutte le \(scene.sourcePlural) e le distribuzioni")
            }
            ToolbarItemGroup {
                Button {
                    scene.probe = nil
                } label: {
                    Label("Nascondi sonda", systemImage: "eye.slash")
                }
                .disabled(scene.probe == nil)
                Button {
                    scene.resetView()
                } label: {
                    Label("Reimposta vista", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
                }
                .keyboardShortcut("0", modifiers: .command)
                .help("Reimposta zoom, posizione e camera (⌘0)")
                Button {
                    showHelp()
                } label: {
                    Label("Guida", systemImage: "questionmark.circle")
                }
                .help("Apre la guida in linea (⌘?)")
                Button {
                    demo.start(on: scene)
                } label: {
                    Label("Dimostrazione", systemImage: "play.rectangle")
                }
                .help("Dimostrazione animata delle funzioni principali (la tua scena viene ripristinata alla fine)")
                #if os(macOS)
                Button {
                    NSApplication.shared.terminate(nil)
                } label: {
                    Label("Esci", systemImage: "power")
                }
                .help("Chiude FieldDesigner (⌘Q)")
                #endif
            }
            #else
            // Su iPad le icone da sole sono troppo piccole e vicine: azioni con nome e raggruppate in menu.
            ToolbarItem {
                Menu {
                    if scene.fieldKind == .electric {
                        Toggle(isOn: $scene.touchNegative) { Label("Carica negativa", systemImage: "minus.circle") }
                    }
                    Toggle(isOn: $scene.touchVertical) { Label("Modifica la quota", systemImage: "arrow.up.and.down") }
                    if scene.viewMode == .spatial {
                        Toggle(isOn: $scene.touchRotate) { Label("Ruota la camera", systemImage: "rotate.3d") }
                    }
                } label: {
                    Label("Tocco", systemImage: "hand.tap")
                }
            }
            ToolbarItem {
                Button { scene.undo() } label: { Label("Annulla", systemImage: "arrow.uturn.backward") }
                    .disabled(!scene.canUndo)
            }
            ToolbarItem {
                Button { scene.redo() } label: { Label("Ripristina", systemImage: "arrow.uturn.forward") }
                    .disabled(!scene.canRedo)
            }
            ToolbarItem {
                Menu {
                    Button { scene.resetView() } label: {
                        Label("Reimposta vista", systemImage: "arrow.up.left.and.down.right.magnifyingglass")
                    }
                    Button { scene.probe = nil } label: { Label("Nascondi sonda", systemImage: "eye.slash") }
                        .disabled(scene.probe == nil)
                    Button { demo.start(on: scene) } label: { Label("Dimostrazione", systemImage: "play.rectangle") }
                    Button { showHelp() } label: { Label("Guida", systemImage: "questionmark.circle") }
                    Divider()
                    Button(role: .destructive) { isConfirmingClear = true } label: {
                        Label("Cancella tutto", systemImage: "trash")
                    }
                    .disabled(scene.isEmpty)
                } label: {
                    Label("Altro", systemImage: "ellipsis.circle")
                }
            }
            #endif
        }
    }

    // MARK: - Simulazioni predefinite

    private var presetPanel: some View {
        let kind = scene.fieldKind
        let presets = SimulationPreset.presets(for: kind)
        let selection = kind == .electric ? $electricPresetID : $gravityPresetID
        let preset = presets.first { $0.id == selection.wrappedValue } ?? presets[0]
        return panel(.animations, "Simulazioni predefinite") {
            Picker("Simulazione", selection: selection) {
                ForEach(presets) { Text($0.title).tag($0.id) }
            }
            Text(preset.summary)
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                Button("Prepara") { preset.prepare(in: scene, run: false) }
                    .help("Sostituisce lo scenario di questo campo con la simulazione, pronta per Avvia (si può annullare con ⌘Z)")
                Button("Prepara e avvia") { preset.prepare(in: scene, run: true) }
            }
            if scene.particle != nil || scene.atom != nil {
                Label("Simulazione pronta: Avvia, Reset e Ferma sono nella barra sopra l'area di disegno.", systemImage: "play.circle")
                    .font(.caption)
                    .foregroundStyle(.tint)
            }
        }
    }

    // MARK: - Orbitali atomici

    private var orbitalPanel: some View {
        panel(.animations, "Orbitali atomici") {
            Picker("Atomo", selection: $orbitalZ) {
                ForEach(1...OrbitalAtom.maxZ, id: \.self) { z in
                    Text("\(z) – \(OrbitalAtom.symbol(z: z)) – \(OrbitalAtom.elementName(z: z))").tag(z)
                }
            }
            .onChange(of: orbitalZ) { redrawOrbitals(force: false) }
            Picker("Mostra", selection: $orbitalSelection) {
                Text("Atomo (orbitali occupati)").tag(OrbitalSelection.atom)
                ForEach(Orbital.all) { orbital in
                    let occupied = OrbitalAtom.isOccupied(orbital, z: orbitalZ)
                    Text("Solo \(orbital.name)" + (occupied ? "" : " (eccitato)")).tag(OrbitalSelection.single(orbital))
                }
            }
            .onChange(of: orbitalSelection) { redrawOrbitals(force: false) }
            Toggle("Linee di campo", isOn: $scene.showsFieldLines)
                .help("Mostra o nasconde le linee del campo elettrico del nucleo, per vedere meglio gli orbitali")
            Picker("Vista 3D", selection: $scene.orbitalStyle) {
                ForEach(OrbitalStyle.allCases) { Text($0.title).tag($0) }
            }
            .help("Come si disegna l'orbitale in 3D: colorazione continua come nella sezione 2D, oppure nuvola di punti")
            if let display = scene.orbitalDisplay, !display.legend.isEmpty {
                // Legenda dei colori: un colore per ogni sottolivello.
                HStack(spacing: 8) {
                    ForEach(display.legend, id: \.label) { entry in
                        HStack(spacing: 3) {
                            Circle().fill(OrbitalPalette.swiftUIColor(entry.color)).frame(width: 9, height: 9)
                            Text(entry.label).font(.caption)
                        }
                    }
                }
            }
            if let display = scene.orbitalDisplay {
                Text(display.summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack {
                Button("Disegna") { redrawOrbitals(force: true) }
                    .help("Sostituisce lo scenario con il nucleo e la nuvola di probabilità degli orbitali (si può annullare con ⌘Z). In 2D si vede la sezione sul piano di proiezione, in 3D la nuvola di punti")
                Button("Nascondi") { scene.hideOrbitals() }
                    .disabled(!scene.orbitalsActive)
                if scene.orbitalsActive, scene.orbitalDisplay == nil {
                    ProgressView().controlSize(.small)
                }
            }
        }
    }

    /// Ridisegna gli orbitali con la scelta corrente: se già mostrati, a ogni cambio di scelta; altrimenti solo con Disegna.
    private func redrawOrbitals(force: Bool) {
        guard force || scene.orbitalsActive else { return }
        scene.setUpOrbitals(z: orbitalZ, selection: orbitalSelection)
    }

    // MARK: - Calcoli: orbita circolare

    private var orbitInputs: Binding<OrbitInputs> {
        scene.fieldKind == .electric ? $electricInputs : $gravityInputs
    }

    private var orbit: Binding<OrbitCalculation> {
        scene.fieldKind == .electric ? $electricOrbit : $gravityOrbit
    }

    /// Valori tipici della grandezza data nel calcolo dell'orbita.
    private func orbitTypicalValues(for given: OrbitCalculation.Given) -> [ReferenceQuantity] {
        guard scene.fieldKind == .gravitational else { return [] }
        switch given {
        case .altitude:
            return [ReferenceQuantity("ISS", 4.08e5), ReferenceQuantity("Satelliti GPS", 2.02e7),
                    ReferenceQuantity("Orbita geostazionaria", 3.5786e7), ReferenceQuantity("Luna", 3.763e8)]
        case .radius:
            return [ReferenceQuantity("Orbita radente alla Terra", 6.371e6),
                    ReferenceQuantity("Orbita geostazionaria", 4.2164e7), ReferenceQuantity("Luna", 3.844e8)]
        case .period:
            return [ReferenceQuantity("90 minuti", 5400), ReferenceQuantity("Giorno siderale", 86164.1),
                    ReferenceQuantity("Mese siderale (Luna)", 2.3606e6)]
        }
    }

    private var orbitSection: some View {
        let kind = scene.fieldKind
        let electric = kind == .electric
        let calculation = orbit
        let inputs = orbitInputs
        return panel(.calculations, "Calcoli: orbita circolare") {
            Text(electric ? "Compila i dati che conosci e lascia vuota la grandezza da calcolare (carica centrale, raggio, velocità o periodo). Poi il programma prepara la simulazione."
                          : "Compila i dati che conosci e lascia vuota la grandezza da calcolare (massa del corpo centrale, quota, raggio, velocità o periodo). Poi il programma prepara la simulazione.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(electric ? "Carica centrale" : "Corpo centrale").font(.subheadline.weight(.semibold))
            HStack {
                optionalField(electric ? "Q" : "M", value: inputs.strength, unit: electric ? "C" : "kg")
                objectMenu(ReferenceTables.groups(for: kind), help: "Valori noti del corpo centrale") { object in
                    inputs.strength.wrappedValue = object.strength(for: kind)
                    calculation.centralRadius.wrappedValue = object.radius ?? 0
                }
            }
            if !electric {
                numberField("R", value: calculation.centralRadius, unit: "m")
            }
            Text(electric ? "Carica che orbita" : "Satellite").font(.subheadline.weight(.semibold))
            HStack {
                numberField("m", value: calculation.orbiterMass, unit: "kg")
                if electric {
                    objectMenu(ReferenceTables.groups(for: kind), help: "Carica e massa di una particella nota") { object in
                        calculation.orbiterMass.wrappedValue = object.mass
                        calculation.orbiterCharge.wrappedValue = object.charge
                    }
                }
            }
            if electric {
                numberField("q", value: calculation.orbiterCharge, unit: "C")
            }
            Text("Orbita").font(.subheadline.weight(.semibold))
            if !electric {
                HStack {
                    optionalField("h", value: inputs.altitude, unit: "m")
                    quantityMenu(orbitTypicalValues(for: .altitude), unit: "m", help: "Valori tipici") { inputs.altitude.wrappedValue = $0 }
                }
            }
            HStack {
                optionalField("r", value: inputs.radius, unit: "m")
                let typical = orbitTypicalValues(for: .radius)
                if !typical.isEmpty {
                    quantityMenu(typical, unit: "m", help: "Valori tipici") { inputs.radius.wrappedValue = $0 }
                }
            }
            optionalField("v", value: inputs.speed, unit: "m/s")
            HStack {
                optionalField("T", value: inputs.period, unit: "s")
                let typical = orbitTypicalValues(for: .period)
                if !typical.isEmpty {
                    quantityMenu(typical, unit: "s", help: "Valori tipici") { inputs.period.wrappedValue = $0 }
                }
            }
            Button("Azzera tutti i campi") {
                inputs.wrappedValue = OrbitInputs()
                calculation.centralRadius.wrappedValue = 0
                calculation.orbiterMass.wrappedValue = 0
                if electric { calculation.orbiterCharge.wrappedValue = 0 }
            }
            .help("Svuota tutti i campi del calcolo, compresi corpo centrale e satellite, per ricominciare da zero")
            switch inputs.wrappedValue.resolve(calculation.wrappedValue) {
            case .failure(let problem):
                Text(problem.message).font(.callout).foregroundStyle(.orange)
            case .success(let resolved):
                let solved = resolved.calculation
                if !resolved.computed.isEmpty {
                    Text("Calcolato: " + resolved.computed.joined(separator: ", "))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tint)
                }
                orbitResults(solved, electric: electric)
            }
        }
    }

    @ViewBuilder
    private func orbitResults(_ calculation: OrbitCalculation, electric: Bool) -> some View {
        let strengthText = SmartNumberFormat().format(calculation.centralStrength)
        Text("\(electric ? "Carica centrale" : "Massa centrale"): \(strengthText) \(electric ? "C" : "kg")")
            .font(.caption.monospacedDigit())
        switch calculation.solve() {
            case .failure(let problem):
                Text(problem.message).font(.callout).foregroundStyle(.orange)
            case .success(let result):
                let format = SmartNumberFormat()
                VStack(alignment: .leading, spacing: 2) {
                    Text("Velocità: \(format.format(result.speed)) m/s (\(format.format(result.speed * 3.6)) km/h)")
                        .fontWeight(.semibold)
                    Text("Periodo: \(durationText(result.period)) (\(format.format(result.period)) s)")
                    Text("Raggio dell'orbita: \(format.format(result.radius)) m")
                    if !electric { Text("Quota sul suolo: \(format.format(result.altitude)) m") }
                    Text("Velocità angolare: \(format.format(result.angularSpeed)) rad/s")
                    Text("\(electric ? "Velocità di liberazione" : "Velocità di fuga") da qui: \(format.format(result.escapeSpeed)) m/s")
                    Text("Accelerazione centripeta: \(format.format(result.acceleration)) m/s²")
                    Text("Forza centripeta: \(format.format(result.force)) N")
                    Text("Energia cinetica: \(format.format(result.kineticEnergy)) J")
                    Text("Energia totale: \(format.format(result.totalEnergy)) J")
                }
                .font(.caption.monospacedDigit())
                .textSelection(.enabled)
                HStack {
                    Button("Prepara la simulazione") { scene.setUpOrbit(calculation, run: false) }
                        .help("Sostituisce lo scenario di questo campo con il corpo centrale e il corpo in orbita, pronto per Avvia (si può annullare con ⌘Z)")
                    Button("Prepara e avvia") { scene.setUpOrbit(calculation, run: true) }
                }
            if scene.particle != nil || scene.atom != nil {
                Label("Simulazione pronta: Avvia, Reset e Ferma sono nella barra sopra l'area di disegno.", systemImage: "play.circle")
                    .font(.caption)
                    .foregroundStyle(.tint)
            }
            }
    }

    /// Testo di una voce delle tabelle di valori noti: nome, carica o massa e, se noto, il raggio.
    private func objectLabel(_ object: ReferenceObject) -> String {
        let format = SmartNumberFormat()
        let unit = scene.fieldKind == .electric ? "C" : "kg"
        var text = "\(object.name): \(format.format(object.strength(for: scene.fieldKind))) \(unit)"
        if let radius = object.radius { text += ", R = \(format.format(radius)) m" }
        return text
    }

    /// Menu a tendina con una tabella di valori noti, a gruppi; `action` riceve la voce scelta.
    private func objectMenu(_ groups: [ReferenceGroup], help: String,
                            action: @escaping (ReferenceObject) -> Void) -> some View {
        Menu {
            ForEach(groups) { group in
                Section(group.title) {
                    ForEach(group.objects) { object in
                        Button(objectLabel(object)) { action(object) }
                    }
                }
            }
        } label: {
            Image(systemName: "books.vertical")
        }
        .menuIndicator(.hidden)
        .fixedSize()
        .help(help)
    }

    /// Menu a tendina con velocità o distanze tipiche; `action` riceve il valore in unità SI.
    private func quantityMenu(_ items: [ReferenceQuantity], unit: String, help: String,
                              action: @escaping (Double) -> Void) -> some View {
        Menu {
            ForEach(items) { item in
                Button("\(item.name): \(SmartNumberFormat().format(item.value)) \(unit)") { action(item.value) }
            }
        } label: {
            Image(systemName: "books.vertical")
        }
        .menuIndicator(.hidden)
        .fixedSize()
        .help(help)
    }

    /// Campo numerico compatto per una coordinata, con la sua unità (m o °).
    private func coordinateField(_ label: String, _ value: Binding<Double>, unit: String) -> some View {
        HStack(spacing: 2) {
            Text(label)
                .foregroundStyle(.secondary)
            TextField(label, value: value, format: SmartNumberFormat())
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.trailing)
                .frame(minWidth: 38)
            Text(unit)
                .foregroundStyle(.secondary)
        }
    }

    /// Binding agli elementi di un elenco dello scenario, cercati per identificatore a ogni lettura. A differenza di
    /// `ForEach($elenco)` non vanno in errore (indice fuori dai limiti) se l'elemento viene tolto mentre la vista
    /// lo legge ancora, ad esempio con "Cancella tutto": in quel caso restituiscono l'ultimo valore noto.
    private func safeBindings<T: Identifiable>(_ keyPath: ReferenceWritableKeyPath<FieldScene, [T]>) -> [Binding<T>] {
        scene[keyPath: keyPath].map { element in
            let id = element.id
            var lastKnown = element
            return Binding(
                get: {
                    if let current = scene[keyPath: keyPath].first(where: { $0.id == id }) {
                        lastKnown = current
                    }
                    return lastKnown
                },
                set: { newValue in
                    if let index = scene[keyPath: keyPath].firstIndex(where: { $0.id == id }) {
                        scene[keyPath: keyPath][index] = newValue
                    }
                })
        }
    }

    /// Pulsante cestino per eliminare un elemento dallo scenario.
    private func deleteButton(_ action: @escaping () -> Void) -> some View {
        Button(role: .destructive, action: action) {
            Image(systemName: "trash")
        }
        .buttonStyle(.borderless)
        .help("Elimina")
    }

    /// Riga con titolo e tre campi x, y, z (cartesiane) di un vettore.
    private func vectorRow(_ title: String, _ vector: Binding<Vec3>, unit: String = "m") -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                coordinateField("x", vector.x, unit: unit)
                coordinateField("y", vector.y, unit: unit)
                coordinateField("z", vector.z, unit: unit)
            }
            .font(.caption)
        }
    }

    /// Righe di coordinate di una sorgente nel sistema scelto; la posizione resta memorizzata in cartesiane.
    @ViewBuilder
    private func coordinateRow(for position: Binding<Vec3>) -> some View {
        if !scene.usesRadialCoordinates {
            coordinateField("x", position.x, unit: "m")
            coordinateField("y", position.y, unit: "m")
            coordinateField("z", position.z, unit: "m")
        } else if scene.viewMode == .planar {
            // Polari (r, θ) nel piano di proiezione scelto; la coordinata normale al piano resta cartesiana.
            let plane = scene.projectionPlane
            coordinateField("r", component(position, { $0.polar(in: plane).r }) { p, v in
                p = p.settingPolar(radius: max(v, 0), theta: p.polar(in: plane).theta, in: plane)
            }, unit: "m")
            coordinateField("θ", component(position, { $0.polar(in: plane).theta }) { p, v in
                p = p.settingPolar(radius: p.polar(in: plane).r, theta: v, in: plane)
            }, unit: "°")
            coordinateField(plane.normal.name, component(position, { $0[plane.normal] }) { p, v in
                p[plane.normal] = v
            }, unit: "m")
        } else {
            coordinateField("r", component(position, { $0.spherical.r }) { p, v in
                let s = p.spherical
                p = Vec3(sphericalRadius: max(v, 0), theta: s.theta, phi: s.phi)
            }, unit: "m")
            coordinateField("θ", component(position, { $0.spherical.theta }) { p, v in
                let s = p.spherical
                p = Vec3(sphericalRadius: s.r, theta: v, phi: s.phi)
            }, unit: "°")
            coordinateField("φ", component(position, { $0.spherical.phi }) { p, v in
                let s = p.spherical
                p = Vec3(sphericalRadius: s.r, theta: s.theta, phi: v)
            }, unit: "°")
        }
    }

    /// Binding a una singola coordinata derivata (es. r o θ) di una posizione cartesiana.
    private func component(_ position: Binding<Vec3>,
                           _ read: @escaping (Vec3) -> Double,
                           _ write: @escaping (inout Vec3, Double) -> Void) -> Binding<Double> {
        Binding(get: { read(position.wrappedValue) },
                set: { newValue in
                    var p = position.wrappedValue
                    write(&p, newValue)
                    position.wrappedValue = p
                })
    }

    /// Pannello a scomparsa della barra laterale: compare solo nella sua scheda e si chiude toccando l'intestazione.
    @ViewBuilder
    private func panel<Content: View>(_ tab: SidebarTab, _ title: String,
                                      @ViewBuilder content: () -> Content) -> some View {
        if sidebarTab == tab {
            Section(title, isExpanded: Binding(
                get: { !collapsedPanels.contains(title) },
                set: { if $0 { collapsedPanels.remove(title) } else { collapsedPanels.insert(title) } })) {
                content()
            }
        }
    }

    private var sidebar: some View {
        @Bindable var scene = scene
        return List {
            panel(.scene, "Sorgenti") {
                Picker("Coordinate", selection: $scene.usesRadialCoordinates) {
                    Text("Cartesiane").tag(false)
                    Text(scene.viewMode == .planar ? "Polari (r, θ) nel piano \(scene.projectionPlane.title)"
                                                   : "Sferiche (r, θ, φ)").tag(true)
                }
                if scene.sources.isEmpty {
                    Text(scene.fieldKind == .electric ? "Nessuna carica: usa il menu + (Aggiungi)"
                                                      : "Nessuna massa: usa il menu + (Aggiungi)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                ForEach(safeBindings(\.sources), id: \.wrappedValue.id) { $source in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Circle()
                                .fill(chargeColor(source.strength, enabled: source.isEnabled, gravitational: scene.fieldKind == .gravitational))
                                .frame(width: 10, height: 10)
                            Text(scene.model.sourceName)
                            // Valore qualsiasi (anche decimale o negativo) nell'unità scelta; salvato in C.
                            let scaled = scaledBinding($source.strength, unit: scene.chargeUnit)
                            TextField(scene.model.sourceName, value: scaled,
                                      format: SmartNumberFormat())
                                .textFieldStyle(.roundedBorder)
                                .multilineTextAlignment(.trailing)
                                .frame(minWidth: 60)
                            Text(scene.unitSymbol)
                                .foregroundStyle(.secondary)
                            Stepper("", value: scaled, step: 1)
                                .labelsHidden()
                            objectMenu(ReferenceTables.groups(for: scene.fieldKind),
                                       help: scene.fieldKind == .electric
                                       ? "Carica di una particella o di uno ione noti"
                                       : "Massa di un corpo celeste o di un oggetto noti") { object in
                                $source.strength.wrappedValue = object.strength(for: scene.fieldKind)
                            }
                            Toggle("Attiva", isOn: $source.isEnabled)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.mini)
                                .help("Attiva o disattiva: se disattivata non genera campo, ma resta nello scenario")
                            let sourceID = source.id
                            deleteButton { scene.sources.removeAll { $0.id == sourceID } }
                        }
                        // Posizione nel sistema di coordinate scelto; la quota z conta nella vista 3D.
                        HStack(spacing: 6) {
                            coordinateRow(for: $source.position)
                        }
                        .font(.caption)
                    }
                }
                .onDelete { scene.sources.remove(atOffsets: $0) }
            }
            panel(.scene, "Distribuzioni lineari") {
                if scene.lineCharges.isEmpty {
                    Text("Nessuna distribuzione: usa il menu + (Aggiungi)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                ForEach(safeBindings(\.lineCharges), id: \.wrappedValue.id) { $line in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Circle()
                                .fill(chargeColor(line.density, enabled: line.isEnabled, gravitational: scene.fieldKind == .gravitational))
                                .frame(width: 10, height: 10)
                            Text(line.shape.title)
                            Spacer()
                            // L'identificatore si legge prima: `line` è un binding dentro `scene.lineCharges`,
                            // leggerlo mentre l'array viene modificato viola l'accesso esclusivo.
                            Toggle("Attiva", isOn: $line.isEnabled)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.mini)
                                .help("Attiva o disattiva: se disattivata non genera campo, ma resta nello scenario")
                            let lineID = line.id
                            deleteButton { scene.lineCharges.removeAll { $0.id == lineID } }
                        }
                        // Densità lineare λ nell'unità scelta per metro; salvata in C/m.
                        HStack {
                            Text("λ")
                            TextField("Densità", value: scaledBinding($line.density, unit: scene.chargeUnit),
                                      format: SmartNumberFormat())
                                .textFieldStyle(.roundedBorder)
                                .multilineTextAlignment(.trailing)
                                .frame(minWidth: 60)
                            Text("\(scene.unitSymbol)/m")
                                .foregroundStyle(.secondary)
                        }
                        switch line.shape {
                        case .segment:
                            vectorRow("Inizio", $line.start)
                            vectorRow("Fine", $line.end)
                        case .ring:
                            vectorRow("Centro", $line.start)
                            vectorRow("Normale", $line.direction, unit: "")
                            HStack(spacing: 6) {
                                coordinateField("R", $line.radius, unit: "m")
                            }
                            .font(.caption)
                        case .infiniteLine:
                            vectorRow("Punto", $line.start)
                            vectorRow("Direzione", $line.direction, unit: "")
                        }
                    }
                }
                .onDelete { scene.lineCharges.remove(atOffsets: $0) }
            }
            panel(.scene, "Distribuzioni superficiali") {
                if scene.surfaceCharges.isEmpty {
                    Text("Nessuna distribuzione: usa il menu + (Aggiungi)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                ForEach(safeBindings(\.surfaceCharges), id: \.wrappedValue.id) { $surface in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Circle()
                                .fill(chargeColor(surface.density, enabled: surface.isEnabled, gravitational: scene.fieldKind == .gravitational))
                                .frame(width: 10, height: 10)
                            Text(surface.shape.title)
                            Spacer()
                            Toggle("Attiva", isOn: $surface.isEnabled)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.mini)
                                .help("Attiva o disattiva: se disattivata non genera campo, ma resta nello scenario")
                            let surfaceID = surface.id
                            deleteButton { scene.surfaceCharges.removeAll { $0.id == surfaceID } }
                        }
                        // Densità superficiale σ nell'unità scelta per m²; salvata in C/m².
                        HStack {
                            Text("σ")
                            TextField("Densità", value: scaledBinding($surface.density, unit: scene.chargeUnit),
                                      format: SmartNumberFormat())
                                .textFieldStyle(.roundedBorder)
                                .multilineTextAlignment(.trailing)
                                .frame(minWidth: 60)
                            Text("\(scene.unitSymbol)/m²")
                                .foregroundStyle(.secondary)
                        }
                        switch surface.shape {
                        case .plane:
                            vectorRow("Punto", $surface.center)
                            vectorRow("Normale", $surface.normal, unit: "")
                        case .rectangle:
                            vectorRow("Centro", $surface.center)
                            vectorRow("Normale", $surface.normal, unit: "")
                            HStack(spacing: 6) {
                                coordinateField("L1", $surface.width, unit: "m")
                                coordinateField("L2", $surface.height, unit: "m")
                            }
                            .font(.caption)
                        case .disc:
                            vectorRow("Centro", $surface.center)
                            vectorRow("Normale", $surface.normal, unit: "")
                            HStack(spacing: 6) {
                                coordinateField("R", $surface.radius, unit: "m")
                            }
                            .font(.caption)
                        case .sphere:
                            vectorRow("Centro", $surface.center)
                            HStack(spacing: 6) {
                                coordinateField("R", $surface.radius, unit: "m")
                            }
                            .font(.caption)
                        case .torus:
                            vectorRow("Centro", $surface.center)
                            vectorRow("Asse", $surface.normal, unit: "")
                            HStack(spacing: 6) {
                                coordinateField("R", $surface.radius, unit: "m")
                                coordinateField("r", $surface.height, unit: "m")
                            }
                            .font(.caption)
                            Text("R: raggio maggiore · r: raggio del tubo (minore di R)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete { scene.surfaceCharges.remove(atOffsets: $0) }
            }
            panel(.scene, "Distribuzioni volumiche") {
                if scene.volumeCharges.isEmpty {
                    Text("Nessuna distribuzione: usa il menu + (Aggiungi)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                ForEach(safeBindings(\.volumeCharges), id: \.wrappedValue.id) { $volume in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Circle()
                                .fill(chargeColor(volume.density, enabled: volume.isEnabled, gravitational: scene.fieldKind == .gravitational))
                                .frame(width: 10, height: 10)
                            Text(volume.shape.title)
                            Spacer()
                            if volume.shape == .ball {
                                let ballID = volume.id
                                objectMenu(ReferenceTables.objectsWithRadius(for: scene.fieldKind),
                                           help: "Raggio e densità media di un corpo noto (la vista si adatta alla sfera)") { object in
                                    scene.applyReference(object, toBall: ballID)
                                }
                            }
                            Toggle("Attiva", isOn: $volume.isEnabled)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.mini)
                                .help("Attiva o disattiva: se disattivata non genera campo, ma resta nello scenario")
                            let volumeID = volume.id
                            deleteButton { scene.volumeCharges.removeAll { $0.id == volumeID } }
                        }
                        // Densità volumica ρ nell'unità scelta per m³; salvata in C/m³.
                        HStack {
                            Text("ρ")
                            TextField("Densità", value: scaledBinding($volume.density, unit: scene.chargeUnit),
                                      format: SmartNumberFormat())
                                .textFieldStyle(.roundedBorder)
                                .multilineTextAlignment(.trailing)
                                .frame(minWidth: 60)
                            Text("\(scene.unitSymbol)/m³")
                                .foregroundStyle(.secondary)
                        }
                        vectorRow(volume.shape == .slab ? "Punto" : volume.shape == .cylinder ? "Punto dell'asse" : "Centro",
                                  $volume.center)
                        switch volume.shape {
                        case .ball:
                            HStack(spacing: 6) {
                                coordinateField("R", $volume.radius, unit: "m")
                            }
                            .font(.caption)
                        case .cylinder:
                            vectorRow("Asse", $volume.normal, unit: "")
                            HStack(spacing: 6) {
                                coordinateField("R", $volume.radius, unit: "m")
                            }
                            .font(.caption)
                        case .slab:
                            vectorRow("Normale", $volume.normal, unit: "")
                            HStack(spacing: 6) {
                                coordinateField("Spessore", $volume.depth, unit: "m")
                            }
                            .font(.caption)
                        case .torus:
                            vectorRow("Asse", $volume.normal, unit: "")
                            HStack(spacing: 6) {
                                coordinateField("R", $volume.radius, unit: "m")
                                coordinateField("r", $volume.height, unit: "m")
                            }
                            .font(.caption)
                            Text("R: raggio maggiore · r: raggio del tubo (minore di R)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        case .box:
                            vectorRow("Normale", $volume.normal, unit: "")
                            HStack(spacing: 6) {
                                coordinateField("L1", $volume.width, unit: "m")
                                coordinateField("L2", $volume.height, unit: "m")
                                coordinateField("L3", $volume.depth, unit: "m")
                            }
                            .font(.caption)
                        }
                    }
                }
                .onDelete { scene.volumeCharges.remove(atOffsets: $0) }
            }
            panel(.calculations, "Valori noti") {
                Menu(scene.fieldKind == .electric ? "Aggiungi una particella come carica puntiforme"
                                                   : "Aggiungi un corpo come massa puntiforme") {
                    ForEach(ReferenceTables.groups(for: scene.fieldKind)) { group in
                        Section(group.title) {
                            ForEach(group.objects) { object in
                                Button(objectLabel(object)) { scene.addReferencePoint(object) }
                            }
                        }
                    }
                }
                Menu(scene.fieldKind == .electric ? "Aggiungi una particella come sfera con il suo raggio"
                                                   : "Aggiungi un corpo come sfera con il suo raggio") {
                    ForEach(ReferenceTables.objectsWithRadius(for: scene.fieldKind)) { group in
                        Section(group.title) {
                            ForEach(group.objects) { object in
                                Button(objectLabel(object)) { scene.addReferenceBall(object) }
                            }
                        }
                    }
                }
                Text("Le sfere hanno densità uniforme pari alla media del corpo. Le dimensioni possono essere molto diverse da quelle della vista iniziale: dopo l'inserimento la vista si adatta alla sfera. Con ⌘0 (Reimposta vista) si torna alla vista iniziale.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            orbitSection
            panel(.scene, "Distanza fra le \(scene.sourcePlural)") {
                if scene.separation != nil {
                    let distance = Binding(get: { scene.separation ?? 0 },
                                           set: { scene.setSeparation($0) })
                    HStack {
                        Text("d")
                        TextField("Distanza", value: distance,
                                  format: SmartNumberFormat())
                            .textFieldStyle(.roundedBorder)
                            .multilineTextAlignment(.trailing)
                            .frame(minWidth: 60)
                        Text("m")
                            .foregroundStyle(.secondary)
                        Stepper("", value: distance, step: 0.5)
                            .labelsHidden()
                        quantityMenu(ReferenceTables.distances(for: scene.fieldKind), unit: "m",
                                     help: "Distanze tipiche") { scene.setSeparation($0) }
                    }
                } else {
                    Text("Disponibile quando ci sono esattamente due \(scene.sourcePlural)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            panel(.view, "Unità e disegno") {
                Picker(scene.fieldKind == .electric ? "Unità di carica" : "Unità di massa", selection: $scene.chargeUnit) {
                    ForEach(ChargeUnit.allCases) { Text($0.symbol(for: scene.fieldKind)).tag($0) }
                }
                Stepper("Linee (\(scene.fieldKind == .electric ? "carica" : "massa") maggiore): \(scene.linesForLargestSource)",
                        value: $scene.linesForLargestSource, in: 4...64, step: 2)
                // Con gli strumenti di inserimento le posizioni si agganciano ai punti della griglia.
                Picker("Aggancio alla griglia", selection: $scene.snapMode) {
                    ForEach(SnapMode.allCases) { Text($0.title).tag($0) }
                }
                if scene.snapMode == .custom {
                    HStack {
                        Text("Passo")
                        TextField("Passo", value: $scene.customSnapStep,
                                  format: SmartNumberFormat())
                            .textFieldStyle(.roundedBorder)
                            .multilineTextAlignment(.trailing)
                            .frame(minWidth: 50)
                        Text("m")
                            .foregroundStyle(.secondary)
                        Stepper("", value: $scene.customSnapStep, in: 0.01...1000, step: 0.1)
                            .labelsHidden()
                    }
                } else if scene.snapMode == .automatic {
                    Text("Il passo è quello dei punti della griglia e si adatta allo zoom")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Toggle("Linee di campo", isOn: $scene.showsFieldLines)
                    .help("Mostra o nasconde le linee di campo (restano le sorgenti, la particella e le animazioni)")
                if scene.viewMode == .planar {
                    Picker("Piano di proiezione", selection: $scene.projectionPlane) {
                        ForEach(ProjectionPlane.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    // Verso di proiezione: lato dell'asse normale da cui si guarda il piano.
                    let normalName = scene.projectionPlane.normal.name
                    Picker("Osserva da", selection: $scene.observerOnPositiveSide) {
                        Text("+\(normalName)").tag(true)
                        Text("−\(normalName)").tag(false)
                    }
                    .pickerStyle(.segmented)
                } else {
                    Toggle("Valori delle distanze sugli assi", isOn: $scene.showAxisValues)
                    Toggle("Solo le linee del piano della sonda", isOn: $scene.showsPlaneLinesOnly)
                        .help("Mostra solo le linee di campo che giacciono nel piano z = quota della sonda: sono quelle della sezione 2D xy")
                }
            }
            panel(.view, "Sonda") {
                Toggle("Aggancia la sonda alle figure", isOn: $scene.snapsProbeToFigures)
                    .help("Il click vicino al bordo di una superficie o di un volume porta la sonda sul bordo (⌥ + click per non agganciare)")
                // Coordinata normale al piano su cui il click posiziona la sonda.
                let normalName = scene.viewMode == .planar ? scene.projectionPlane.normal.name : "z"
                HStack {
                    Text("Click sul piano \(normalName) =")
                    TextField(normalName, value: $scene.probeHeight,
                              format: SmartNumberFormat())
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .frame(minWidth: 50)
                    Text("m")
                        .foregroundStyle(.secondary)
                    Stepper("", value: $scene.probeHeight, step: 0.5)
                        .labelsHidden()
                }
                // Coordinate esatte: il click non può essere preciso al pixel.
                HStack(spacing: 6) {
                    coordinateField("x", probeBinding(\.x), unit: "m")
                    coordinateField("y", probeBinding(\.y), unit: "m")
                    coordinateField("z", probeBinding(\.z), unit: "m")
                }
                .font(.caption)
                Button("Posiziona la sonda nell'origine") {
                    scene.probe = .zero
                }
            }
            presetPanel
            if scene.fieldKind == .electric { orbitalPanel }
            panel(.animations, "Animazioni: flusso lungo le linee") {
                Toggle("Punti che scorrono lungo le linee", isOn: $scene.showsFlow)
                    .help("Piccoli punti si muovono lungo le linee di campo, nel verso del campo")
                Toggle("Velocità dipendente da |E|", isOn: $scene.flowFieldDependent)
                    .disabled(!scene.showsFlow)
                    .help("I punti vanno più veloci dove il campo è più intenso (proporzionale alla radice di |E|) e si addensano dove è debole")
            }
            panel(.animations, scene.fieldKind == .electric ? "Animazioni: carica di prova" : "Animazioni: massa di prova") {
                // Valore e segno della carica nell'unità scelta; massa in kg; attrito in 1/s.
                // Nel campo gravitazionale l'accelerazione non dipende dalla massa: non serve la carica.
                if scene.fieldKind == .electric {
                    HStack {
                        Text("q")
                        TextField("Carica", value: scaledBinding($scene.particleCharge, unit: scene.chargeUnit),
                                  format: SmartNumberFormat())
                            .textFieldStyle(.roundedBorder)
                            .multilineTextAlignment(.trailing)
                            .frame(minWidth: 60)
                        Text(scene.unitSymbol).foregroundStyle(.secondary)
                    }
                }
                HStack {
                    Text("m")
                    TextField("Massa", value: $scene.particleMass, format: SmartNumberFormat())
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .frame(minWidth: 60)
                    Text("kg").foregroundStyle(.secondary)
                    objectMenu(ReferenceTables.groups(for: scene.fieldKind),
                               help: scene.fieldKind == .electric ? "Carica e massa di una particella nota"
                                                                   : "Massa di un corpo noto") { object in
                        scene.particleMass = object.mass
                        if scene.fieldKind == .electric { scene.particleCharge = object.charge }
                    }
                }
                // Velocità iniziale precisa: componenti, modulo e direzione (valgono per "Lancia dalla sonda";
                // dopo un lancio trascinato vi compaiono i valori usati).
                particlePositionFields
                Text("Velocità iniziale").font(.subheadline.weight(.semibold))
                velocityFields
                HStack {
                    Text("Attrito")
                    Slider(value: $scene.particleDamping, in: 0...3)
                    Text(String(format: "%.1f /s", scene.particleDamping))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .disabled(scene.particleFollowsLines)
                Toggle("Segue le linee di campo (senza inerzia)", isOn: $scene.particleFollowsLines)
                    .help("La \(scene.fieldKind == .electric ? "carica" : "massa") si muove sempre lungo la linea di campo, a velocità costante: la traccia coincide con la linea. Altrimenti si muove per inerzia, secondo \(scene.fieldKind == .electric ? "F = qE" : "F = mg")")
                HStack {
                    Button("Posiziona dalla sonda") {
                        if let probe = scene.probe { scene.placeParticle(at: probe) }
                    }
                    .disabled(scene.probe == nil)
                    .help("Mette la particella nel punto della sonda, ferma: poi imposti i valori e premi Avvia")
                    Button("Avvia") {
                        if scene.atom != nil { scene.toggleAtomPause() } else { scene.startParticle() }
                    }
                    .disabled(scene.atom != nil ? scene.atom?.status == .running : scene.particle?.status != .ready)
                    .help("Avvia il moto con i valori impostati (per l'atomo: avvia o riprende)")
                    Button("Reset") {
                        if scene.atom != nil { scene.resetAtom() } else { scene.resetParticle() }
                    }
                    .disabled(scene.atom != nil ? scene.atom?.status == .ready
                              : (scene.particle == nil || scene.particle?.status == .ready))
                    .help("Riporta la particella (o gli elettroni) alla posizione e alla velocità iniziali: poi puoi cambiare i parametri e riavviare")
                    Button("Ferma") {
                        if scene.atom != nil { scene.toggleAtomPause() } else { scene.stopParticle() }
                    }
                    .disabled(scene.atom != nil ? scene.atom?.status != .running : scene.particle == nil)
                }
                timeScaleFields
                Text("Oppure scegli Inserisci > \(scene.fieldKind == .electric ? "Carica" : "Massa") di prova: click per posizionarla, trascina per darle la velocità iniziale. La particella resta ferma finché non premi Avvia, così hai il tempo di impostare i valori.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            panel(.animations, "Animazioni: percorso della sonda") {
                Picker("Percorso", selection: $scene.probePath.kind) {
                    ForEach(ProbePath.Kind.allCases) { Text($0.title).tag($0) }
                }
                switch scene.probePath.kind {
                case .none:
                    Text("La sonda percorre un segmento o una circonferenza e il grafico mostra il campo lungo il cammino.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                case .segment:
                    vectorRow("Inizio", $scene.probePath.start)
                    vectorRow("Fine", $scene.probePath.end)
                case .circle:
                    vectorRow("Centro", $scene.probePath.center)
                    HStack(spacing: 6) {
                        coordinateField("R", $scene.probePath.radius, unit: "m")
                    }
                    .font(.caption)
                    Picker("Piano", selection: $scene.probePath.plane) {
                        ForEach(ProjectionPlane.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                if scene.probePath.kind != .none {
                    HStack {
                        Button("Percorri con la sonda") { scene.walkPath() }
                        Button("Solo il grafico") { scene.samplePath(); scene.pathProgress = nil }
                    }
                }
            }
        }
        // Le zone della barra laterale sono raggruppate in schede per uso.
        .safeAreaInset(edge: .top, spacing: 0) {
            Picker("Zona", selection: $sidebarTab) {
                ForEach(SidebarTab.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.bar)
        }
        .onChange(of: scene.configuration) { old, new in
            scene.configurationDidChange(from: old, to: new)
        }
        .onChange(of: scene.projectionPlane) {
            // Il centro della vista è espresso negli assi del piano precedente: si riparte dall'origine.
            scene.viewCenter = .zero
            scene.observerOnPositiveSide = scene.projectionPlane.standardObserverIsPositive
        }
        .toolbar {
            ToolbarItemGroup {
                Button {
                    isImporting = true
                } label: {
                    Label("Apri configurazione", systemImage: "folder")
                }
                Button {
                    isExporting = true
                } label: {
                    Label("Salva configurazione", systemImage: "square.and.arrow.down")
                }
                // Un solo menu per tutte le sorgenti: le distribuzioni superficiali e volumiche
                // si aggiungeranno come nuove sezioni.
                Menu {
                    Section(scene.fieldKind == .electric ? "Carica puntiforme" : "Massa puntiforme") {
                        Button {
                            scene.addSource(sign: 1)
                        } label: {
                            Label(scene.fieldKind == .electric ? "Positiva" : "Massa", systemImage: "plus.circle")
                        }
                        if scene.fieldKind == .electric {
                            Button {
                                scene.addSource(sign: -1)
                            } label: {
                                Label("Negativa", systemImage: "minus.circle")
                            }
                        }
                    }
                    Section("Distribuzione lineare") {
                        ForEach(LineCharge.Shape.allCases) { shape in
                            Button(shape.title) { scene.addLineCharge(shape) }
                        }
                    }
                    Section("Distribuzione superficiale") {
                        ForEach(SurfaceCharge.Shape.allCases) { shape in
                            Button(shape.title) { scene.addSurfaceCharge(shape) }
                        }
                    }
                    Section("Distribuzione volumica") {
                        ForEach(VolumeCharge.Shape.allCases) { shape in
                            Button(shape.title) { scene.addVolumeCharge(shape) }
                        }
                    }
                } label: {
                    Label("Aggiungi", systemImage: "plus")
                }
                .help(scene.fieldKind == .electric ? "Aggiungi una carica puntiforme o una distribuzione di carica"
                                                : "Aggiungi una massa puntiforme o una distribuzione di massa")
            }
        }
    }

    /// Binding a una coordinata della sonda; scrivere un valore crea la sonda (nell'origine) se non c'è.
    private func probeBinding(_ keyPath: WritableKeyPath<Vec3, Double>) -> Binding<Double> {
        Binding(get: { scene.probe?[keyPath: keyPath] ?? 0 },
                set: { newValue in
                    var p = scene.probe ?? .zero
                    p[keyPath: keyPath] = newValue
                    scene.probe = p
                })
    }

    /// Suggerimento sull'uso dell'area di disegno, adattato alla piattaforma (mouse e tastiera oppure tocco).
    private var interactionHint: String {
        platformText(scene.tool != .probe
                            ? "\(scene.tool.title(for: scene.fieldKind)): \(scene.tool.hint(for: scene.fieldKind)) · \(scene.viewMode == .spatial ? "⌘ + trascina: ruota · " : "")Destro + trascina: sposta · Rotella: zoom"
                            : scene.viewMode == .planar
                            ? "Piano \(scene.projectionPlane.title) visto da \(scene.observerOnPositiveSide ? "+" : "−")\(scene.projectionPlane.normal.name) · Click sinistro: valore del campo · Destro + trascina: sposta · Rotella: zoom"
                            : "Trascina: ruota · Click: sonda · Destro + trascina: sposta · Rotella: zoom · ⇧ + trascina: quota di \(scene.fieldKind == .electric ? "carica" : "massa") o sonda")
    }

    // MARK: - Velocità iniziale della particella di prova

    /// Campo numerico facoltativo: vuoto = grandezza da calcolare.
    private func optionalField(_ label: String, value: Binding<Double?>, unit: String) -> some View {
        HStack {
            Text(label).frame(minWidth: 44, alignment: .leading)
            TextField(label, value: value, format: SmartNumberFormat(), prompt: Text("da calcolare"))
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.trailing)
                .frame(minWidth: 60)
            Text(unit).foregroundStyle(.secondary)
        }
    }

    private func numberField(_ label: String, value: Binding<Double>, unit: String, disabled: Bool = false) -> some View {
        HStack {
            Text(label).frame(minWidth: 44, alignment: .leading)
            TextField(label, value: value, format: SmartNumberFormat())
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.trailing)
                .frame(minWidth: 60)
            Text(unit).foregroundStyle(.secondary)
        }
        .disabled(disabled)
    }

    /// Posizione della particella pronta (non ancora avviata): modificabile con precisione.
    @ViewBuilder
    private var particlePositionFields: some View {
        if let particle = scene.particle, particle.status == .ready {
            Text("Posizione di partenza").font(.subheadline.weight(.semibold))
            let planar = scene.viewMode == .planar
            ForEach([Axis.x, .y, .z], id: \.self) { axis in
                numberField(axis.name, value: Binding(
                    get: { scene.particle?.position[axis] ?? 0 },
                    set: { value in
                        guard var p = scene.particle, p.status == .ready else { return }
                        p.position[axis] = value
                        p.trail = [p.position]
                        p.field = scene.field(at: p.position)
                        scene.particle = p
                    }), unit: "m", disabled: planar && scene.projectionPlane.normal == axis)
            }
        }
    }

    /// Componenti, modulo e direzione della velocità iniziale (m/s). Sono legati fra loro: cambiarne uno aggiorna gli altri.
    @ViewBuilder
    private var velocityFields: some View {
        let planar = scene.viewMode == .planar
        let plane = scene.projectionPlane
        let component = { (axis: Axis) -> Binding<Double> in
            Binding(get: { scene.launchVelocity[axis] },
                    set: { value in
                        var v = scene.launchVelocity
                        v[axis] = value
                        scene.setLaunchVelocity(v)
                    })
        }
        numberField("vx", value: component(.x), unit: "m/s", disabled: planar && plane.normal == .x)
        numberField("vy", value: component(.y), unit: "m/s", disabled: planar && plane.normal == .y)
        numberField("vz", value: component(.z), unit: "m/s", disabled: planar && plane.normal == .z)
        numberField("|v|", value: $scene.particleSpeed, unit: "m/s")
        Menu("Velocità tipiche") {
            ForEach(ReferenceTables.velocities(for: scene.fieldKind)) { item in
                Button("\(item.name): \(SmartNumberFormat().format(item.value)) m/s") { scene.particleSpeed = item.value }
            }
        }
        if planar {
            numberField("Angolo", value: $scene.particlePlaneAngle, unit: "°")
            Text("Angolo nel piano \(plane.title), dall'asse \(plane.horizontal.name) verso l'asse \(plane.vertical.name) (assi del mondo). La componente perpendicolare al piano è nulla.")
                .font(.caption).foregroundStyle(.secondary)
        } else {
            numberField("Azimut", value: $scene.particleAzimuth, unit: "°")
            numberField("Elevaz.", value: $scene.particleElevation, unit: "°")
            Text("Azimut: angolo nel piano xy da +x verso +y. Elevazione: angolo sopra il piano xy.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    /// Velocità del tempo simulato rispetto a quello reale.
    @ViewBuilder
    private var timeScaleFields: some View {
        Toggle("Tempo simulato automatico", isOn: Binding(
            get: { scene.particleTimeScaleOverride == nil },
            set: { scene.particleTimeScaleOverride = $0 ? nil : max(scene.particle?.timeScale ?? 1, 1e-9) }))
            .help("Se attivo, la velocità con cui scorre il tempo simulato è scelta al lancio perché il moto sia ben visibile")
        if let value = scene.particleTimeScaleOverride {
            numberField("1 s reale =", value: Binding(get: { value }, set: { scene.particleTimeScaleOverride = max($0, 1e-30) }),
                        unit: "s sim.")
        }
    }

    /// Apre la guida: finestra sul Mac, foglio sull'iPad.
    private func showHelp() {
        #if os(macOS)
        openWindow(id: HelpWindow.id)
        #else
        help.isShown = true
        #endif
    }

    /// Binding che mostra in `unit` un valore memorizzato in coulomb.
    private func scaledBinding(_ base: Binding<Double>, unit: ChargeUnit) -> Binding<Double> {
        let factor = unit.factor(for: scene.fieldKind)
        return Binding(get: { base.wrappedValue / factor },
                       set: { base.wrappedValue = $0 * factor })
    }

    // MARK: - Apertura file

    private func load(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            // Il file scelto dall'utente è fuori dalla sandbox: serve l'accesso temporaneo.
            let didAccess = url.startAccessingSecurityScopedResource()
            defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
            let data = try Data(contentsOf: url)
            scene.apply(try JSONDecoder().decode(FieldConfiguration.self, from: data))
        } catch {
            errorMessage = "Apertura non riuscita: \(error.localizedDescription)"
        }
    }
}

#Preview {
    ContentView()
}


/// Legenda dei colori sopra l'area di disegno quando sono mostrati gli orbitali: un colore per sottolivello
/// (atomo) oppure i due segni della funzione d'onda (orbitale singolo).
struct OrbitalLegendOverlay: View {
    let scene: FieldScene

    var body: some View {
        if let display = scene.orbitalDisplay {
            let entries: [(label: String, color: OrbitalPalette.RGB)] = display.isSingle
                ? [("segno +", OrbitalPalette.positiveSign), ("segno −", OrbitalPalette.negativeSign)]
                : display.legend
            VStack(alignment: .leading, spacing: 3) {
                Text(display.isSingle ? "Funzione d'onda" : "Sottolivelli").font(.caption.bold())
                ForEach(entries, id: \.label) { entry in
                    HStack(spacing: 6) {
                        Circle().fill(OrbitalPalette.swiftUIColor(entry.color)).frame(width: 10, height: 10)
                        Text(entry.label).font(.caption)
                    }
                }
            }
            .padding(8)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
            .padding(10)
            .allowsHitTesting(false)
        }
    }
}
