//
//  FieldLineTracer.swift
//  FieldDesigner
//

import Foundation

/// Contenitore per passare ai thread dati che si garantisce di usare senza conflitti (celle distinte, sola lettura).
nonisolated struct UncheckedSendable<T>: @unchecked Sendable {
    let value: T
}

/// Una linea di campo, orientata nel verso del campo.
nonisolated struct FieldLine: Identifiable {
    let id = UUID()
    var points: [Vec3]
}

/// Traccia le linee di campo integrando la direzione normalizzata del campo
/// con il metodo di Runge-Kutta del 4° ordine.
///
/// Le linee partono da piccole circonferenze (modo piano, 2D) o sfere (3D)
/// attorno alle sorgenti, in numero proporzionale alla loro intensità. Se
/// esistono sorgenti da cui il campo esce (es. cariche positive) si usano solo
/// quelle; altrimenti (es. solo cariche negative o solo masse) si integra
/// all'indietro partendo dalle sorgenti in cui il campo entra. In ogni caso le
/// linee risultanti sono orientate nel verso del campo.
nonisolated struct FieldLineTracer {
    let model: any FieldModel
    let sources: [FieldSource]
    let lineCharges: [LineCharge]
    let surfaceCharges: [SurfaceCharge]
    let volumeCharges: [VolumeCharge]
    let bounds: WorldBox
    /// Modo piano: coordinata, lungo la normale del piano, a cui si sezionano le superfici per far partire le linee.
    var sliceHeight = 0.0

    /// Modo piano (2D): se non nil è l'asse normale al piano. Le linee partono da circonferenze nel
    /// piano degli altri due assi e la componente normale del campo è ignorata, così restano nel piano della sorgente.
    var planeNormal: Axis?
    private var planar: Bool { planeNormal != nil }
    /// Dimensione tipica della scena in metri; da essa derivano passo e raggi
    /// (i valori di riferimento valgono per 20 m).
    var lengthScale = 20.0 {
        didSet { neutralThreshold = referenceField(scale: lengthScale) * 1e-6 }
    }
    /// Numero di linee della sorgente più intensa; le altre in proporzione all'intensità.
    /// Così il disegno non dipende dall'ordine di grandezza delle intensità (pC o C).
    var linesForLargestSource = 16
    var maxSteps = 8000
    /// Condizione di arresto aggiuntiva, valutata dopo ogni passo (es. punto uscito dalla finestra
    /// visibile): il punto che la soddisfa è l'ultimo della linea. Le sorgenti hanno la precedenza.
    var stopWhen: ((Vec3) -> Bool)?

    /// Raggio della circonferenza/sfera di partenza attorno a ogni sorgente.
    private var seedRadius: Double { lengthScale * 0.0015 }
    /// Distanza sotto cui la linea si considera terminata su una sorgente.
    private var captureRadius: Double { seedRadius * 0.67 }
    /// Passo massimo di integrazione, usato lontano dalle sorgenti.
    private var maxStep: Double { lengthScale * 0.004 }
    /// Passo minimo, vicino alle sorgenti: resta sotto il raggio di cattura per non scavalcarlo.
    private var minStep: Double { seedRadius * 0.2 }

    /// Passo adattivo: proporzionale alla distanza dalla sorgente più vicina, così le linee restano
    /// ben risolte anche a ingrandimenti molto alti attorno alle cariche, senza moltiplicare i passi lontano da esse.
    private func stepSize(at p: Vec3) -> Double {
        stepSize(nearest: nearestDistance(at: p))
    }

    private func stepSize(nearest: Double) -> Double {
        min(maxStep, max(minStep, nearest * 0.15))
    }

    /// Distanza dalla sorgente (puntiforme, lineare o superficiale) più vicina.
    private func nearestDistance(at p: Vec3) -> Double {
        var nearest = Double.infinity
        for source in sources {
            nearest = min(nearest, (source.position - p).length)
        }
        for line in lineCharges {
            nearest = min(nearest, line.distance(to: p))
        }
        for surface in surfaceCharges {
            nearest = min(nearest, surface.distance(to: p))
        }
        return nearest
    }

    /// Intensità di campo sotto cui un punto è considerato neutro (relativa alla scala delle sorgenti).
    private var neutralThreshold: Double = 0

    /// Carica totale della sorgente più intensa (per il filo infinito si usa la larghezza della scena come lunghezza).
    private var largestStrength: Double {
        let points = sources.map { abs($0.strength) }
        let lines = lineCharges.map { abs($0.totalCharge(infiniteLength: lengthScale)) }
        let surfaces = surfaceCharges.map { abs($0.totalCharge(infiniteArea: lengthScale * lengthScale)) }
        let volumes = volumeCharges.map { abs($0.totalCharge(referenceLength: lengthScale)) }
        return (points + lines + surfaces + volumes).max() ?? 0
    }

    /// Centro dei limiti: intorno ad esso si campiona il filo infinito.
    private var focus: Vec3 { (bounds.min + bounds.max) / 2 }

    /// Campo totale delle sorgenti puntiformi e delle distribuzioni lineari.
    private func totalField(at p: Vec3) -> Vec3 {
        var total = model.field(at: p, sources: sources)
        if !lineCharges.isEmpty { total = total + model.field(at: p, lineCharges: lineCharges) }
        if !surfaceCharges.isEmpty { total = total + model.field(at: p, surfaceCharges: surfaceCharges) }
        if !volumeCharges.isEmpty { total = total + model.field(at: p, volumeCharges: volumeCharges) }
        return total
    }

    init(model: any FieldModel, sources: [FieldSource], lineCharges: [LineCharge] = [],
         surfaceCharges: [SurfaceCharge] = [], volumeCharges: [VolumeCharge] = [], bounds: WorldBox) {
        self.model = model
        self.sources = sources
        self.lineCharges = lineCharges
        self.surfaceCharges = surfaceCharges
        self.volumeCharges = volumeCharges
        self.bounds = bounds
        neutralThreshold = referenceField(scale: lengthScale) * 1e-6
    }

    /// Campo di riferimento della scena (per la soglia di neutralità): quello della sorgente più intensa a una distanza
    /// che vale 1 m per la scala predefinita di 20 m e cresce in proporzione alla scala. Così la soglia ha senso anche
    /// per scene molto grandi o molto piccole (pianeti, atomi).
    private func referenceField(scale: Double) -> Double {
        let distance = scale / 20
        var reference = 0.0
        if let largest = sources.max(by: { abs($0.strength) < abs($1.strength) }) {
            let probe = largest.position + Vec3(x: distance, y: 0, z: 0)
            reference = model.field(at: probe, sources: [largest]).length
        }
        for line in lineCharges {
            let sample = line.samplePoints(count: 1, focus: .zero, extent: 1)[0].point + Vec3(x: distance, y: 0, z: 0)
            reference = max(reference, model.field(at: sample, lineCharges: [line]).length)
        }
        for surface in surfaceCharges {
            let sample = surface.closestPoint(to: .zero) + surface.unitNormal * distance
            reference = max(reference, model.field(at: sample, surfaceCharges: [surface]).length)
        }
        for volume in volumeCharges {
            // Campo a una distanza pari alle dimensioni tipiche del volume (nell'origine se è infinito o centrato lì).
            let size = max(volume.anchorPoints.map { ($0 - volume.center).length }.max() ?? 1, 1e-3)
            let sample = volume.center + Vec3(x: size, y: 0, z: 0) * 1.5
            reference = max(reference, model.field(at: sample, volumeCharges: [volume]).length)
        }
        return max(reference, Double.leastNormalMagnitude * 1e6)
    }

    /// Direzioni di partenza attorno a un punto di una distribuzione lineare, nel piano perpendicolare alla tangente
    /// (in modo piano: nel piano di proiezione, perpendicolari alla tangente proiettata).
    private func crossSectionDirections(tangent: Vec3) -> [Vec3] {
        if let normal = planeNormal {
            let n = Vec3.unit(normal)
            let projected = tangent - n * tangent.dot(n)
            if projected.length > 1e-6 {
                let u = n.cross(projected).normalized
                return [u, u * -1]
            }
            // Il filo attraversa il piano: nella sezione appare come un punto.
            return seedDirections(count: 8)
        }
        let (e1, e2) = LineCharge.perpendicularBasis(to: tangent)
        return (0..<6).map { i in
            let angle = 2 * Double.pi * (Double(i) + 0.5) / 6
            return e1 * cos(angle) + e2 * sin(angle)
        }
    }

    func lines() -> [FieldLine] {
        var emitting: [(start: Vec3, source: Vec3)] = []
        var absorbing: [(start: Vec3, source: Vec3)] = []

        let largestStrength = self.largestStrength
        for source in sources where source.strength != 0 && largestStrength > 0 {
            let share = abs(source.strength) / largestStrength
            // In 3D servono più linee che in 2D per una densità visiva simile.
            let base = Double(linesForLargestSource) * (planar ? 1 : 2)
            let count = max(4, min(planar ? 64 : 128, Int((share * base).rounded())))
            for u in seedDirections(count: count) {
                let start = source.position + u * seedRadius
                let f = totalField(at: start)
                if f.dot(u) > 0 {
                    emitting.append((start, source.position))
                } else {
                    absorbing.append((start, source.position))
                }
            }
        }

        // Distribuzioni lineari: si parte da punti equidistribuiti su di esse, in direzione perpendicolare.
        for line in lineCharges where line.density != 0 && largestStrength > 0 {
            let share = abs(line.totalCharge(infiniteLength: lengthScale)) / largestStrength
            let along = max(6, min(80, Int((share * Double(linesForLargestSource) * (planar ? 1.5 : 2.5)).rounded())))
            for sample in line.samplePoints(count: along, focus: focus, extent: lengthScale) {
                for u in crossSectionDirections(tangent: sample.tangent) {
                    let start = sample.point + u * seedRadius
                    if totalField(at: start).dot(u) > 0 {
                        emitting.append((start, sample.point))
                    } else {
                        absorbing.append((start, sample.point))
                    }
                }
            }
        }

        // Distribuzioni superficiali. In 3D le linee partono da punti equidistribuiti sulla superficie, lungo la
        // normale da entrambi i lati; in modo piano si usa la sezione della superficie con il piano, come per un filo.
        for surface in surfaceCharges where surface.density != 0 && largestStrength > 0 {
            let share = abs(surface.totalCharge(infiniteArea: lengthScale * lengthScale)) / largestStrength
            var seeds: [(start: Vec3, origin: Vec3, direction: Vec3)] = []
            if let normal = planeNormal, surface.shape == .torus {
                // La sezione del toro è data come poligonali: i punti di partenza sono equidistanti lungo la curva.
                let polylines = surface.slicePolylines(axis: normal, height: sliceHeight)
                let total = polylines.reduce(0.0) { sum, line in
                    sum + zip(line, line.dropFirst()).reduce(0.0) { $0 + ($1.1 - $1.0).length }
                }
                let along = max(8, min(100, Int((share * Double(linesForLargestSource) * 2).rounded())))
                let spacing = total / Double(along)
                let inPlane = Axis.allCases.filter { $0 != normal }
                if spacing > 0 {
                    for line in polylines where line.count >= 3 {
                        // Ogni curva chiusa è percorsa da raggi uscenti dal suo baricentro, a passo angolare costante
                        // (numero di raggi multiplo di 4): i punti di partenza hanno le simmetrie della curva.
                        let length = zip(line, line.dropFirst()).reduce(0.0) { $0 + ($1.1 - $1.0).length }
                        let rays = 4 * max(1, Int((length / spacing / 4).rounded()))
                        let c = line.reduce(Vec3.zero) { $0 + $1 } * (1 / Double(line.count))
                        for j in 0..<rays {
                            let angle = 2 * Double.pi * (Double(j) + 0.5) / Double(rays)
                            let dx = cos(angle), dy = sin(angle)
                            // Primo segmento che il raggio attraversa (a distanza positiva).
                            for (a, b) in zip(line, line.dropFirst()) {
                                let ax = a[inPlane[0]] - c[inPlane[0]], ay = a[inPlane[1]] - c[inPlane[1]]
                                let bx = b[inPlane[0]] - c[inPlane[0]], by = b[inPlane[1]] - c[inPlane[1]]
                                let sa = ax * dy - ay * dx, sb = bx * dy - by * dx
                                guard sa * sb <= 0, sa != sb else { continue }
                                let t = sa / (sa - sb)
                                let point = a + (b - a) * t
                                let along = (point[inPlane[0]] - c[inPlane[0]]) * dx + (point[inPlane[1]] - c[inPlane[1]]) * dy
                                guard along > 0, (b - a).length > 1e-12 else { continue }
                                let tangent = (b - a).normalized
                                for u in crossSectionDirections(tangent: tangent) {
                                    seeds.append((point + u * seedRadius, point, u))
                                }
                                break
                            }
                        }
                    }
                }
            } else if let normal = planeNormal {
                let curves = surface.seedCurves(axis: normal, height: sliceHeight)
                let along = max(6, min(80, Int((share * Double(linesForLargestSource) * 1.5).rounded())))
                let perimeter = curves.reduce(0) { $0 + $1.length }
                for curve in curves {
                    // Un contorno poligonale divide i punti di partenza fra i lati in proporzione alla lunghezza.
                    let count = curves.count == 1 ? along : max(3, Int((Double(along) * curve.length / perimeter).rounded()))
                    for sample in curve.samplePoints(count: count, focus: focus, extent: lengthScale) {
                        for u in crossSectionDirections(tangent: sample.tangent) {
                            seeds.append((sample.point + u * seedRadius, sample.point, u))
                        }
                    }
                }
            } else {
                let count = max(16, min(160, Int((share * Double(linesForLargestSource) * 5).rounded())))
                for point in surface.samplePoints(count: count, focus: focus, extent: lengthScale) {
                    let n = surface.normal(at: point)
                    for u in [n, n * -1] {
                        seeds.append((point + u * seedRadius, point, u))
                    }
                }
            }
            for seed in seeds {
                let f = totalField(at: seed.start)
                // Dentro un guscio sferico il campo è nullo: non c'è nessuna linea da tracciare.
                guard f.length > neutralThreshold else { continue }
                if f.dot(seed.direction) > 0 {
                    emitting.append((seed.start, seed.origin))
                } else {
                    absorbing.append((seed.start, seed.origin))
                }
            }
        }

        // Le linee sono indipendenti fra loro: si tracciano in parallelo su tutti i core. I risultati sono
        // scritti per indice, quindi ordine e valori sono identici al calcolo sequenziale.
        // Distribuzioni volumiche: le linee nascono (ρ > 0) o finiscono (ρ < 0) in tutto il volume, quindi si parte
        // da punti equidistribuiti al suo interno, senza spostamento. In modo piano si usa la sezione con il piano.
        for volume in volumeCharges where volume.density != 0 && largestStrength > 0 {
            let share = abs(volume.totalCharge(referenceLength: lengthScale)) / largestStrength
            let count = planar ? max(8, min(80, Int((share * Double(linesForLargestSource) * 1.5).rounded())))
                               : max(16, min(160, Int((share * Double(linesForLargestSource) * 5).rounded())))
            let slice = planeNormal.map { (axis: $0, height: sliceHeight) }
            for point in volume.samplePoints(count: count, focus: focus, extent: lengthScale, slice: slice) {
                var f = totalField(at: point)
                if let normal = planeNormal { f[normal] = 0 }
                guard f.length > neutralThreshold else { continue }
                if volume.density * model.sourceSign > 0 {
                    emitting.append((point, point))
                } else {
                    absorbing.append((point, point))
                }
            }
        }

        var result: [FieldLine] = []
        let forward = traceAll(emitting.map(\.start), direction: 1)
        for (seed, traced) in zip(emitting, forward) {
            result.append(FieldLine(points: [seed.source] + traced.points))
        }
        // Linee che entrano nelle sorgenti negative: integrando all'indietro si ottiene la linea al contrario, che si
        // rovescia. Se ci sono sorgenti da cui il campo esce, quelle che partono da una di esse sono già tracciate
        // (da quella sorgente): qui restano solo le linee che arrivano da lontano, cioè che non hanno origine su
        // nessuna sorgente.
        let backward = traceAll(absorbing.map(\.start), direction: -1)
        for (seed, traced) in zip(absorbing, backward) {
            guard emitting.isEmpty || !traced.captured else { continue }
            result.append(FieldLine(points: traced.points.reversed() + [seed.source]))
        }
        return result
    }

    /// Traccia in parallelo una linea per ogni punto di partenza; il risultato i-esimo corrisponde a `starts[i]`.
    private func traceAll(_ starts: [Vec3], direction: Double) -> [(points: [Vec3], captured: Bool)] {
        guard !starts.isEmpty else { return [] }
        // Pochi punti di partenza: il costo di coordinare i thread supera il guadagno.
        guard starts.count > 3 else { return starts.map { traceDetailed(from: $0, direction: direction) } }
        var output = [(points: [Vec3], captured: Bool)?](repeating: nil, count: starts.count)
        output.withUnsafeMutableBufferPointer { buffer in
            let slots = UncheckedSendable(value: buffer)
            let tracer = UncheckedSendable(value: self)
            DispatchQueue.concurrentPerform(iterations: starts.count) { i in
                // Ogni iterazione scrive solo nella propria cella: nessuna condivisione.
                slots.value[i] = tracer.value.traceDetailed(from: starts[i], direction: direction)
            }
        }
        return output.map { $0 ?? (points: [], captured: false) }
    }

    /// Linea di campo che passa per `point`: si integra in avanti e all'indietro e si uniscono i due tratti,
    /// così la linea è orientata nel verso del campo e termina sulle sorgenti (o sui limiti).
    /// Nil se in `point` il campo è nullo.
    func line(through point: Vec3) -> FieldLine? {
        let ahead = trace(from: point, direction: 1)
        let behind = trace(from: point, direction: -1)
        // `behind` parte da `point` e va contro il campo: rovesciata finisce in `point`, che è già il primo punto di `ahead`.
        let points = Array(behind.reversed().dropLast()) + ahead
        return points.count >= 3 ? FieldLine(points: points) : nil
    }

    /// Direzioni di partenza: punti equidistribuiti su una circonferenza (2D) o su una sfera (3D, spirale di Fibonacci).
    private func seedDirections(count: Int) -> [Vec3] {
        if let normal = planeNormal {
            let inPlane = Axis.allCases.filter { $0 != normal }
            return (0..<count).map { i in
                let angle = 2 * Double.pi * (Double(i) + 0.5) / Double(count)
                var u = Vec3.zero
                u[inPlane[0]] = cos(angle)
                u[inPlane[1]] = sin(angle)
                return u
            }
        }
        let goldenAngle = Double.pi * (3 - 5.0.squareRoot())
        return (0..<count).map { i in
            let z = 1 - 2 * (Double(i) + 0.5) / Double(count)
            let r = (1 - z * z).squareRoot()
            let phi = goldenAngle * Double(i)
            return Vec3(x: r * cos(phi), y: r * sin(phi), z: z)
        }
    }

    // MARK: - Integrazione

    /// Direzione unitaria del campo (con segno `direction`), o nil in un punto neutro.
    private func unitField(at p: Vec3, direction: Double) -> Vec3? {
        var f = totalField(at: p)
        if let normal = planeNormal { f[normal] = 0 }
        let length = f.length
        guard length.isFinite, length > neutralThreshold else { return nil }
        return f * (direction / length)
    }

    private func rk4Step(from p: Vec3, direction: Double, h: Double) -> Vec3? {
        guard let k1 = unitField(at: p, direction: direction),
              let k2 = unitField(at: p + k1 * (h / 2), direction: direction),
              let k3 = unitField(at: p + k2 * (h / 2), direction: direction),
              let k4 = unitField(at: p + k3 * h, direction: direction)
        else { return nil }
        return p + (k1 + k2 * 2 + k3 * 2 + k4) * (h / 6)
    }

    /// Restituisce i punti a partire da `start` (incluso) fino a uscita dai limiti,
    /// arrivo su una sorgente, punto neutro o numero massimo di passi.
    private func trace(from start: Vec3, direction: Double) -> [Vec3] {
        traceDetailed(from: start, direction: direction).points
    }

    /// Come `trace`, indicando anche se la linea termina su una sorgente (`captured`) invece che ai limiti,
    /// in un punto neutro o di equilibrio.
    private func traceDetailed(from start: Vec3, direction: Double) -> (points: [Vec3], captured: Bool) {
        var points = [start]
        var p = start
        var captured = false
        var h = stepSize(at: p)
        for _ in 0..<maxSteps {
            guard let next = rk4Step(from: p, direction: direction, h: h) else { break }
            p = next
            if !bounds.contains(p) {
                points.append(p)
                break
            }
            // Una sola ricerca della distanza minima serve per la cattura, per il passo successivo e per lo stallo.
            let nearest = nearestDistance(at: p)
            h = stepSize(nearest: nearest)
            if nearest < captureRadius, let target = sources.first(where: { ($0.position - p).length < captureRadius }) {
                points.append(target.position)
                captured = true
                break
            }
            if nearest < captureRadius, let line = lineCharges.first(where: { $0.distance(to: p) < captureRadius }) {
                points.append(line.closestPoint(to: p))
                captured = true
                break
            }
            if nearest < captureRadius, let surface = surfaceCharges.first(where: { $0.distance(to: p) < captureRadius }) {
                points.append(surface.closestPoint(to: p))
                captured = true
                break
            }
            // In un volume la linea finisce se ci entra nel verso in cui la carica la assorbe (ρ < 0 seguendo il campo,
            // ρ > 0 all'indietro): dentro una distribuzione le linee non hanno una sorgente puntuale su cui fermarsi.
            if volumeCharges.contains(where: { $0.density * model.sourceSign * direction < 0 && $0.contains(p) }) {
                points.append(p)
                captured = true
                break
            }
            if stopWhen?(p) == true {
                points.append(p)
                break
            }
            points.append(p)
            // Punto di equilibrio stabile (il campo si annulla e le linee vi convergono, come nell'anello
            // con altre cariche): il passo normalizzato oscilla senza avanzare, quindi ci si ferma.
            if points.count > 40, (p - points[points.count - 41]).length < 5 * h {
                break
            }
        }
        return (points, captured)
    }
}

/// Memorizza l'ultimo insieme di linee calcolato: finché sorgenti, impostazioni e
/// limiti non cambiano (es. si ruota la camera 3D o si sposta la sonda) non si ritraccia.
final class FieldLineCache {
    struct Key: Hashable {
        var sources: [FieldSource]
        var lineCharges: [LineCharge]
        var surfaceCharges: [SurfaceCharge]
        var volumeCharges: [VolumeCharge]
        var sliceHeight: Double
        var modelName: String
        var linesForLargestSource: Int
        var planeNormal: Axis?
        var lengthScale: Double
        var bounds: WorldBox
    }

    private var key: Key?
    private var cached: [FieldLine] = []

    func lines(for key: Key, compute: () -> [FieldLine]) -> [FieldLine] {
        if self.key != key {
            cached = compute()
            self.key = key
        }
        return cached
    }
}
