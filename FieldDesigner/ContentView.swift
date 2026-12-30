//
//  ContentView.swift
//  FieldDesigner
//
//  Created by Antonio De Varti on 30/12/2026.
//

import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var scene = FieldScene()
    @State private var isExporting = false
    @State private var isImporting = false
    @State private var isConfirmingClear = false
    @State private var errorMessage: String?
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 260, ideal: 300)
        } detail: {
            detail
        }
        .fileExporter(isPresented: $isExporting,
                      document: FieldConfigurationDocument(content: scene.configuration),
                      contentType: .json,
                      defaultFilename: "Configurazione cariche") { result in
            if case .failure(let error) = result {
                errorMessage = "Salvataggio non riuscito: \(error.localizedDescription)"
            }
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json]) { result in
            load(result)
        }
        .confirmationDialog("Cancellare tutte le cariche e le distribuzioni?",
                            isPresented: $isConfirmingClear, titleVisibility: .visible) {
            Button("Cancella tutto", role: .destructive) { scene.removeAll() }
            Button("Annulla", role: .cancel) {}
        } message: {
            Text("Potrai recuperarle con Annulla (⌘Z).")
        }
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
        .navigationTitle(scene.model.name)
        .navigationSubtitle(scene.tool != .probe
                            ? "\(scene.tool.title): \(scene.tool.hint) · \(scene.viewMode == .spatial ? "⌘ + trascina: ruota · " : "")Destro + trascina: sposta · Rotella: zoom"
                            : scene.viewMode == .planar
                            ? "Piano \(scene.projectionPlane.title) visto da \(scene.observerOnPositiveSide ? "+" : "−")\(scene.projectionPlane.normal.name) · Click sinistro: valore del campo · Destro + trascina: sposta · Rotella: zoom"
                            : "Trascina: ruota · Click: sonda · Destro + trascina: sposta · Rotella: zoom · ⇧ + trascina: quota di carica o sonda")
        .toolbar {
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
                        ForEach([EditTool.positive, .negative]) { tool in
                            Label(tool.title, systemImage: tool.systemImage).tag(tool)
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
                    }
                    .pickerStyle(.inline)
                } label: {
                    // Con un elemento scelto il menu ne mostra il nome; con la sonda attiva resta "Inserisci".
                    if scene.tool == .probe {
                        Label("Inserisci", systemImage: "plus.square.dashed")
                    } else {
                        Label(scene.tool.title, systemImage: scene.tool.systemImage)
                    }
                }
                .help("Scegli l'elemento da inserire con il click sinistro (disattiva la sonda)")
            }
            ToolbarItemGroup {
                Button {
                    scene.undo()
                } label: {
                    Label("Annulla", systemImage: "arrow.uturn.backward")
                }
                .disabled(!scene.canUndo)
                .keyboardShortcut("z", modifiers: .command)
                .help("Annulla l'ultima modifica a cariche e distribuzioni (⌘Z)")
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
                .help("Cancella tutte le cariche e le distribuzioni")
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
                    openWindow(id: HelpWindow.id)
                } label: {
                    Label("Guida", systemImage: "questionmark.circle")
                }
                .help("Apre la guida in linea (⌘?)")
            }
        }
    }

    /// Campo numerico compatto per una coordinata, con la sua unità (m o °).
    private func coordinateField(_ label: String, _ value: Binding<Double>, unit: String) -> some View {
        HStack(spacing: 2) {
            Text(label)
                .foregroundStyle(.secondary)
            TextField(label, value: value, format: .number.precision(.significantDigits(1...6)))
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

    private var sidebar: some View {
        @Bindable var scene = scene
        return List {
            Section("Sorgenti") {
                Picker("Coordinate", selection: $scene.usesRadialCoordinates) {
                    Text("Cartesiane").tag(false)
                    Text(scene.viewMode == .planar ? "Polari (r, θ) nel piano \(scene.projectionPlane.title)"
                                                   : "Sferiche (r, θ, φ)").tag(true)
                }
                if scene.sources.isEmpty {
                    Text("Nessuna carica: usa il menu + (Aggiungi)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                ForEach(safeBindings(\.sources), id: \.wrappedValue.id) { $source in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Circle()
                                .fill(chargeColor(source.strength, enabled: source.isEnabled))
                                .frame(width: 10, height: 10)
                            Text(scene.model.sourceName)
                            // Valore qualsiasi (anche decimale o negativo) nell'unità scelta; salvato in C.
                            let scaled = scaledBinding($source.strength, unit: scene.chargeUnit)
                            TextField(scene.model.sourceName, value: scaled,
                                      format: .number.precision(.significantDigits(1...6)))
                                .textFieldStyle(.roundedBorder)
                                .multilineTextAlignment(.trailing)
                                .frame(minWidth: 60)
                            Text(scene.chargeUnit.symbol)
                                .foregroundStyle(.secondary)
                            Stepper("", value: scaled, step: 1)
                                .labelsHidden()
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
            Section("Distribuzioni lineari") {
                if scene.lineCharges.isEmpty {
                    Text("Nessuna distribuzione: usa il menu + (Aggiungi)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                ForEach(safeBindings(\.lineCharges), id: \.wrappedValue.id) { $line in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Circle()
                                .fill(chargeColor(line.density, enabled: line.isEnabled))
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
                                      format: .number.precision(.significantDigits(1...6)))
                                .textFieldStyle(.roundedBorder)
                                .multilineTextAlignment(.trailing)
                                .frame(minWidth: 60)
                            Text("\(scene.chargeUnit.symbol)/m")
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
            Section("Distribuzioni superficiali") {
                if scene.surfaceCharges.isEmpty {
                    Text("Nessuna distribuzione: usa il menu + (Aggiungi)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                ForEach(safeBindings(\.surfaceCharges), id: \.wrappedValue.id) { $surface in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Circle()
                                .fill(chargeColor(surface.density, enabled: surface.isEnabled))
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
                                      format: .number.precision(.significantDigits(1...6)))
                                .textFieldStyle(.roundedBorder)
                                .multilineTextAlignment(.trailing)
                                .frame(minWidth: 60)
                            Text("\(scene.chargeUnit.symbol)/m²")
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
            Section("Distribuzioni volumiche") {
                if scene.volumeCharges.isEmpty {
                    Text("Nessuna distribuzione: usa il menu + (Aggiungi)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                ForEach(safeBindings(\.volumeCharges), id: \.wrappedValue.id) { $volume in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Circle()
                                .fill(chargeColor(volume.density, enabled: volume.isEnabled))
                                .frame(width: 10, height: 10)
                            Text(volume.shape.title)
                            Spacer()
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
                                      format: .number.precision(.significantDigits(1...6)))
                                .textFieldStyle(.roundedBorder)
                                .multilineTextAlignment(.trailing)
                                .frame(minWidth: 60)
                            Text("\(scene.chargeUnit.symbol)/m³")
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
            Section("Distanza fra le cariche") {
                if scene.separation != nil {
                    let distance = Binding(get: { scene.separation ?? 0 },
                                           set: { scene.setSeparation($0) })
                    HStack {
                        Text("d")
                        TextField("Distanza", value: distance,
                                  format: .number.precision(.significantDigits(1...6)))
                            .textFieldStyle(.roundedBorder)
                            .multilineTextAlignment(.trailing)
                            .frame(minWidth: 60)
                        Text("m")
                            .foregroundStyle(.secondary)
                        Stepper("", value: distance, step: 0.5)
                            .labelsHidden()
                    }
                } else {
                    Text("Disponibile quando ci sono esattamente due cariche")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            Section("Unità e disegno") {
                Picker("Unità di carica", selection: $scene.chargeUnit) {
                    ForEach(ChargeUnit.allCases) { Text($0.symbol).tag($0) }
                }
                Stepper("Linee (carica maggiore): \(scene.linesForLargestSource)",
                        value: $scene.linesForLargestSource, in: 4...64, step: 2)
                // Con gli strumenti di inserimento le posizioni si agganciano ai punti della griglia.
                Picker("Aggancio alla griglia", selection: $scene.snapMode) {
                    ForEach(SnapMode.allCases) { Text($0.title).tag($0) }
                }
                if scene.snapMode == .custom {
                    HStack {
                        Text("Passo")
                        TextField("Passo", value: $scene.customSnapStep,
                                  format: .number.precision(.significantDigits(1...6)))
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
                }
            }
            Section("Sonda") {
                Toggle("Aggancia la sonda alle figure", isOn: $scene.snapsProbeToFigures)
                    .help("Il click vicino al bordo di una superficie o di un volume porta la sonda sul bordo (⌥ + click per non agganciare)")
                // Coordinata normale al piano su cui il click posiziona la sonda.
                let normalName = scene.viewMode == .planar ? scene.projectionPlane.normal.name : "z"
                HStack {
                    Text("Click sul piano \(normalName) =")
                    TextField(normalName, value: $scene.probeHeight,
                              format: .number.precision(.significantDigits(1...6)))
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
                    Section("Carica puntiforme") {
                        Button {
                            scene.addSource(sign: 1)
                        } label: {
                            Label("Positiva", systemImage: "plus.circle")
                        }
                        Button {
                            scene.addSource(sign: -1)
                        } label: {
                            Label("Negativa", systemImage: "minus.circle")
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
                .help("Aggiungi una carica puntiforme o una distribuzione di carica")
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

    /// Binding che mostra in `unit` un valore memorizzato in coulomb.
    private func scaledBinding(_ base: Binding<Double>, unit: ChargeUnit) -> Binding<Double> {
        Binding(get: { base.wrappedValue / unit.factor },
                set: { base.wrappedValue = $0 * unit.factor })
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
