//
//  SurfaceCharge.swift
//  FieldDesigner
//

import Foundation

/// Distribuzione superficiale di carica con densità uniforme σ (in C/m²).
///
/// Forme: piano infinito, rettangolo, disco, guscio sferico. Il campo è esatto per il piano, il guscio,
/// il rettangolo (formula chiusa con arcotangenti e logaritmi) e il disco sull'asse; il disco fuori asse
/// non ha una formula elementare e si calcola per somma di elementi di superficie.
nonisolated struct SurfaceCharge: Identifiable, Hashable, Codable {
    enum Shape: String, Codable, CaseIterable, Identifiable {
        case plane, rectangle, disc, sphere, torus

        var id: Self { self }

        var title: String {
            switch self {
            case .plane: "Piano infinito"
            case .rectangle: "Rettangolo"
            case .disc: "Disco"
            case .sphere: "Guscio sferico"
            case .torus: "Toro"
            }
        }
    }

    var id = UUID()
    var shape: Shape
    /// Un punto del piano, oppure il centro del rettangolo, del disco o del guscio.
    var center: Vec3
    /// Normale al piano, al rettangolo o al disco (non usata dal guscio).
    var normal: Vec3
    /// Dimensione del rettangolo lungo il primo asse del suo piano, in metri.
    var width: Double
    /// Dimensione del rettangolo lungo il secondo asse del suo piano, in metri.
    /// Per il toro è il raggio del tubo (raggio minore).
    var height: Double
    /// Raggio del disco o del guscio, in metri. Per il toro è il raggio maggiore (dal centro all'asse del tubo).
    var radius: Double
    /// Densità superficiale di carica in C/m², con segno.
    var density: Double
    /// Distribuzione disattivata: resta nello scenario ma non genera campo.
    @Activation var isEnabled = true

    init(shape: Shape, center: Vec3 = .zero, normal: Vec3 = Vec3(x: 0, y: 0, z: 1),
         width: Double = 2, height: Double = 2, radius: Double = 1, density: Double) {
        self.shape = shape
        self.center = center
        self.normal = normal
        self.width = width
        self.height = height
        self.radius = radius
        self.density = density
    }

    // MARK: - Geometria

    var unitNormal: Vec3 {
        let length = normal.length
        return length > 1e-12 ? normal / length : Vec3(x: 0, y: 0, z: 1)
    }

    /// Assi (u, v) del piano della superficie, con u × v = normale. Per normale z: u = x, v = y.
    var inPlaneBasis: (u: Vec3, v: Vec3) {
        let n = unitNormal
        let helper = abs(n.x) < 0.9 ? Vec3(x: 1, y: 0, z: 0) : Vec3(x: 0, y: 1, z: 0)
        let u = (helper - n * helper.dot(n)).normalized
        return (u, n.cross(u))
    }

    /// Toro: raggio maggiore e raggio del tubo (limitato sotto il maggiore, altrimenti la superficie si autointerseca).
    var majorRadius: Double { abs(radius) }
    var tubeRadius: Double { min(abs(height), abs(radius) * 0.999) }

    /// Toro: direzione radiale (perpendicolare all'asse) del punto `q`, dato rispetto al centro.
    private func torusRadialDirection(_ q: Vec3) -> Vec3 {
        let n = unitNormal
        let inPlane = q - n * q.dot(n)
        if inPlane.length > 1e-12 { return inPlane.normalized }
        return inPlaneBasis.u
    }

    /// Lunghezza tipica della superficie (per scegliere distanze piccole ma non troppo vicine alla superficie).
    var featureSize: Double {
        switch shape {
        case .plane: 1
        case .rectangle: max(min(abs(width), abs(height)) / 2, 1e-6)
        case .disc, .sphere: max(abs(radius), 1e-6)
        case .torus: tubeRadius
        }
    }

    /// Area in m² (infinita per il piano).
    var area: Double {
        switch shape {
        case .plane: .infinity
        case .rectangle: abs(width * height)
        case .disc: Double.pi * radius * radius
        case .sphere: 4 * Double.pi * radius * radius
        case .torus: 4 * Double.pi * Double.pi * majorRadius * tubeRadius
        }
    }

    /// Carica totale in coulomb; per il piano infinito si usa `infiniteArea` come area di riferimento.
    func totalCharge(infiniteArea: Double) -> Double {
        density * (shape == .plane ? infiniteArea : area)
    }

    /// Punto della superficie più vicino a `p`.
    func closestPoint(to p: Vec3) -> Vec3 {
        let n = unitNormal
        let q = p - center
        switch shape {
        case .plane:
            return p - n * q.dot(n)
        case .rectangle:
            let (u, v) = inPlaneBasis
            let s = min(max(q.dot(u), -abs(width) / 2), abs(width) / 2)
            let t = min(max(q.dot(v), -abs(height) / 2), abs(height) / 2)
            return center + u * s + v * t
        case .disc:
            let inPlane = q - n * q.dot(n)
            let rho = inPlane.length
            let r = abs(radius)
            return center + (rho > r ? inPlane * (r / rho) : inPlane)
        case .sphere:
            let length = q.length
            let direction = length > 1e-12 ? q / length : Vec3(x: 1, y: 0, z: 0)
            return center + direction * abs(radius)
        case .torus:
            // Centro del tubo sulla circonferenza del raggio maggiore nella direzione del punto; poi si sale sul tubo.
            let tubeCenter = center + torusRadialDirection(q) * majorRadius
            let w = p - tubeCenter
            let direction = w.length > 1e-12 ? w.normalized : torusRadialDirection(q)
            return tubeCenter + direction * tubeRadius
        }
    }

    func distance(to p: Vec3) -> Double {
        (p - closestPoint(to: p)).length
    }

    /// Normale della superficie nel punto `point` (radiale per il guscio).
    func normal(at point: Vec3) -> Vec3 {
        switch shape {
        case .sphere:
            return (point - center).normalized
        case .torus:
            let q = point - center
            return (point - (center + torusRadialDirection(q) * majorRadius)).normalized
        default:
            return unitNormal
        }
    }

    /// Punti distribuiti sulla superficie. Il piano infinito si campiona in un quadrato di lato 2·`extent`
    /// attorno al punto più vicino a `focus`.
    func samplePoints(count: Int, focus: Vec3, extent: Double) -> [Vec3] {
        let n = max(count, 1)
        let (u, v) = inPlaneBasis
        switch shape {
        case .rectangle, .plane:
            let (sizeU, sizeV, origin): (Double, Double, Vec3) = shape == .plane
                ? (2 * extent, 2 * extent, closestPoint(to: focus))
                : (abs(width), abs(height), center)
            let aspect = sizeV > 1e-12 ? sizeU / sizeV : 1
            let nu = max(2, Int((Double(n) * aspect).squareRoot().rounded()))
            let nv = max(2, n / nu)
            var points: [Vec3] = []
            for i in 0..<nu {
                for j in 0..<nv {
                    let s = sizeU * ((Double(i) + 0.5) / Double(nu) - 0.5)
                    let t = sizeV * ((Double(j) + 0.5) / Double(nv) - 0.5)
                    points.append(origin + u * s + v * t)
                }
            }
            return points
        case .disc:
            // Anelli concentrici equidistanti; su ognuno un numero di punti multiplo di 4 (proporzionale al raggio),
            // con sfasamento alternato: il disegno ha le simmetrie del disco.
            let radius = abs(self.radius)
            let spacing = radius * (Double.pi / Double(n)).squareRoot()
            let rings = max(1, Int((radius / spacing).rounded()))
            var points: [Vec3] = []
            for k in 0..<rings {
                let r = radius * (Double(k) + 0.5) / Double(rings)
                let m = 4 * max(1, Int((2 * Double.pi * r / spacing / 4).rounded()))
                for j in 0..<m {
                    let angle = 2 * Double.pi * (Double(j) + (k % 2 == 0 ? 0 : 0.5)) / Double(m)
                    points.append(center + u * (r * cos(angle)) + v * (r * sin(angle)))
                }
            }
            return points
        case .sphere:
            // Fasce di uguale area (numero dispari, così l'equatore è una fascia), stesso numero di punti per fascia
            // (multiplo di 4) e sfasamento alternato: simmetrico rispetto agli assi e all'equatore.
            var bands = max(1, Int((Double(n) / 2).squareRoot().rounded()))
            if bands % 2 == 0 { bands += 1 }
            let m = 4 * max(1, Int((Double(n) / Double(bands) / 4).rounded()))
            var points: [Vec3] = []
            for k in 0..<bands {
                let z = 1 - 2 * (Double(k) + 0.5) / Double(bands)
                let r = (1 - z * z).squareRoot()
                for j in 0..<m {
                    let phi = 2 * Double.pi * (Double(j) + (k % 2 == 0 ? 0 : 0.5)) / Double(m)
                    points.append(center + Vec3(x: r * cos(phi), y: r * sin(phi), z: z) * abs(radius))
                }
            }
            return points
        case .torus:
            // Anelli di uguale area lungo il tubo (φ dall'inversa di Rφ + r sin φ), numero dispari così che φ = π
            // sia un anello; su ognuno punti equispaziati (multiplo di 4) con sfasamento alternato.
            let big = majorRadius, small = tubeRadius
            var rings = max(3, Int((Double(n) * small / max(big, 1e-12)).squareRoot().rounded()))
            if rings % 2 == 0 { rings += 1 }
            let m = 4 * max(1, Int((Double(n) / Double(rings) / 4).rounded()))
            var points: [Vec3] = []
            for k in 0..<rings {
                let target = (Double(k) + 0.5) / Double(rings)
                var phi = 2 * Double.pi * target
                if big > small {
                    // Bisezione: (Rφ + r sin φ) / (2πR) = target, funzione crescente per R > r.
                    var low = 0.0, high = 2 * Double.pi
                    for _ in 0..<60 {
                        phi = (low + high) / 2
                        if (big * phi + small * sin(phi)) / (2 * Double.pi * big) < target { low = phi } else { high = phi }
                    }
                }
                for j in 0..<m {
                    let theta = 2 * Double.pi * (Double(j) + (k % 2 == 0 ? 0 : 0.5)) / Double(m)
                    points.append(torusPoint(theta: theta, phi: phi))
                }
            }
            return points
        }
    }

    /// Punto del toro: θ attorno all'asse, φ attorno al tubo (φ = 0 verso l'esterno).
    private func torusPoint(theta: Double, phi: Double) -> Vec3 {
        let (u, v) = inPlaneBasis
        let radial = u * cos(theta) + v * sin(theta)
        return center + radial * (majorRadius + tubeRadius * cos(phi)) + unitNormal * (tubeRadius * sin(phi))
    }

    /// Maglia di quadrilateri per riempire il toro in trasparenza (solo il toro).
    func meshQuads(thetaSteps: Int = 40, phiSteps: Int = 16) -> [[Vec3]] {
        guard shape == .torus else { return [] }
        var quads: [[Vec3]] = []
        for i in 0..<thetaSteps {
            let t0 = 2 * Double.pi * Double(i) / Double(thetaSteps), t1 = 2 * Double.pi * Double(i + 1) / Double(thetaSteps)
            for j in 0..<phiSteps {
                let f0 = 2 * Double.pi * Double(j) / Double(phiSteps), f1 = 2 * Double.pi * Double(j + 1) / Double(phiSteps)
                quads.append([torusPoint(theta: t0, phi: f0), torusPoint(theta: t1, phi: f0),
                              torusPoint(theta: t1, phi: f1), torusPoint(theta: t0, phi: f1)])
            }
        }
        return quads
    }

    /// Sezione del toro con il piano {coordinata `axis` = `height`} come poligonali (curva implicita
    /// (ρ − R)² + z² = r² tracciata su una griglia con interpolazione lineare, poi concatenata in curve ordinate).
    /// Vale per qualunque orientamento dell'asse del toro: anelli, cerchi o curve più complesse (sezioni spiriche).
    /// Le curve chiuse ripetono il primo punto in fondo.
    func slicePolylines(axis: Axis, height: Double, resolution: Int = 160) -> [[Vec3]] {
        guard shape == .torus else { return [] }
        let others = Axis.allCases.filter { $0 != axis }
        let n = unitNormal
        let half = (majorRadius + tubeRadius) * 1.02
        let (a1, a2) = (others[0], others[1])
        let low1 = center[a1] - half, low2 = center[a2] - half
        let step = 2 * half / Double(resolution)
        func point(_ i: Int, _ j: Int) -> Vec3 {
            var p = center
            p[axis] = height
            p[a1] = low1 + Double(i) * step
            p[a2] = low2 + Double(j) * step
            return p
        }
        func implicit(_ p: Vec3) -> Double {
            let q = p - center
            let z = q.dot(n)
            let rho = (q - n * z).length
            return (rho - majorRadius) * (rho - majorRadius) + z * z - tubeRadius * tubeRadius
        }
        let rowStride = resolution + 1
        var values = [Double](repeating: 0, count: rowStride * rowStride)
        for i in 0...resolution {
            for j in 0...resolution { values[i * rowStride + j] = implicit(point(i, j)) }
        }

        // Ogni attraversamento è identificato dal lato della griglia su cui sta, così le celle vicine
        // condividono gli stessi punti e le poligonali si possono concatenare.
        struct EdgeKey: Hashable { var i: Int; var j: Int; var vertical: Bool }
        var positions: [EdgeKey: Vec3] = [:]
        var links: [EdgeKey: [EdgeKey]] = [:]
        func crossing(_ key: EdgeKey) -> Bool {
            let (ia, ja) = (key.i, key.j)
            let (ib, jb) = key.vertical ? (key.i, key.j + 1) : (key.i + 1, key.j)
            let fa = values[ia * rowStride + ja], fb = values[ib * rowStride + jb]
            guard (fa < 0) != (fb < 0) else { return false }
            if positions[key] == nil {
                let pa = point(ia, ja)
                positions[key] = pa + (point(ib, jb) - pa) * (fa / (fa - fb))
            }
            return true
        }
        for i in 0..<resolution {
            for j in 0..<resolution {
                // Lati della cella in ordine ciclico: sotto, destra, sopra, sinistra.
                let edges = [EdgeKey(i: i, j: j, vertical: false), EdgeKey(i: i + 1, j: j, vertical: true),
                             EdgeKey(i: i, j: j + 1, vertical: false), EdgeKey(i: i, j: j, vertical: true)]
                let hit = edges.filter(crossing)
                if hit.count == 2 || hit.count == 4 {
                    for pair in stride(from: 0, to: hit.count, by: 2) {
                        links[hit[pair], default: []].append(hit[pair + 1])
                        links[hit[pair + 1], default: []].append(hit[pair])
                    }
                }
            }
        }
        var visited = Set<EdgeKey>()
        func walk(from start: EdgeKey) -> [Vec3] {
            var line: [Vec3] = []
            var previous: EdgeKey?
            var current = start
            while true {
                visited.insert(current)
                line.append(positions[current] ?? .zero)
                guard let next = links[current]?.first(where: { $0 != previous && !visited.contains($0) }) else { break }
                previous = current
                current = next
            }
            // Curva chiusa: l'ultimo punto è collegato al primo.
            if line.count > 2, links[current]?.contains(start) == true { line.append(line[0]) }
            return line
        }
        var polylines: [[Vec3]] = []
        // Prima le curve aperte (partono da un estremo), poi quelle chiuse.
        for key in links.keys where links[key]?.count == 1 && !visited.contains(key) {
            polylines.append(walk(from: key))
        }
        for key in links.keys where !visited.contains(key) {
            polylines.append(walk(from: key))
        }
        return polylines.filter { $0.count >= 2 }
    }

    /// Poligonali per disegnare la superficie come reticolo.
    func outlines(focus: Vec3, extent: Double) -> [[Vec3]] {
        let (u, v) = inPlaneBasis
        switch shape {
        case .plane:
            let origin = closestPoint(to: focus)
            return (-4...4).flatMap { i -> [[Vec3]] in
                let t = extent * Double(i) / 4
                return [[origin + u * t - v * extent, origin + u * t + v * extent],
                        [origin + v * t - u * extent, origin + v * t + u * extent]]
            }
        case .rectangle:
            let a = abs(width) / 2, b = abs(height) / 2
            func corner(_ s: Double, _ t: Double) -> Vec3 { center + u * s + v * t }
            var lines: [[Vec3]] = [[corner(-a, -b), corner(a, -b), corner(a, b), corner(-a, b), corner(-a, -b)]]
            for k in 1...3 {
                let f = Double(k) / 4 * 2 - 1
                lines.append([corner(f * a, -b), corner(f * a, b)])
                lines.append([corner(-a, f * b), corner(a, f * b)])
            }
            return lines
        case .disc:
            let r = abs(radius)
            let circle = (0...96).map { i -> Vec3 in
                let angle = 2 * Double.pi * Double(i) / 96
                return center + u * (r * cos(angle)) + v * (r * sin(angle))
            }
            return [circle, [center - u * r, center + u * r], [center - v * r, center + v * r]]
        case .sphere:
            let r = abs(radius)
            func circle(_ e1: Vec3, _ e2: Vec3, scale: Double = 1, offset: Vec3 = .zero) -> [Vec3] {
                (0...72).map { i in
                    let angle = 2 * Double.pi * Double(i) / 72
                    return center + offset + (e1 * cos(angle) + e2 * sin(angle)) * (r * scale)
                }
            }
            let x = Vec3(x: 1, y: 0, z: 0), y = Vec3(x: 0, y: 1, z: 0), z = Vec3(x: 0, y: 0, z: 1)
            return [circle(x, y), circle(x, z), circle(y, z)]
        case .torus:
            // Meridiani (circonferenze del tubo) e paralleli (attorno all'asse) a φ = 0, ±90°, 180°.
            var lines: [[Vec3]] = []
            for i in 0..<16 {
                let theta = 2 * Double.pi * Double(i) / 16
                lines.append((0...36).map { torusPoint(theta: theta, phi: 2 * Double.pi * Double($0) / 36) })
            }
            for phi in [0.0, Double.pi / 2, Double.pi, 3 * Double.pi / 2] {
                lines.append((0...96).map { torusPoint(theta: 2 * Double.pi * Double($0) / 96, phi: phi) })
            }
            return lines
        }
    }

    /// Contorno della parte di superficie da riempire (nil per il guscio, che si disegna a parte). Il piano infinito
    /// si riempie in un quadrato di lato 2·`extent` attorno al punto più vicino a `focus`.
    func fillPolygon(focus: Vec3, extent: Double) -> [Vec3]? {
        let (u, v) = inPlaneBasis
        switch shape {
        case .plane:
            let origin = closestPoint(to: focus)
            return [origin + u * extent + v * extent, origin - u * extent + v * extent,
                    origin - u * extent - v * extent, origin + u * extent - v * extent]
        case .rectangle:
            let a = abs(width) / 2, b = abs(height) / 2
            return [center + u * a + v * b, center - u * a + v * b, center - u * a - v * b, center + u * a - v * b]
        case .disc:
            let r = abs(radius)
            return (0..<96).map { i in
                let angle = 2 * Double.pi * Double(i) / 96
                return center + u * (r * cos(angle)) + v * (r * sin(angle))
            }
        case .sphere, .torus:
            return nil
        }
    }

    /// Retta d'intersezione del piano della superficie con il piano di sezione {coordinata `axis` = `height`}:
    /// un punto e la direzione; nil se i piani sono paralleli.
    private func planeSliceLine(axis: Axis, height: Double) -> (point: Vec3, direction: Vec3)? {
        let n = unitNormal
        let sliceNormal = Vec3.unit(axis)
        let direction = n.cross(sliceNormal)
        guard direction.length > 1e-9 else { return nil }
        let d = direction.normalized
        // w sta nel piano di sezione ed è perpendicolare a d: spostandosi lungo w si raggiunge il piano della superficie.
        let w = sliceNormal.cross(d)
        var c0 = center
        c0[axis] = height
        let denominator = w.dot(n)
        guard abs(denominator) > 1e-12 else { return nil }
        return (c0 - w * ((c0 - center).dot(n) / denominator), d)
    }

    /// Sezione della superficie con il piano {coordinata `axis` = `height`}, come distribuzione lineare di sola geometria
    /// (la densità serve solo al colore del disegno e non produce campo): anello per il guscio, retta per il piano,
    /// segmento per rettangolo e disco. Nil se non c'è intersezione (o se i piani coincidono o sono paralleli).
    func slice(axis: Axis, height: Double) -> LineCharge? {
        let sliceNormal = Vec3.unit(axis)
        switch shape {
        case .torus:
            // La sezione del toro non è un'unica distribuzione lineare: si usa `slicePolylines`.
            return nil
        case .sphere:
            let d = height - center[axis]
            let r = abs(radius)
            guard abs(d) < r else { return nil }
            var c = center
            c[axis] = height
            return LineCharge(shape: .ring, start: c, direction: sliceNormal,
                              radius: (r * r - d * d).squareRoot(), density: density)
        case .plane:
            guard let line = planeSliceLine(axis: axis, height: height) else { return nil }
            return LineCharge(shape: .infiniteLine, start: line.point, direction: line.direction, density: density)
        case .disc:
            guard let line = planeSliceLine(axis: axis, height: height) else { return nil }
            let along = (center - line.point).dot(line.direction)
            let foot = line.point + line.direction * along
            let distance = (center - foot).length
            let r = abs(radius)
            guard distance < r else { return nil }
            let half = (r * r - distance * distance).squareRoot()
            return LineCharge(shape: .segment, start: foot - line.direction * half,
                              end: foot + line.direction * half, density: density)
        case .rectangle:
            guard let line = planeSliceLine(axis: axis, height: height) else { return nil }
            let (u, v) = inPlaneBasis
            // Parametro t lungo la retta: i limiti si ottengono da |s| ≤ w/2 e |t'| ≤ h/2 nelle coordinate del rettangolo.
            var low = -Double.infinity, high = Double.infinity
            // `self.height` è la dimensione del rettangolo (il parametro `height` è la quota della sezione).
            for (axisVector, half) in [(u, abs(width) / 2), (v, abs(self.height) / 2)] {
                let offset = (line.point - center).dot(axisVector)
                let rate = line.direction.dot(axisVector)
                if abs(rate) < 1e-12 {
                    if abs(offset) > half { return nil }
                } else {
                    let t1 = (-half - offset) / rate, t2 = (half - offset) / rate
                    low = max(low, min(t1, t2))
                    high = min(high, max(t1, t2))
                }
            }
            guard low < high, low.isFinite, high.isFinite else { return nil }
            return LineCharge(shape: .segment, start: line.point + line.direction * low,
                              end: line.point + line.direction * high, density: density)
        }
    }

    /// Curve da cui partono le linee di campo nella vista 2D con piano {coordinata `axis` = `height`}:
    /// la sezione della superficie con il piano; se la superficie è parallela al piano (di fronte all'osservatore),
    /// il suo contorno, perché nel piano il campo esce dai bordi. Vuoto se non c'è nulla di sensato da mostrare.
    func seedCurves(axis: Axis, height: Double) -> [LineCharge] {
        if let slice = slice(axis: axis, height: height) { return [slice] }
        let sliceNormal = Vec3.unit(axis)
        guard abs(unitNormal.dot(sliceNormal)) > 1 - 1e-9 else { return [] }
        switch shape {
        case .rectangle:
            let (u, v) = inPlaneBasis
            let a = abs(width) / 2, b = abs(self.height) / 2
            let corners = [center + u * a + v * b, center - u * a + v * b, center - u * a - v * b, center + u * a - v * b]
            return (0..<4).map { i in
                LineCharge(shape: .segment, start: corners[i], end: corners[(i + 1) % 4], density: density)
            }
        case .disc:
            return [LineCharge(shape: .ring, start: center, direction: unitNormal, radius: abs(radius), density: density)]
        case .plane, .sphere, .torus:
            return []
        }
    }

    /// Punti che delimitano la superficie, per dimensionare l'area in cui si tracciano le linee
    /// (vuoto per il piano infinito).
    var anchorPoints: [Vec3] {
        switch shape {
        case .plane:
            return []
        case .rectangle:
            let (u, v) = inPlaneBasis
            let a = abs(width) / 2, b = abs(height) / 2
            return [center + u * a + v * b, center - u * a - v * b, center + u * a - v * b, center - u * a + v * b]
        case .disc, .sphere:
            let r = abs(radius)
            return [center + Vec3(x: r, y: r, z: r), center - Vec3(x: r, y: r, z: r)]
        case .torus:
            let r = majorRadius + tubeRadius
            return [center + Vec3(x: r, y: r, z: r), center - Vec3(x: r, y: r, z: r)]
        }
    }
}
