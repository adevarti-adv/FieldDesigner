//
//  VolumeCharge.swift
//  FieldDesigner
//

import Foundation

/// Distribuzione volumica di carica con densità uniforme ρ (in C/m³).
///
/// Forme: sfera piena, cilindro infinito, lastra (spessore finito, estensione infinita), parallelepipedo e toro
/// pieno (le prime quattro sono convesse). Il campo è esatto nelle prime quattro forme: teorema di Gauss per sfera,
/// cilindro e lastra, formula chiusa con arcotangenti e logaritmi per il parallelepipedo. Quello del toro si
/// calcola per quadratura: una somma di anelli carichi (formula chiusa) sulla sezione del tubo.
nonisolated struct VolumeCharge: Identifiable, Hashable, Codable {
    enum Shape: String, Codable, CaseIterable, Identifiable {
        case ball, cylinder, slab, box, torus

        var id: Self { self }

        var title: String {
            switch self {
            case .ball: "Sfera piena"
            case .cylinder: "Cilindro infinito"
            case .slab: "Lastra"
            case .box: "Parallelepipedo"
            case .torus: "Toro pieno"
            }
        }
    }

    var id = UUID()
    var shape: Shape
    /// Centro della sfera o del parallelepipedo; un punto dell'asse del cilindro o del piano medio della lastra.
    var center: Vec3
    /// Asse del cilindro, normale della lastra, terzo asse (profondità) del parallelepipedo.
    var normal: Vec3
    /// Dimensione del parallelepipedo lungo il primo asse (u), in metri.
    var width: Double
    /// Dimensione del parallelepipedo lungo il secondo asse (v), in metri.
    var height: Double
    /// Profondità del parallelepipedo lungo la normale, oppure spessore della lastra, in metri.
    /// Per il toro il raggio del tubo è `height` (vedi `tubeRadius`) e l'asse è la normale.
    var depth: Double
    /// Raggio della sfera o del cilindro, oppure raggio maggiore R del toro (dall'asse al centro del tubo), in metri.
    var radius: Double
    /// Densità volumica di carica in C/m³, con segno.
    var density: Double
    /// Distribuzione disattivata: resta nello scenario ma non genera campo.
    @Activation var isEnabled = true

    init(shape: Shape, center: Vec3 = .zero, normal: Vec3 = Vec3(x: 0, y: 0, z: 1),
         width: Double = 2, height: Double = 2, depth: Double = 2, radius: Double = 1, density: Double) {
        self.shape = shape
        self.center = center
        self.normal = normal
        self.width = width
        self.height = height
        self.depth = depth
        self.radius = radius
        self.density = density
    }

    // MARK: - Geometria

    var unitNormal: Vec3 {
        let length = normal.length
        return length > 1e-12 ? normal / length : Vec3(x: 0, y: 0, z: 1)
    }

    /// Assi (u, v) perpendicolari alla normale, con u × v = normale. Per normale z: u = x, v = y.
    var inPlaneBasis: (u: Vec3, v: Vec3) {
        let n = unitNormal
        let helper = abs(n.x) < 0.9 ? Vec3(x: 1, y: 0, z: 0) : Vec3(x: 0, y: 1, z: 0)
        let u = (helper - n * helper.dot(n)).normalized
        return (u, n.cross(u))
    }

    /// Forme con estensione infinita (cilindro, lastra).
    var isInfinite: Bool { shape == .cylinder || shape == .slab }

    /// Volume in m³ (infinito per cilindro e lastra).
    var volume: Double {
        switch shape {
        case .ball: 4 / 3 * Double.pi * pow(abs(radius), 3)
        case .box: abs(width * height * depth)
        case .torus: 2 * Double.pi * Double.pi * majorRadius * tubeRadius * tubeRadius
        case .cylinder, .slab: .infinity
        }
    }

    /// Carica totale in coulomb; per le forme infinite si usa `referenceLength` come lunghezza di riferimento
    /// (lungo l'asse del cilindro, o lato della porzione quadrata di lastra).
    func totalCharge(referenceLength: Double) -> Double {
        switch shape {
        case .ball, .box, .torus: density * volume
        case .cylinder: density * Double.pi * radius * radius * referenceLength
        case .slab: density * abs(depth) * referenceLength * referenceLength
        }
    }

    /// Punto in coordinate locali (u, v, normale), con origine nel centro.
    private func local(_ p: Vec3) -> Vec3 {
        let (u, v) = inPlaneBasis
        let q = p - center
        return Vec3(x: q.dot(u), y: q.dot(v), z: q.dot(unitNormal))
    }

    /// Il punto è dentro (o sul bordo) del volume.
    func contains(_ p: Vec3) -> Bool {
        let q = p - center
        switch shape {
        case .ball:
            return q.lengthSquared <= radius * radius
        case .cylinder:
            let n = unitNormal
            return (q - n * q.dot(n)).lengthSquared <= radius * radius
        case .slab:
            return abs(q.dot(unitNormal)) <= abs(depth) / 2
        case .box:
            let l = local(p)
            return abs(l.x) <= abs(width) / 2 && abs(l.y) <= abs(height) / 2 && abs(l.z) <= abs(depth) / 2
        case .torus:
            let z = q.dot(unitNormal)
            let rho = (q.lengthSquared - z * z).squareRoot()
            return (rho - majorRadius) * (rho - majorRadius) + z * z <= tubeRadius * tubeRadius
        }
    }

    /// Raggio maggiore del toro (dall'asse al centro del tubo).
    var majorRadius: Double { abs(radius) }
    /// Raggio del tubo del toro: minore di R, altrimenti il toro si autointerseca.
    var tubeRadius: Double { min(abs(height), abs(radius) * 0.999) }

    /// Superficie toroidale con la stessa geometria: serve per la maglia, i contorni e le sezioni del toro pieno.
    private var torusShell: SurfaceCharge {
        SurfaceCharge(shape: .torus, center: center, normal: normal, height: height, radius: radius, density: density)
    }

    /// Valori del parametro t per cui il punto `origin + t · direction` è dentro il volume (intervallo, perché
    /// il volume è convesso), o nil se la retta non lo attraversa.
    func rayInterval(origin: Vec3, direction: Vec3) -> (low: Double, high: Double)? {
        let q = origin - center
        let n = unitNormal
        switch shape {
        case .ball:
            return Self.quadraticInterval(offset: q, rate: direction, radius: abs(radius))
        case .cylinder:
            return Self.quadraticInterval(offset: q - n * q.dot(n), rate: direction - n * direction.dot(n),
                                          radius: abs(radius))
        case .slab:
            return Self.slabInterval(offset: q.dot(n), rate: direction.dot(n), half: abs(depth) / 2)
        case .box:
            let (u, v) = inPlaneBasis
            var low = -Double.infinity, high = Double.infinity
            for (axis, half) in [(u, abs(width) / 2), (v, abs(height) / 2), (n, abs(depth) / 2)] {
                guard let part = Self.slabInterval(offset: q.dot(axis), rate: direction.dot(axis), half: half)
                else { return nil }
                low = max(low, part.low)
                high = min(high, part.high)
            }
            return low <= high ? (low, high) : nil
        case .torus:
            // Non convesso: l'intersezione con una retta può essere formata da due intervalli.
            return nil
        }
    }

    private static func slabInterval(offset: Double, rate: Double, half: Double) -> (low: Double, high: Double)? {
        if abs(rate) < 1e-12 {
            return abs(offset) <= half ? (-.infinity, .infinity) : nil
        }
        let t1 = (-half - offset) / rate, t2 = (half - offset) / rate
        return (min(t1, t2), max(t1, t2))
    }

    private static func quadraticInterval(offset: Vec3, rate: Vec3, radius: Double) -> (low: Double, high: Double)? {
        let a = rate.dot(rate)
        let c = offset.dot(offset) - radius * radius
        if a < 1e-24 { return c <= 0 ? (-.infinity, .infinity) : nil }
        let b = offset.dot(rate)
        let discriminant = b * b - a * c
        guard discriminant >= 0 else { return nil }
        let root = discriminant.squareRoot()
        return ((-b - root) / a, (-b + root) / a)
    }

    /// Punto di riferimento per campionare e disegnare: il centro per i volumi finiti, il punto dell'asse
    /// (o del piano medio) più vicino a `focus` per quelli infiniti.
    private func reference(focus: Vec3) -> Vec3 {
        let n = unitNormal
        switch shape {
        case .ball, .box, .torus: return center
        case .cylinder: return center + n * (focus - center).dot(n)
        case .slab: return focus - n * (focus - center).dot(n)
        }
    }

    /// Semilato del cubo che contiene la parte da campionare e disegnare.
    private func halfSize(extent: Double) -> Double {
        switch shape {
        case .ball: abs(radius)
        case .torus: majorRadius + tubeRadius
        case .box: (width * width + height * height + depth * depth).squareRoot() / 2
        case .cylinder, .slab: extent
        }
    }

    /// Punti dentro il volume su un reticolo regolare centrato nel punto di riferimento (quindi con le stesse
    /// simmetrie del volume). Il passo si infittisce finché i punti non raggiungono `count`. Con `slice` i punti
    /// stanno nel piano {coordinata `axis` = `height`}, cioè nella sezione del volume.
    func samplePoints(count: Int, focus: Vec3, extent: Double, slice: (axis: Axis, height: Double)? = nil) -> [Vec3] {
        let origin = reference(focus: focus)
        let half = halfSize(extent: extent)
        let wanted = max(count, 1)
        if shape == .torus, slice == nil { return torusPoints(count: wanted) }
        // Assi del reticolo: quelli del volume (nello spazio), quelli del mondo nella sezione piana.
        var axes: [Vec3]
        if let slice {
            axes = Axis.allCases.filter { $0 != slice.axis }.map { Vec3.unit($0) }
        } else {
            let (u, v) = inPlaneBasis
            axes = [u, v, unitNormal]
        }
        var best: [Vec3] = []
        for cells in 2...(slice == nil ? 40 : 120) {
            var points: [Vec3] = []
            let offsets = (0..<cells).map { half * (2 * (Double($0) + 0.5) / Double(cells) - 1) }
            if let slice {
                var base = origin
                base[slice.axis] = slice.height
                for a in offsets {
                    for b in offsets {
                        let p = base + axes[0] * a + axes[1] * b
                        if contains(p) { points.append(p) }
                    }
                }
            } else {
                for a in offsets {
                    for b in offsets {
                        for c in offsets {
                            let p = origin + axes[0] * a + axes[1] * b + axes[2] * c
                            if contains(p) { points.append(p) }
                        }
                    }
                }
            }
            best = points
            if points.count >= wanted { break }
        }
        return best
    }

    /// Punti del toro pieno con le sue simmetrie: sulla sezione del tubo anelli concentrici (numero di punti multiplo
    /// di 4, quindi simmetrici rispetto all'asse e al piano medio), ripetuti con passo angolare costante attorno
    /// all'asse (numero multiplo di 4) e sfasamento alternato da un anello all'altro.
    private func torusPoints(count: Int) -> [Vec3] {
        let big = majorRadius, small = tubeRadius
        guard big > 1e-12, small > 1e-12 else { return [] }
        // Passo d tale che (area della sezione) × (lunghezza della circonferenza media) / d³ ≈ numero di punti.
        let spacing = pow(2 * Double.pi * Double.pi * big * small * small / Double(count), 1.0 / 3)
        let rings = max(1, Int((small / spacing).rounded()))
        let (u, v) = inPlaneBasis
        let n = unitNormal
        var points: [Vec3] = []
        for i in 0..<rings {
            let s = small * (Double(i) + 0.5) / Double(rings)
            let around = 4 * max(1, Int((2 * Double.pi * s / spacing / 4).rounded()))
            for j in 0..<around {
                let psi = 2 * Double.pi * (Double(j) + 0.5) / Double(around)
                let ringRadius = big + s * cos(psi), height = s * sin(psi)
                // Punti attorno all'asse in proporzione alla lunghezza della circonferenza: densità uniforme.
                let turns = 4 * max(1, Int((2 * Double.pi * ringRadius / spacing / 4).rounded()))
                for k in 0..<turns {
                    let theta = 2 * Double.pi * (Double(k) + (i % 2 == 0 ? 0 : 0.5)) / Double(turns)
                    points.append(center + (u * cos(theta) + v * sin(theta)) * ringRadius + n * height)
                }
            }
        }
        return points
    }

    /// Contorni della sezione con il piano {coordinata `axis` = `height`}, come poligonali chiuse da riempire
    /// con la regola pari-dispari (il toro può dare un anello, due cerchi o una curva più complessa).
    func crossSectionLoops(axis: Axis, height: Double, focus: Vec3, extent: Double) -> [[Vec3]] {
        if shape == .torus { return torusShell.slicePolylines(axis: axis, height: height) }
        return crossSection(axis: axis, height: height, focus: focus, extent: extent).map { [$0] } ?? []
    }

    /// Sezione del volume con il piano {coordinata `axis` = `height`} come poligono convesso (a tratti):
    /// si calcolano le corde parallele a un asse del piano. Se la sezione è stretta rispetto alla finestra
    /// (es. lastra sottile) si ripete il calcolo restringendo la finestra attorno alle corde trovate.
    /// Nil se il piano non attraversa il volume.
    func crossSection(axis: Axis, height: Double, focus: Vec3, extent: Double) -> [Vec3]? {
        let others = Axis.allCases.filter { $0 != axis }
        var origin = reference(focus: focus)
        origin[axis] = height
        let half = halfSize(extent: extent)
        let e1 = Vec3.unit(others[0]), e2 = Vec3.unit(others[1])
        let rows = 96
        var lower = -half, upper = half
        var best: [Vec3]?
        for _ in 0..<4 {
            var left: [Vec3] = [], right: [Vec3] = []
            var firstRow: Int?, lastRow = 0
            for i in 0...rows {
                let start = origin + e2 * (lower + (upper - lower) * Double(i) / Double(rows))
                guard let chord = rayInterval(origin: start, direction: e1) else { continue }
                let low = max(chord.low, -half), high = min(chord.high, half)
                if low <= high {
                    left.append(start + e1 * low)
                    right.append(start + e1 * high)
                    if firstRow == nil { firstRow = i }
                    lastRow = i
                }
            }
            guard let first = firstRow else { return best }
            if left.count >= 2 { best = left + right.reversed() }
            // Sezione ben risolta: fatto. Altrimenti si restringe la finestra alle righe trovate (con un margine).
            if left.count >= rows / 3 { break }
            let step = (upper - lower) / Double(rows)
            lower += step * Double(max(first - 1, 0))
            upper = lower + step * Double(min(lastRow + 1, rows) - max(first - 1, 0))
        }
        return best
    }

    // MARK: - Disegno 3D

    private func corners() -> [Vec3] {
        let (u, v) = inPlaneBasis
        let n = unitNormal
        let a = abs(width) / 2, b = abs(height) / 2, c = abs(depth) / 2
        var result: [Vec3] = []
        // Indice binario: bit 0 → u, bit 1 → v, bit 2 → n.
        for i in 0..<8 {
            result.append(center + u * ((i & 1) == 0 ? -a : a) + v * ((i & 2) == 0 ? -b : b) + n * ((i & 4) == 0 ? -c : c))
        }
        return result
    }

    private func circle(around c: Vec3, e1: Vec3, e2: Vec3, radius r: Double, segments: Int = 72) -> [Vec3] {
        (0...segments).map { i in
            let angle = 2 * Double.pi * Double(i) / Double(segments)
            return c + (e1 * cos(angle) + e2 * sin(angle)) * r
        }
    }

    /// Poligonali per disegnare gli spigoli del volume (le forme infinite si disegnano per un tratto di `extent`).
    func outlines(focus: Vec3, extent: Double) -> [[Vec3]] {
        let (u, v) = inPlaneBasis
        let n = unitNormal
        let o = reference(focus: focus)
        switch shape {
        case .torus:
            return torusShell.outlines(focus: focus, extent: extent)
        case .ball:
            let r = abs(radius)
            let x = Vec3(x: 1, y: 0, z: 0), y = Vec3(x: 0, y: 1, z: 0), z = Vec3(x: 0, y: 0, z: 1)
            return [circle(around: center, e1: x, e2: y, radius: r),
                    circle(around: center, e1: x, e2: z, radius: r),
                    circle(around: center, e1: y, e2: z, radius: r)]
        case .box:
            let c = corners()
            var edges: [[Vec3]] = []
            for i in 0..<8 {
                for bit in [1, 2, 4] where (i & bit) == 0 { edges.append([c[i], c[i | bit]]) }
            }
            return edges
        case .cylinder:
            let r = abs(radius)
            var lines = [circle(around: o - n * extent, e1: u, e2: v, radius: r),
                         circle(around: o, e1: u, e2: v, radius: r),
                         circle(around: o + n * extent, e1: u, e2: v, radius: r)]
            for direction in [u, v, u * -1, v * -1] {
                lines.append([o - n * extent + direction * r, o + n * extent + direction * r])
            }
            return lines
        case .slab:
            let c = abs(depth) / 2
            var lines: [[Vec3]] = []
            for side in [-1.0, 1.0] {
                let m = o + n * (c * side)
                lines.append([m + u * extent + v * extent, m - u * extent + v * extent,
                              m - u * extent - v * extent, m + u * extent - v * extent, m + u * extent + v * extent])
            }
            for (su, sv) in [(1.0, 1.0), (-1.0, 1.0), (-1.0, -1.0), (1.0, -1.0)] {
                lines.append([o - n * c + u * (extent * su) + v * (extent * sv),
                              o + n * c + u * (extent * su) + v * (extent * sv)])
            }
            return lines
        }
    }

    /// Facce da riempire in trasparenza (vuoto per la sfera, che si disegna a parte come cerchio).
    func facePolygons(focus: Vec3, extent: Double) -> [[Vec3]] {
        let (u, v) = inPlaneBasis
        let n = unitNormal
        let o = reference(focus: focus)
        switch shape {
        case .ball:
            return []
        case .torus:
            return torusShell.meshQuads()
        case .box:
            let c = corners()
            // Le sei facce, ciascuna come quattro vertici in ordine ciclico.
            return [[c[0], c[1], c[3], c[2]], [c[4], c[5], c[7], c[6]],
                    [c[0], c[1], c[5], c[4]], [c[2], c[3], c[7], c[6]],
                    [c[0], c[2], c[6], c[4]], [c[1], c[3], c[7], c[5]]]
        case .cylinder:
            let r = abs(radius)
            return [circle(around: o - n * extent, e1: u, e2: v, radius: r, segments: 72),
                    circle(around: o + n * extent, e1: u, e2: v, radius: r, segments: 72)]
        case .slab:
            let c = abs(depth) / 2
            return [-1.0, 1.0].map { side in
                let m = o + n * (c * side)
                return [m + u * extent + v * extent, m - u * extent + v * extent,
                        m - u * extent - v * extent, m + u * extent - v * extent]
            }
        }
    }

    /// Punto per ordinare i volumi dalla camera (centro del volume o punto più vicino a `focus`).
    func orderingPoint(focus: Vec3) -> Vec3 { reference(focus: focus) }

    /// Punti che delimitano il volume, per dimensionare l'area in cui si tracciano le linee
    /// (vuoto per le forme infinite).
    var anchorPoints: [Vec3] {
        switch shape {
        case .ball, .torus:
            let r = shape == .torus ? majorRadius + tubeRadius : abs(radius)
            return [center + Vec3(x: r, y: r, z: r), center - Vec3(x: r, y: r, z: r)]
        case .box:
            return corners()
        case .cylinder, .slab:
            return []
        }
    }
}
