//
//  FieldScene.swift
//  FieldDesigner
//

import Foundation
import Observation
#if os(macOS)
import AppKit
#endif

/// Unità in cui si inseriscono e si mostrano le cariche. Internamente le cariche sono sempre in coulomb.
enum ChargeUnit: String, Codable, CaseIterable, Identifiable {
    case picocoulomb, nanocoulomb, microcoulomb, millicoulomb, coulomb

    var id: Self { self }

    var symbol: String {
        switch self {
        case .picocoulomb: "pC"
        case .nanocoulomb: "nC"
        case .microcoulomb: "µC"
        case .millicoulomb: "mC"
        case .coulomb: "C"
        }
    }

    /// Simbolo dell'unità per il tipo di campo: per il campo gravitazionale le cinque unità sono
    /// kg, t, kt, Mt, Gt (stessa posizione nell'elenco).
    func symbol(for kind: FieldKind) -> String {
        guard kind == .gravitational else { return symbol }
        switch self {
        case .picocoulomb: return "kg"
        case .nanocoulomb: return "t"
        case .microcoulomb: return "kt"
        case .millicoulomb: return "Mt"
        case .coulomb: return "Gt"
        }
    }

    /// Valore dell'unità nell'unità SI di base (C oppure kg).
    func factor(for kind: FieldKind) -> Double {
        guard kind == .gravitational else { return factor }
        switch self {
        case .picocoulomb: return 1
        case .nanocoulomb: return 1e3
        case .microcoulomb: return 1e6
        case .millicoulomb: return 1e9
        case .coulomb: return 1e12
        }
    }

    /// Valore dell'unità espresso in coulomb.
    var factor: Double {
        switch self {
        case .picocoulomb: 1e-12
        case .nanocoulomb: 1e-9
        case .microcoulomb: 1e-6
        case .millicoulomb: 1e-3
        case .coulomb: 1
        }
    }
}

/// Modo di visualizzazione.
enum ViewMode: String, CaseIterable, Identifiable {
    case planar, spatial

    var id: Self { self }

    var title: String {
        switch self {
        case .planar: "2D"
        case .spatial: "3D"
        }
    }
}

/// Piano su cui si proietta la vista 2D. Gli assi orizzontale e verticale formano il piano;
/// la normale è la coordinata "persa" nella proiezione.
enum ProjectionPlane: String, CaseIterable, Identifiable {
    case xy, xz, yz

    var id: Self { self }

    var title: String { rawValue }

    var horizontal: Axis {
        switch self {
        case .xy, .xz: .x
        case .yz: .y
        }
    }

    var vertical: Axis {
        switch self {
        case .xy: .y
        case .xz, .yz: .z
        }
    }

    var normal: Axis {
        switch self {
        case .xy: .z
        case .xz: .y
        case .yz: .x
        }
    }

    /// Lato da cui si osserva il piano nella disposizione di base (asse orizzontale verso destra,
    /// verticale verso l'alto): da +z per xy, da −y per xz, da +x per yz.
    var standardObserverIsPositive: Bool { self != .xz }

    /// Osservando dal lato opposto a quello di base l'asse orizzontale appare invertito (immagine speculare).
    func isMirrored(observerOnPositiveSide: Bool) -> Bool {
        observerOnPositiveSide != standardObserverIsPositive
    }
}

/// Strumento attivo nella finestra del campo: con "Sonda" il click misura il campo,
/// gli altri inseriscono cariche o distribuzioni direttamente sul disegno.
enum EditTool: String, CaseIterable, Identifiable {
    case probe, positive, negative, segment, ring, infiniteLine, rectangle, disc, sphere, torus, ball, box, torusVolume, testCharge

    var id: Self { self }

    var title: String {
        switch self {
        case .probe: "Sonda"
        case .positive: "Carica positiva"
        case .negative: "Carica negativa"
        case .segment: "Segmento"
        case .ring: "Anello"
        case .infiniteLine: "Filo infinito"
        case .rectangle: "Rettangolo"
        case .disc: "Disco"
        case .sphere: "Guscio sferico"
        case .torus: "Toro (superficie)"
        case .ball: "Sfera piena"
        case .box: "Parallelepipedo"
        case .torusVolume: "Toro pieno"
        case .testCharge: "Carica di prova"
        }
    }

    var systemImage: String {
        switch self {
        case .probe: "scope"
        case .positive: "plus.circle"
        case .negative: "minus.circle"
        case .segment: "line.diagonal"
        case .ring: "circle"
        case .infiniteLine: "arrow.left.and.right"
        case .rectangle: "rectangle"
        case .disc: "circle.fill"
        case .sphere: "globe"
        case .torus: "circle.hexagongrid"
        case .ball: "circle.circle.fill"
        case .box: "cube"
        case .torusVolume: "circle.hexagongrid.fill"
        case .testCharge: "arrow.up.forward.circle"
        }
    }

    /// Strumenti che creano una distribuzione di carica trascinando.
    var isLineTool: Bool { self == .segment || self == .ring || self == .infiniteLine }
    var isSurfaceTool: Bool { self == .rectangle || self == .disc || self == .sphere || self == .torus }
    var isVolumeTool: Bool { self == .ball || self == .box || self == .torusVolume }

    /// Titolo dello strumento per il tipo di campo (masse invece di cariche nel campo gravitazionale).
    func title(for kind: FieldKind) -> String {
        guard kind == .gravitational else { return title }
        switch self {
        case .positive, .negative: return "Massa puntiforme"
        case .testCharge: return "Massa di prova"
        default: return title
        }
    }

    /// Suggerimento per il tipo di campo: nel campo gravitazionale non esiste la densità negativa.
    func hint(for kind: FieldKind) -> String {
        guard kind == .gravitational else { return hint }
        switch self {
        case .positive, .negative: return "Click: inserisce la massa · Trascina una massa: la sposta"
        case .testCharge: return "Click: posiziona la massa di prova (parte con Avvia) · Trascina: velocità iniziale (la lunghezza è proporzionale alla velocità, il valore compare accanto alla freccia)"
        default: return hint.replacingOccurrences(of: " · ⌥ per densità negativa", with: "")
        }
    }

    /// Suggerimento sull'uso dello strumento, mostrato sotto il titolo.
    var hint: String {
        switch self {
        case .probe: ""
        case .positive, .negative: "Click: inserisce la carica · Trascina una carica: la sposta"
        case .segment: "Trascina dal primo al secondo estremo · ⌥ per densità negativa"
        case .ring: "Click sul centro e trascina fino al raggio · ⌥ per densità negativa"
        case .infiniteLine: "Click su un punto e trascina nella direzione del filo · ⌥ per densità negativa"
        case .rectangle: "Trascina da un angolo all'angolo opposto · ⌥ per densità negativa"
        case .disc: "Click sul centro e trascina fino al raggio · ⌥ per densità negativa"
        case .sphere: "Click sul centro e trascina fino al raggio · ⌥ per densità negativa"
        case .torus: "Click sul centro e trascina fino al raggio maggiore (il tubo è un terzo) · ⌥ per densità negativa"
        case .ball: "Click sul centro e trascina fino al raggio · ⌥ per densità negativa"
        case .box: "Trascina da un angolo all'angolo opposto (la profondità è il lato minore) · ⌥ per densità negativa"
        case .torusVolume: "Click sul centro e trascina fino al raggio maggiore (il tubo è un terzo) · ⌥ per densità negativa"
        case .testCharge: "Click: posiziona la carica di prova (parte con Avvia) · Trascina: velocità iniziale (la lunghezza è proporzionale alla velocità, il valore compare accanto alla freccia)"
        }
    }
}

/// Aggancio alla griglia durante l'inserimento e lo spostamento delle cariche.
enum SnapMode: String, CaseIterable, Identifiable {
    case off, automatic, custom

    var id: Self { self }

    var title: String {
        switch self {
        case .off: "Nessuno"
        case .automatic: "Automatico"
        case .custom: "Passo fisso"
        }
    }
}

/// Parte dello stato che viene salvata su file (JSON). Cariche in C, posizioni in m.
struct FieldConfiguration: Codable, Equatable {
    var sources: [FieldSource]
    /// Distribuzioni lineari di carica (densità in C/m).
    var lineCharges: [LineCharge]
    /// Distribuzioni superficiali di carica (densità in C/m²).
    var surfaceCharges: [SurfaceCharge]
    /// Distribuzioni volumiche di carica (densità in C/m³).
    var volumeCharges: [VolumeCharge]
    var linesForLargestSource: Int
    var chargeUnit: ChargeUnit
    /// Campo elettrico o gravitazionale (i file più vecchi sono elettrici).
    var fieldKind: FieldKind

    init(sources: [FieldSource], lineCharges: [LineCharge], surfaceCharges: [SurfaceCharge],
         volumeCharges: [VolumeCharge] = [], linesForLargestSource: Int, chargeUnit: ChargeUnit,
         fieldKind: FieldKind = .electric) {
        self.fieldKind = fieldKind
        self.sources = sources
        self.lineCharges = lineCharges
        self.surfaceCharges = surfaceCharges
        self.volumeCharges = volumeCharges
        self.linesForLargestSource = linesForLargestSource
        self.chargeUnit = chargeUnit
    }

    /// I file salvati prima delle distribuzioni lineari non hanno `lineCharges`.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sources = try container.decode([FieldSource].self, forKey: .sources)
        lineCharges = try container.decodeIfPresent([LineCharge].self, forKey: .lineCharges) ?? []
        surfaceCharges = try container.decodeIfPresent([SurfaceCharge].self, forKey: .surfaceCharges) ?? []
        volumeCharges = try container.decodeIfPresent([VolumeCharge].self, forKey: .volumeCharges) ?? []
        linesForLargestSource = try container.decode(Int.self, forKey: .linesForLargestSource)
        chargeUnit = try container.decode(ChargeUnit.self, forKey: .chargeUnit)
        fieldKind = try container.decodeIfPresent(FieldKind.self, forKey: .fieldKind) ?? .electric
    }
}

/// Stato dell'applicazione: il tipo di campo e la distribuzione di sorgenti.
@Observable
final class FieldScene {
    var model: any FieldModel = ElectricFieldModel()
    /// Tipo di campo: cambiandolo si cambia il modello (le sorgenti dell'altro campo restano memorizzate).
    var fieldKind: FieldKind = .electric {
        didSet { model = ElectricFieldModel(kind: fieldKind) }
    }
    /// Scenari degli altri tipi di campo, conservati quando si passa da un campo all'altro.
    @ObservationIgnored private var stashedConfigurations: [FieldKind: FieldConfiguration] = [:]
    /// Un nuovo documento parte vuoto: le sorgenti si aggiungono dal menu "Aggiungi".
    var sources: [FieldSource] = []
    /// Distribuzioni lineari di carica (densità in C/m).
    var lineCharges: [LineCharge] = []
    /// Distribuzioni superficiali di carica (densità in C/m²).
    var surfaceCharges: [SurfaceCharge] = []
    /// Distribuzioni volumiche di carica (densità in C/m³).
    var volumeCharges: [VolumeCharge] = []
    /// Numero di linee della sorgente più intensa; le altre ne hanno in proporzione.
    var linesForLargestSource = 16
    var chargeUnit: ChargeUnit = .microcoulomb
    /// Valore e simbolo della unità di carica (o massa) corrente, nell'unità SI di base.
    /// "cariche" o "masse", per i testi dell'interfaccia.
    var sourcePlural: String { fieldKind == .electric ? "cariche" : "masse" }
    var unitFactor: Double { chargeUnit.factor(for: fieldKind) }
    var unitSymbol: String { chargeUnit.symbol(for: fieldKind) }

    // MARK: Vista (non salvata su file)

    /// Tipo di visualizzazione: sezione piana (2D) o spaziale (3D).
    var viewMode: ViewMode = .planar

    /// Sistema in cui si inseriscono le posizioni: cartesiane (false) oppure
    /// polari (2D) / sferiche (3D) (true). Le posizioni sono sempre salvate in cartesiane.
    var usesRadialCoordinates = false

    // Vista 2D
    /// Piano su cui si proietta la vista 2D.
    var projectionPlane: ProjectionPlane = .xy
    /// Verso di proiezione: true = si guarda il piano dal lato positivo dell'asse normale
    /// (es. da +z per xy), false = dal lato negativo.
    var observerOnPositiveSide = true
    /// Orientamento che la vista 2D deve avere (speculare o no) per il piano e il lato scelti.
    var isViewMirrored: Bool {
        projectionPlane.isMirrored(observerOnPositiveSide: observerOnPositiveSide)
    }
    static let defaultViewWidth = 20.0
    /// Larghezza (in metri) della porzione di piano visibile: diminuisce con lo zoom avanti.
    var viewWidth = FieldScene.defaultViewWidth
    /// Punto al centro della vista 2D; contano solo le componenti del piano di proiezione.
    var viewCenter = Vec3.zero

    // Camera 3D (orbitale attorno a `cameraTarget`; z verso l'alto)
    static let defaultCameraYaw = -70.0 * .pi / 180
    static let defaultCameraPitch = 22.0 * .pi / 180
    static let defaultCameraDistance = 30.0
    /// Angolo di rotazione attorno all'asse z (radianti).
    var cameraYaw = FieldScene.defaultCameraYaw
    /// Elevazione sopra il piano orizzontale (radianti).
    var cameraPitch = FieldScene.defaultCameraPitch
    /// Distanza della camera dal punto osservato, in metri.
    var cameraDistance = FieldScene.defaultCameraDistance
    var cameraTarget = Vec3.zero
    /// Vista 3D: scrive sugli assi i valori delle distanze dall'origine.
    var showAxisValues = false

    /// Strumento attivo nella finestra del campo.
    var tool: EditTool = .probe
    /// Aggancio alla griglia: automatico = passo della griglia visibile (si adatta allo zoom).
    var snapMode: SnapMode = .automatic
    /// Passo (in metri) usato con l'aggancio a passo fisso.
    var customSnapStep = 0.5
    /// Punto agganciato alla griglia mentre si posiziona o si trascina una carica: serve a mostrare dove cadrà.
    var snapMarker: Vec3?
    /// Distribuzione in corso di inserimento (anteprima mentre si trascina), non ancora nello scenario.
    var draft: LineCharge?
    /// Come `draft`, per le distribuzioni superficiali.
    var draftSurface: SurfaceCharge?
    /// Come `draft`, per le distribuzioni volumiche.
    var draftVolume: VolumeCharge?

    /// Passo di aggancio in metri, o nil se l'aggancio è disattivato. `automatic` è il passo della griglia visibile.
    func snapStep(automatic: Double) -> Double? {
        switch snapMode {
        case .off: nil
        case .automatic: automatic
        case .custom: customSnapStep > 0 ? customSnapStep : nil
        }
    }

    /// Aggancia alla griglia le componenti di `p` lungo gli assi indicati.
    static func snap(_ p: Vec3, axes: [Axis], step: Double?) -> Vec3 {
        guard let step else { return p }
        var result = p
        for axis in axes {
            result[axis] = (p[axis] / step).rounded() * step
        }
        return result
    }

    /// Aggiunge una carica puntiforme di ±1 (nell'unità corrente) nel punto indicato.
    func addSource(at position: Vec3, sign: Double) {
        sources.append(FieldSource(position: position, strength: (fieldKind == .electric ? sign : 1) * unitFactor))
    }

    /// Distribuzione lineare definita dal trascinamento da `a` a `b` (già agganciati alla griglia):
    /// segmento da a a b, anello di centro a e raggio |b − a|, filo per a nella direzione di b − a.
    func lineCharge(for tool: EditTool, from a: Vec3, to b: Vec3, ringNormal: Vec3,
                    negative: Bool, step: Double?) -> LineCharge? {
        let density = (negative && fieldKind == .electric ? -1.0 : 1.0) * unitFactor
        let delta = b - a
        guard delta.length > 1e-9 else { return nil }
        switch tool {
        case .segment:
            return LineCharge(shape: .segment, start: a, end: b, density: density)
        case .ring:
            var radius = delta.length
            if let step { radius = max((radius / step).rounded() * step, step) }
            return LineCharge(shape: .ring, start: a, direction: ringNormal, radius: radius, density: density)
        case .infiniteLine:
            return LineCharge(shape: .infiniteLine, start: a, direction: delta.normalized, density: density)
        default:
            return nil
        }
    }

    /// Distribuzione superficiale definita dal trascinamento da `a` a `b` (già agganciati alla griglia):
    /// rettangolo con angoli opposti a e b nel piano di normale `normal`, disco o guscio di centro a e raggio |b − a|.
    func surfaceCharge(for tool: EditTool, from a: Vec3, to b: Vec3, normal: Vec3,
                       negative: Bool, step: Double?) -> SurfaceCharge? {
        let density = (negative && fieldKind == .electric ? -1.0 : 1.0) * unitFactor
        let delta = b - a
        guard delta.length > 1e-9 else { return nil }
        switch tool {
        case .rectangle:
            var shape = SurfaceCharge(shape: .rectangle, center: (a + b) / 2, normal: normal, density: density)
            let (u, v) = shape.inPlaneBasis
            shape.width = abs(delta.dot(u))
            shape.height = abs(delta.dot(v))
            return shape.width > 1e-9 && shape.height > 1e-9 ? shape : nil
        case .disc, .sphere:
            var radius = delta.length
            if let step { radius = max((radius / step).rounded() * step, step) }
            return SurfaceCharge(shape: tool == .disc ? .disc : .sphere, center: a, normal: normal,
                                 radius: radius, density: density)
        case .torus:
            var radius = delta.length
            if let step { radius = max((radius / step).rounded() * step, step) }
            return SurfaceCharge(shape: .torus, center: a, normal: normal, height: radius / 3,
                                 radius: radius, density: density)
        default:
            return nil
        }
    }

    /// Distribuzione volumica definita dal trascinamento da `a` a `b` (già agganciati alla griglia): sfera di centro a
    /// e raggio |b − a|, oppure parallelepipedo con angoli opposti a e b nel piano di normale `normal`
    /// e profondità pari al lato minore.
    func volumeCharge(for tool: EditTool, from a: Vec3, to b: Vec3, normal: Vec3,
                      negative: Bool, step: Double?) -> VolumeCharge? {
        let density = (negative && fieldKind == .electric ? -1.0 : 1.0) * unitFactor
        let delta = b - a
        guard delta.length > 1e-9 else { return nil }
        switch tool {
        case .ball:
            var radius = delta.length
            if let step { radius = max((radius / step).rounded() * step, step) }
            return VolumeCharge(shape: .ball, center: a, normal: normal, radius: radius, density: density)
        case .torusVolume:
            var radius = delta.length
            if let step { radius = max((radius / step).rounded() * step, step) }
            return VolumeCharge(shape: .torus, center: a, normal: normal, height: radius / 3, radius: radius,
                                density: density)
        case .box:
            var shape = VolumeCharge(shape: .box, center: (a + b) / 2, normal: normal, density: density)
            let (u, v) = shape.inPlaneBasis
            shape.width = abs(delta.dot(u))
            shape.height = abs(delta.dot(v))
            shape.depth = min(shape.width, shape.height)
            return shape.width > 1e-9 && shape.height > 1e-9 ? shape : nil
        default:
            return nil
        }
    }

    /// Aggiunge una distribuzione volumica di densità +1 (nell'unità di carica corrente) per m³.
    func addVolumeCharge(_ shape: VolumeCharge.Shape) {
        let density = unitFactor
        switch shape {
        case .ball:
            volumeCharges.append(VolumeCharge(shape: .ball, center: .zero, radius: 2, density: density))
        case .cylinder:
            volumeCharges.append(VolumeCharge(shape: .cylinder, center: .zero, radius: 2, density: density))
        case .slab:
            volumeCharges.append(VolumeCharge(shape: .slab, center: .zero, depth: 2, density: density))
        case .box:
            volumeCharges.append(VolumeCharge(shape: .box, center: .zero, width: 4, height: 3, depth: 2, density: density))
        case .torus:
            volumeCharges.append(VolumeCharge(shape: .torus, center: .zero, height: 0.7, radius: 2, density: density))
        }
    }

    /// Aggiunge una distribuzione superficiale di densità +1 (nell'unità di carica corrente) per m².
    func addSurfaceCharge(_ shape: SurfaceCharge.Shape) {
        let density = unitFactor
        switch shape {
        case .plane:
            surfaceCharges.append(SurfaceCharge(shape: .plane, center: Vec3(x: 0, y: 0, z: -2), density: density))
        case .rectangle:
            surfaceCharges.append(SurfaceCharge(shape: .rectangle, center: .zero, width: 4, height: 3, density: density))
        case .disc:
            surfaceCharges.append(SurfaceCharge(shape: .disc, center: .zero, radius: 2, density: density))
        case .sphere:
            surfaceCharges.append(SurfaceCharge(shape: .sphere, center: .zero, radius: 2, density: density))
        case .torus:
            surfaceCharges.append(SurfaceCharge(shape: .torus, center: .zero, height: 0.7, radius: 2, density: density))
        }
    }

    /// Punto (in coordinate mondo) in cui si mostra il valore del campo, se presente.
    var probe: Vec3?
    /// Coordinata (in metri) lungo la normale del piano su cui si posiziona la sonda con il click:
    /// la quota z in 3D e nella proiezione xy, y nella proiezione xz, x nella yz.
    var probeHeight = 0.0

    /// Riporta zoom e posizione (2D) e camera (3D) ai valori iniziali.
    func resetView() {
        viewWidth = Self.defaultViewWidth
        viewCenter = .zero
        cameraYaw = Self.defaultCameraYaw
        cameraPitch = Self.defaultCameraPitch
        cameraDistance = Self.defaultCameraDistance
        cameraTarget = .zero
    }

    /// Parallelepipedo in cui si tracciano le linee nella vista 3D: cubo centrato sull'origine
    /// che contiene tutte le sorgenti con un margine.
    var spatialBounds: WorldBox {
        let farthest = anchorPoints.map { max(abs($0.x), abs($0.y), abs($0.z)) }.max() ?? 0
        let half = max(15, farthest * 1.5 + 5)
        return WorldBox(min: Vec3(x: -half, y: -half, z: -half), max: Vec3(x: half, y: half, z: half))
    }

    /// Punti che delimitano tutte le sorgenti (cariche puntiformi ed estremi delle distribuzioni lineari).
    var anchorPoints: [Vec3] {
        sources.map(\.position) + lineCharges.flatMap(\.anchorPoints) + surfaceCharges.flatMap(\.anchorPoints)
        + volumeCharges.flatMap(\.anchorPoints)
    }

    /// Vista: le sorgenti disattivate si disegnano in grigio chiaro (true) oppure si tolgono dal disegno (false).
    var showsDisabledSources = true
    /// Esiste almeno una sorgente disattivata (allora compare l'interruttore di visualizzazione).
    var hasDisabledSources: Bool {
        sources.contains { !$0.isEnabled } || lineCharges.contains { !$0.isEnabled }
            || surfaceCharges.contains { !$0.isEnabled } || volumeCharges.contains { !$0.isEnabled }
    }
    // Sorgenti da disegnare e da poter afferrare con il mouse.
    var drawnSources: [FieldSource] { showsDisabledSources ? sources : activeSources }
    var drawnLineCharges: [LineCharge] { showsDisabledSources ? lineCharges : activeLineCharges }
    var drawnSurfaceCharges: [SurfaceCharge] { showsDisabledSources ? surfaceCharges : activeSurfaceCharges }
    var drawnVolumeCharges: [VolumeCharge] { showsDisabledSources ? volumeCharges : activeVolumeCharges }

    // Sorgenti attive: quelle disattivate restano nello scenario ma non contribuiscono al campo né alle linee.
    var activeSources: [FieldSource] { sources.filter(\.isEnabled) }
    var activeLineCharges: [LineCharge] { lineCharges.filter(\.isEnabled) }
    var activeSurfaceCharges: [SurfaceCharge] { surfaceCharges.filter(\.isEnabled) }
    var activeVolumeCharges: [VolumeCharge] { volumeCharges.filter(\.isEnabled) }

    /// Campo totale nel punto `p`: cariche puntiformi e distribuzioni lineari, superficiali e volumiche (solo quelle attive).
    func field(at p: Vec3) -> Vec3 {
        var total = model.field(at: p, sources: activeSources)
        let lines = activeLineCharges, surfaces = activeSurfaceCharges, volumes = activeVolumeCharges
        if !lines.isEmpty { total = total + model.field(at: p, lineCharges: lines) }
        if !surfaces.isEmpty { total = total + model.field(at: p, surfaceCharges: surfaces) }
        if !volumes.isEmpty { total = total + model.field(at: p, volumeCharges: volumes) }
        return total
    }

    /// Potenziale totale nel punto `p` (solo sorgenti attive); nil se il modello non ha un potenziale scalare.
    func potential(at p: Vec3) -> Double? {
        model.potential(at: p, sources: activeSources, lineCharges: activeLineCharges,
                        surfaceCharges: activeSurfaceCharges, volumeCharges: activeVolumeCharges)
    }

    /// Vero se tra le sorgenti attive c'è una distribuzione infinita (filo, piano, cilindro, lastra):
    /// il potenziale è allora definito a meno di una costante.
    var hasInfiniteSources: Bool {
        activeLineCharges.contains { $0.shape == .infiniteLine }
            || activeSurfaceCharges.contains { $0.shape == .plane }
            || activeVolumeCharges.contains { $0.shape == .cylinder || $0.shape == .slab }
    }

    /// Aggiunge una distribuzione lineare di densità +1 (nell'unità di carica corrente) per metro.
    func addLineCharge(_ shape: LineCharge.Shape) {
        let density = unitFactor
        switch shape {
        case .segment:
            lineCharges.append(LineCharge(shape: .segment, start: Vec3(x: -2, y: -2, z: 0),
                                          end: Vec3(x: 2, y: -2, z: 0), density: density))
        case .ring:
            lineCharges.append(LineCharge(shape: .ring, start: .zero,
                                          direction: Vec3(x: 0, y: 0, z: 1), radius: 2, density: density))
        case .infiniteLine:
            lineCharges.append(LineCharge(shape: .infiniteLine, start: Vec3(x: 0, y: -4, z: 0),
                                          direction: Vec3(x: 1, y: 0, z: 0), density: density))
        }
    }

    /// Nessuna carica né distribuzione nello scenario.
    var isEmpty: Bool {
        sources.isEmpty && lineCharges.isEmpty && surfaceCharges.isEmpty && volumeCharges.isEmpty
    }

    /// Toglie tutte le cariche e le distribuzioni (si può annullare). Unità e numero di linee restano.
    func removeAll() {
        sources = []
        lineCharges = []
        surfaceCharges = []
        volumeCharges = []
        probe = nil
        draft = nil
        draftSurface = nil
        draftVolume = nil
    }

    // MARK: - Aggancio della sonda alle figure

    /// Vista 3D: mostra solo le linee di campo che stanno nel piano orizzontale della sonda (z = `probeHeight`),
    /// cioè le stesse della sezione 2D xy, invece di tutte le linee nello spazio.
    var showsPlaneLinesOnly = false
    /// Disegno delle linee di campo (nascondibili, per esempio durante le simulazioni).
    var showsFieldLines = true

    // MARK: Modificatori di tastiera (Mac) e loro equivalenti a schermo (iPad)

    /// Tasti modificatori usati durante i gesti.
    enum Modifier {
        /// ⌥: densità negativa all'inserimento, niente aggancio alle figure.
        case option
        /// ⇧: sposta in verticale una carica o la sonda.
        case shift
        /// ⌘: in 3D, con uno strumento di inserimento, ruota la camera.
        case command
    }

    /// Sull'iPad (senza tastiera) i modificatori sono interruttori nella barra degli strumenti.
    var touchNegative = false
    var touchVertical = false
    var touchRotate = false
    /// Vero da quando è iniziato un gesto a più dita (spostamento o zoom) fino alla fine del trascinamento a un dito
    /// in corso: quel trascinamento va annullato.
    @ObservationIgnored var multiTouchSeen = false
    @ObservationIgnored var multiTouchActive = false

    /// Da chiamare quando inizia o finisce un gesto a più dita.
    func multiTouchChanged(_ active: Bool) {
        multiTouchActive = active
        if active { multiTouchSeen = true }
    }

    /// Da chiamare all'inizio di un trascinamento a un dito: se non c'è un gesto a più dita in corso, si riparte da zero.
    func beginSingleTouchDrag() {
        if !multiTouchActive { multiTouchSeen = false }
    }

    /// Vero se il modificatore è attivo: tasto premuto sul Mac, interruttore acceso sull'iPad.
    func isPressed(_ modifier: Modifier) -> Bool {
        #if os(macOS)
        let flags = NSEvent.modifierFlags
        switch modifier {
        case .option: return flags.contains(.option)
        case .shift: return flags.contains(.shift)
        case .command: return flags.contains(.command)
        }
        #else
        switch modifier {
        case .option: return touchNegative
        case .shift: return touchVertical
        case .command: return touchRotate
        }
        #endif
    }

    // MARK: Animazioni (non salvate su file)

    /// Punti che scorrono lungo le linee di campo, nel verso del campo.
    var showsFlow = false
    /// Velocità dei punti dipendente dal modulo del campo (altrimenti costante).
    var flowFieldDependent = false

    /// Carica di prova (C, con segno), massa (kg) e attrito (1/s) usati al lancio.
    var particleCharge = 1e-6
    var particleMass = 1e-3
    var particleDamping = 0.0
    /// Senza inerzia: la carica segue sempre la linea di campo.
    var particleFollowsLines = false
    /// Velocità iniziale (m/s di tempo simulato) data come modulo e direzione: in 2D un angolo nel piano di
    /// proiezione (gradi, dall'asse orizzontale verso quello verticale, assi del mondo), in 3D azimut (da +x verso +y)
    /// ed elevazione (da xy verso +z). I valori restano anche se il modulo è zero.
    var particleSpeed = 0.0
    var particlePlaneAngle = 0.0
    var particleAzimuth = 0.0
    var particleElevation = 0.0
    /// Secondi simulati per secondo reale; nil = scelto automaticamente al lancio perché il moto sia ben visibile.
    var particleTimeScaleOverride: Double?
    var particle: TestParticle?
    /// Anteprima del lancio mentre si trascina con lo strumento Carica di prova.
    var launchPreview: (from: Vec3, to: Vec3)?
    @ObservationIgnored var particleTask: Task<Void, Never>?
    /// Simulazione di un atomo completo (nucleo fermo ed elettroni che interagiscono), se attiva.
    var atom: AtomState?
    /// Orbitali atomici da disegnare (sezione 2D / nuvola 3D), se attivi.
    var orbitalDisplay: OrbitalDisplay?
    var orbitalStyle = OrbitalStyle.continuous
    /// Numero dell'ultima richiesta di calcolo degli orbitali (le risposte più vecchie si scartano).
    @ObservationIgnored var orbitalRequest = 0
    /// True da quando si chiede di disegnare gli orbitali a quando si nascondono (anche se il calcolo non è finito).
    var orbitalsActive = false
    @ObservationIgnored var atomTask: Task<Void, Never>?

    /// Cammino della sonda e grafico del campo lungo di esso.
    var probePath = ProbePath()
    var pathSamples: [PathSample] = []
    /// Posizione della sonda sul cammino (0...1) durante la percorrenza.
    var pathProgress: Double?
    var pathQuantity = PathQuantity.magnitude
    var pathLogScale = false
    @ObservationIgnored var pathTask: Task<Void, Never>?

    /// Vista: il click della sonda si aggancia alle figure (sezioni di superfici e volumi con il piano della sonda).
    var snapsProbeToFigures = true

    private static func closestPoint(onSegment a: Vec3, _ b: Vec3, to p: Vec3) -> Vec3 {
        let ab = b - a
        let length2 = ab.lengthSquared
        guard length2 > 1e-24 else { return a }
        return a + ab * min(max((p - a).dot(ab) / length2, 0), 1)
    }

    /// Punto delle figure visibili più vicino a `p` sul piano {coordinata `axis` = `height`} (sezione di superfici
    /// e di volumi finiti con quel piano), se sta entro `tolerance` metri; altrimenti nil. Sulle superfici il punto
    /// è esattamente sulla superficie. Fili e cariche puntiformi e i volumi infiniti non sono agganciabili.
    func snapToFigures(_ p: Vec3, axis: Axis, height: Double, tolerance: Double,
                       focus: Vec3, extent: Double) -> Vec3? {
        var best: (point: Vec3, distance: Double, torus: SurfaceCharge?)?
        func consider(_ candidate: Vec3, torus: SurfaceCharge? = nil) {
            let distance = (candidate - p).length
            if distance <= tolerance, distance < (best?.distance ?? .infinity) {
                best = (candidate, distance, torus)
            }
        }
        for surface in drawnSurfaceCharges {
            if surface.shape == .torus {
                for line in surface.slicePolylines(axis: axis, height: height) {
                    for (a, b) in zip(line, line.dropFirst()) {
                        consider(Self.closestPoint(onSegment: a, b, to: p), torus: surface)
                    }
                }
            } else if let slice = surface.slice(axis: axis, height: height) {
                consider(slice.closestPoint(to: p))
            }
        }
        for volume in drawnVolumeCharges where !volume.isInfinite {
            for polygon in volume.crossSectionLoops(axis: axis, height: height, focus: focus, extent: extent) {
                for index in polygon.indices {
                    consider(Self.closestPoint(onSegment: polygon[index], polygon[(index + 1) % polygon.count], to: p))
                }
            }
        }
        guard let best else { return nil }
        var point = best.point
        if let torus = best.torus {
            // La sezione tracciata sulla griglia è precisa a circa 0,2 mm: si porta il punto sulla superficie esatta.
            let exact = torus.closestPoint(to: point)
            if abs(exact[axis] - height) < 5e-4 {
                point = exact
                if abs(exact[axis] - height) < 1e-9 { point[axis] = height }
            }
        }
        return point
    }

    /// Campo sui due lati di una superficie carica attiva quando `p` sta (praticamente) su di essa: attraverso la
    /// superficie la componente normale del campo salta di σ/ε₀, quindi in quel punto non c'è un valore solo.
    struct SurfaceSides {
        var title: String
        var positiveLabel: String
        var negativeLabel: String
        var positive: Vec3
        var negative: Vec3
    }

    func surfaceSides(at p: Vec3) -> SurfaceSides? {
        for surface in activeSurfaceCharges where surface.density != 0 {
            guard surface.distance(to: p) < 1e-6 else { continue }
            let n = surface.normal(at: p)
            let delta = 0.004 * surface.featureSize
            // Limite per estrapolazione lineare da due distanze (errore O(δ²)): E(0) ≈ 2E(δ) − E(2δ).
            func limit(_ side: Double) -> Vec3 {
                field(at: p + n * (side * delta)) * 2 - field(at: p + n * (side * 2 * delta))
            }
            let curved = surface.shape == .sphere || surface.shape == .torus
            return SurfaceSides(title: surface.shape.title,
                                positiveLabel: curved ? "lato esterno" : "lato +n",
                                negativeLabel: curved ? "lato interno" : "lato −n",
                                positive: limit(1), negative: limit(-1))
        }
        return nil
    }

    // MARK: - Annulla e ripeti

    /// Stati precedenti dello scenario (cariche e distribuzioni, unità, numero di linee), dal più vecchio al più recente.
    /// Dimostrazione animata in corso: la scena è guidata dal programma e Annulla non la registra.
    var isDemoRunning = false
    private(set) var undoStack: [FieldConfiguration] = []
    private(set) var redoStack: [FieldConfiguration] = []
    /// Istante dell'ultima modifica registrata: le modifiche ravvicinate (trascinamento, digitazione) formano un solo passo.
    @ObservationIgnored private var lastChange = Date.distantPast
    /// Stato appena ripristinato da annulla/ripeti: la modifica che ne risulta non va registrata come nuova azione.
    @ObservationIgnored private var pendingRestore: FieldConfiguration?
    private let maxUndoSteps = 200
    private let undoCoalescingInterval = 0.6

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    /// Da chiamare a ogni modifica della configurazione (la vista la osserva): registra lo stato precedente.
    func configurationDidChange(from old: FieldConfiguration, to new: FieldConfiguration) {
        // Le modifiche fatte dalla dimostrazione animata non entrano nella cronologia.
        if isDemoRunning { return }
        if let expected = pendingRestore {
            pendingRestore = nil
            if expected == new { return }
        }
        let now = Date()
        if now.timeIntervalSince(lastChange) > undoCoalescingInterval {
            undoStack.append(old)
            if undoStack.count > maxUndoSteps { undoStack.removeFirst() }
        }
        lastChange = now
        redoStack.removeAll()
    }

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(configuration)
        restore(previous)
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(configuration)
        restore(next)
    }

    private func restore(_ state: FieldConfiguration) {
        // L'azione successiva deve avere un passo suo, anche se arriva subito dopo.
        lastChange = .distantPast
        if state != configuration { pendingRestore = state }
        apply(state)
    }

    var configuration: FieldConfiguration {
        FieldConfiguration(sources: sources,
                           lineCharges: lineCharges,
                           surfaceCharges: surfaceCharges,
                           volumeCharges: volumeCharges,
                           linesForLargestSource: linesForLargestSource,
                           chargeUnit: chargeUnit,
                           fieldKind: fieldKind)
    }

    func apply(_ configuration: FieldConfiguration) {
        sources = configuration.sources
        lineCharges = configuration.lineCharges
        surfaceCharges = configuration.surfaceCharges
        volumeCharges = configuration.volumeCharges
        linesForLargestSource = min(max(configuration.linesForLargestSource, 4), 64)
        chargeUnit = configuration.chargeUnit
        fieldKind = configuration.fieldKind
    }

    /// Passa a un altro tipo di campo. Lo scenario corrente viene conservato e, tornando indietro, ripristinato;
    /// un campo mai usato parte vuoto.
    func switchField(to kind: FieldKind) {
        guard kind != fieldKind else { return }
        stashedConfigurations[fieldKind] = configuration
        probe = nil
        stopParticle()
        clearPath()
        let empty = FieldConfiguration(sources: [], lineCharges: [], surfaceCharges: [], volumeCharges: [],
                                       linesForLargestSource: linesForLargestSource,
                                       chargeUnit: kind == .electric ? .microcoulomb : .millicoulomb, fieldKind: kind)
        apply(stashedConfigurations[kind] ?? empty)
    }

    /// Distanza in metri fra le cariche; definita solo quando le sorgenti sono esattamente due.
    var separation: Double? {
        guard sources.count == 2 else { return nil }
        return (sources[1].position - sources[0].position).length
    }

    /// Imposta la distanza fra le due cariche mantenendo il loro punto medio e la
    /// direzione della congiungente (se coincidono, si dispongono lungo x).
    func setSeparation(_ distance: Double) {
        guard sources.count == 2, distance.isFinite else { return }
        let d = max(distance, 0.01)
        let a = sources[0].position
        let b = sources[1].position
        let midpoint = (a + b) / 2
        let current = (b - a).length
        let direction = current > 1e-9 ? (b - a) / current : Vec3(x: 1, y: 0, z: 0)
        sources[0].position = midpoint - direction * (d / 2)
        sources[1].position = midpoint + direction * (d / 2)
    }

    /// Aggiunge una sorgente di ±1 nell'unità di carica corrente.
    func addSource(sign: Double) {
        let position = Vec3(x: Double.random(in: -5...5), y: Double.random(in: -3...3),
                            z: viewMode == .spatial ? Double.random(in: -3...3) : 0)
        sources.append(FieldSource(position: position, strength: (fieldKind == .electric ? sign : 1) * unitFactor))
    }
}
