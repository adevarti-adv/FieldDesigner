//
//  ElectricFieldModel.swift
//  FieldDesigner
//

import Foundation

/// Tipo di campo di forze centrali con legge dell'inverso del quadrato.
nonisolated enum FieldKind: String, Codable, CaseIterable, Identifiable {
    case electric, gravitational

    var id: Self { self }

    var title: String {
        switch self {
        case .electric: "Elettrico"
        case .gravitational: "Gravitazionale"
        }
    }
}

/// Campo elettrostatico (o gravitazionale) di sorgenti puntiformi e distribuzioni, in unità SI.
/// Elettrico: cariche in coulomb (C), campo in N/C. Legge di Coulomb: E = Σ k · q · r / |r|³, con k = 1/(4π ε₀).
/// Gravitazionale: masse in kg, campo g in N/kg; ha la stessa forma con k → −G (le masse attraggono sempre).
/// Il potenziale è V = Σ k · q / r (elettrico, in V) oppure Φ = −G · Σ m / r (gravitazionale, in J/kg).
///
/// Nota per le estensioni: il campo magnetico di fili ortogonali al piano è
/// B = Σ μ₀ I / (2π |r|²) · (ẑ × r).
nonisolated struct ElectricFieldModel: FieldModel {
    /// Costante di Coulomb in N·m²/C².
    static let coulombConstant = 8.9875517923e9
    /// Costante di gravitazione universale in N·m²/kg².
    static let gravitationalConstant = 6.67430e-11

    let kind: FieldKind

    init(kind: FieldKind = .electric) { self.kind = kind }

    /// Costante moltiplicativa della legge: k per il campo elettrico, −G per quello gravitazionale.
    var constant: Double { kind == .electric ? Self.coulombConstant : -Self.gravitationalConstant }

    var name: String { kind == .electric ? "Campo elettrico" : "Campo gravitazionale" }
    var sourceName: String { kind == .electric ? "Carica" : "Massa" }
    var sourceUnit: String { kind == .electric ? "C" : "kg" }
    var fieldSymbol: String { kind == .electric ? "E" : "g" }
    var fieldUnit: String { kind == .electric ? "N/C" : "N/kg" }
    var potentialUnit: String { kind == .electric ? "V" : "J/kg" }
    var potentialSymbol: String { kind == .electric ? "V" : "Φ" }
    /// Le linee escono dalle sorgenti positive nel campo elettrico; in quello gravitazionale vi entrano.
    var sourceSign: Double { kind == .electric ? 1 : -1 }

    func field(at point: Vec3, sources: [FieldSource]) -> Vec3 {
        var total = Vec3.zero
        for source in sources {
            let r = point - source.position
            let r2 = r.lengthSquared
            guard r2 > 1e-100 else { continue }
            let r3 = r2 * r2.squareRoot()
            total = total + r * (constant * source.strength / r3)
        }
        return total
    }

    func field(at point: Vec3, lineCharges: [LineCharge]) -> Vec3 {
        var total = Vec3.zero
        for line in lineCharges where line.density != 0 {
            total = total + field(at: point, of: line)
        }
        return total
    }

    func field(at point: Vec3, surfaceCharges: [SurfaceCharge]) -> Vec3 {
        var total = Vec3.zero
        for surface in surfaceCharges where surface.density != 0 {
            total = total + field(at: point, of: surface)
        }
        return total
    }

    func field(at point: Vec3, volumeCharges: [VolumeCharge]) -> Vec3 {
        var total = Vec3.zero
        for volume in volumeCharges where volume.density != 0 {
            total = total + field(at: point, of: volume)
        }
        return total
    }

    /// Campo di una singola distribuzione volumica (esatto: Gauss per sfera, cilindro e lastra; formula chiusa per il parallelepipedo).
    private func field(at p: Vec3, of volume: VolumeCharge) -> Vec3 {
        let k = constant * volume.density
        let n = volume.unitNormal
        let q = p - volume.center
        switch volume.shape {
        case .ball:
            let radius = abs(volume.radius)
            let r2 = q.lengthSquared
            if r2 >= radius * radius {
                // Fuori: come una carica puntiforme con tutta la carica al centro.
                guard r2 > 1e-24 else { return .zero }
                return q * (k * (4 / 3 * Double.pi * radius * radius * radius) / (r2 * r2.squareRoot()))
            }
            // Dentro: cresce linearmente con la distanza dal centro, E = ρ r / (3 ε₀).
            return q * (k * 4 * Double.pi / 3)
        case .cylinder:
            let radius = abs(volume.radius)
            let radial = q - n * q.dot(n)
            let rho2 = radial.lengthSquared
            if rho2 >= radius * radius {
                return radial * (2 * Double.pi * k * radius * radius / rho2)
            }
            return radial * (2 * Double.pi * k)
        case .slab:
            // Lungo la normale: lineare dentro, costante (ρ t / 2 ε₀) fuori.
            let half = abs(volume.depth) / 2
            let z = min(max(q.dot(n), -half), half)
            return n * (4 * Double.pi * k * z)
        case .box:
            let (u, v) = volume.inPlaneBasis
            let x = q.dot(u), y = q.dot(v), z = q.dot(n)
            let hx = abs(volume.width) / 2, hy = abs(volume.height) / 2, hz = abs(volume.depth) / 2
            // Le componenti si ottengono per permutazione ciclica degli assi (x → y → z → x).
            let ex = Self.boxComponent(x, y, z, hx, hy, hz)
            let ey = Self.boxComponent(y, z, x, hy, hz, hx)
            let ez = Self.boxComponent(z, x, y, hz, hx, hy)
            return (u * ex + v * ey + n * ez) * k
        case .torus:
            return Self.torusVolumeIntegrals(major: volume.majorRadius, minor: volume.tubeRadius, q: q, n: n).field * k
        }
    }

    /// Campo (per ρ = 1, senza il fattore k) di un toro pieno. Il toro è una famiglia di anelli, uno per ogni punto
    /// (x′, y′) della sezione circolare del tubo nel piano meridiano (x = distanza dall'asse, y = quota), ciascuno con
    /// carica lineare ρ dA′ e campo in forma chiusa (integrali ellittici). Si integra sulla sezione:
    /// - lontano (d > 2,5 r dal centro del tubo): coordinate polari attorno al centro del tubo;
    /// - vicino: coordinate polari attorno al punto di osservazione P, in cui l'elemento di area t dt dψ compensa
    ///   la singolarità 1/t del campo di un anello vicino, e l'integrando è regolare anche con P dentro il tubo.
    private static func torusVolumeIntegrals(major: Double, minor: Double, q: Vec3, n: Vec3) -> (field: Vec3, potential: Double) {
        guard major > 1e-12, minor > 1e-12 else { return (.zero, 0) }
        let z = q.dot(n)
        let inPlane = q - n * z
        let rho = inPlane.length
        let toCenterX = major - rho, toCenterY = -z
        let d = (toCenterX * toCenterX + toCenterY * toCenterY).squareRoot()
        var eRho = 0.0, eZ = 0.0, potential = 0.0

        if d > 2.5 * minor {
            let azimuths = 12
            for (node, weight) in gaussLegendre {
                let s = minor * (node + 1) / 2
                for j in 0..<azimuths {
                    let phi = 2 * Double.pi * Double(j) / Double(azimuths)
                    let ring = ringField(radius: major + s * cos(phi), rho: rho, z: z - s * sin(phi))
                    let w = weight * (minor / 2) * s * (2 * Double.pi / Double(azimuths))
                    eRho += w * ring.rho
                    eZ += w * ring.z
                    potential += w * ring.potential
                }
            }
        } else {
            let towardCenter = d > 1e-12 ? atan2(toCenterY, toCenterX) : 0
            // Contributo di una semiretta uscente da P con angolo ψ = towardCenter + η: ∫ t · E(t) dt fra t1 e t2.
            func addRay(eta: Double, from t1: Double, to t2: Double, weight angular: Double) {
                guard t2 - t1 > 1e-15 else { return }
                let psi = towardCenter + eta
                let c = cos(psi), s = sin(psi)
                let fractions = [0, 1.0 / 6, 0.5, 1]
                for index in 0..<3 {
                    let lower = t1 + (t2 - t1) * fractions[index], upper = t1 + (t2 - t1) * fractions[index + 1]
                    let half = (upper - lower) / 2, mid = (upper + lower) / 2
                    for (node, weight) in gaussLegendre {
                        let t = mid + half * node
                        let radius = rho + t * c
                        guard radius > 1e-12 else { continue }
                        let ring = ringField(radius: radius, rho: rho, z: -t * s)
                        let w = angular * weight * half * t
                        eRho += w * ring.rho
                        eZ += w * ring.z
                    potential += w * ring.potential
                    }
                }
            }
            if d >= minor {
                // P fuori dal tubo: gli angoli utili sono |η| < asin(r/d). Con sin η = sin α · sin θ la corda
                // d cos η ∓ r cos θ diventa regolare agli estremi (θ = ±π/2, raggi tangenti).
                let sinAlpha = min(minor / d, 1)
                let edges = [-Double.pi / 2, -Double.pi / 6, Double.pi / 6, Double.pi / 2]
                for index in 0..<3 {
                    let half = (edges[index + 1] - edges[index]) / 2, mid = (edges[index + 1] + edges[index]) / 2
                    for (node, weight) in gaussLegendre {
                        let theta = mid + half * node
                        let sinEta = sinAlpha * sin(theta)
                        let eta = asin(sinEta)
                        let cosEta = (1 - sinEta * sinEta).squareRoot()
                        let chord = minor * cos(theta)
                        let t1 = d * cosEta - chord, t2 = d * cosEta + chord
                        // dη = sin α cos θ / cos η dθ
                        let jacobian = sinAlpha * cos(theta) / max(cosEta, 1e-12)
                        addRay(eta: eta, from: max(t1, 0), to: t2, weight: weight * half * jacobian)
                    }
                }
            } else {
                // P dentro il tubo: tutte le direzioni, fino al bordo, t2 = d cos η + √(r² − d² sin² η).
                // Il bordo ha un punto angoloso per η = ±π/2 quando P è vicino alla superficie: lì si infittisce.
                var edges: [Double] = [-Double.pi, -Double.pi / 2, 0, Double.pi / 2, Double.pi]
                var delta = max((2 * (minor - d) / minor).squareRoot(), 1e-3)
                while delta < Double.pi / 4 {
                    for corner in [-Double.pi / 2, Double.pi / 2] { edges.append(corner - delta); edges.append(corner + delta) }
                    delta *= 3
                }
                edges.sort()
                for index in 0..<(edges.count - 1) {
                    let half = (edges[index + 1] - edges[index]) / 2, mid = (edges[index + 1] + edges[index]) / 2
                    guard half > 1e-14 else { continue }
                    for (node, weight) in gaussLegendre {
                        let eta = mid + half * node
                        let sinEta = sin(eta)
                        let reach = max(minor * minor - d * d * sinEta * sinEta, 0).squareRoot()
                        addRay(eta: eta, from: 0, to: d * cos(eta) + reach, weight: weight * half)
                    }
                }
            }
        }
        let radial = rho > 1e-9 * major ? inPlane / rho * eRho : Vec3.zero
        return (radial + n * eZ, potential)
    }

    /// Componente lungo il primo asse di ∫ (p − p′)/|p − p′|³ dV′ su un parallelepipedo [−hx,hx]×[−hy,hy]×[−hz,hz]:
    /// integrando in x′ resta ∬ 1/r dy′dz′, la cui primitiva è G(a,b,c) = b ln(c+r) + c ln(b+r) − a atan(bc/(a r)).
    private static func boxComponent(_ x: Double, _ y: Double, _ z: Double,
                                     _ hx: Double, _ hy: Double, _ hz: Double) -> Double {
        var sum = 0.0
        // a = x − x′ (segno + al limite superiore), b = y − y′ e c = z − z′ (segno + al limite inferiore).
        for (a, sa) in [(x + hx, -1.0), (x - hx, 1.0)] {
            for (b, sb) in [(y + hy, 1.0), (y - hy, -1.0)] {
                for (c, sc) in [(z + hz, 1.0), (z - hz, -1.0)] {
                    sum += sa * sb * sc * boxPrimitive(a, b, c)
                }
            }
        }
        return sum
    }

    private static func boxPrimitive(_ a: Double, _ b: Double, _ c: Double) -> Double {
        let r = (a * a + b * b + c * c).squareRoot()
        guard r > 0 else { return 0 }
        // ln(s + r) con la forma stabile per s < 0, dove s + r perderebbe cifre significative.
        func logSum(_ s: Double, _ other: Double) -> Double {
            s < 0 ? log((a * a + other * other) / (r - s)) : log(s + r)
        }
        var value = 0.0
        if b != 0 { value += b * logSum(c, b) }
        if c != 0 { value += c * logSum(b, c) }
        if a != 0 { value -= a * atan(b * c / (a * r)) }
        return value
    }

    /// Campo di una singola distribuzione superficiale.
    private func field(at p: Vec3, of surface: SurfaceCharge) -> Vec3 {
        let k = constant * surface.density
        let n = surface.unitNormal
        let q = p - surface.center
        let z = q.dot(n)
        switch surface.shape {
        case .plane:
            // E = σ/(2ε₀) = 2πkσ, perpendicolare al piano e di verso opposto ai due lati; sul piano è indefinito.
            guard abs(z) > 1e-12 else { return .zero }
            return n * (2 * Double.pi * k * (z > 0 ? 1 : -1))
        case .sphere:
            // Guscio uniforme: fuori come una carica puntiforme Q = 4πR²σ al centro, dentro nullo.
            let radius = abs(surface.radius)
            let r2 = q.lengthSquared
            guard r2 > 1e-24 else { return .zero }
            let charge = 4 * Double.pi * radius * radius
            if r2 > radius * radius {
                return q * (k * charge / (r2 * r2.squareRoot()))
            }
            return .zero
        case .rectangle:
            // Formula chiusa (arcotangenti e logaritmi) con le coordinate (x, y, z) nel riferimento del rettangolo.
            let (u, v) = surface.inPlaneBasis
            let x = q.dot(u), y = q.dot(v)
            let a = abs(surface.width) / 2, b = abs(surface.height) / 2
            guard a > 1e-12, b > 1e-12 else { return .zero }
            // Sul piano del rettangolo il campo normale cambia segno: si sceglie il lato positivo.
            let zz = abs(z) < 1e-9 ? 1e-9 : z
            let xi = [-a - x, a - x], eta = [-b - y, b - y]
            var ex = 0.0, ey = 0.0, ez = 0.0
            for i in 0..<2 {
                let side = i == 1 ? 1.0 : -1.0
                for j in 0..<2 {
                    let r = (xi[i] * xi[i] + eta[j] * eta[j] + zz * zz).squareRoot()
                    // E_z = kσ Σ ± atan(ξη / (zR)), con + se i == j.
                    ez += (i == j ? 1.0 : -1.0) * atan(xi[i] * eta[j] / (zz * r))
                }
                // E_x = kσ Σ_i ± [asinh(η₂/b) − asinh(η₁/b)], b = √(ξᵢ² + z²).
                // E_y = kσ Σ_j ± [asinh(ξ₂/b') − asinh(ξ₁/b')], b' = √(ηⱼ² + z²) (qui l'indice i scorre su η).
                let bx = max((xi[i] * xi[i] + zz * zz).squareRoot(), 1e-12)
                ex += side * (asinh(eta[1] / bx) - asinh(eta[0] / bx))
                let by = max((eta[i] * eta[i] + zz * zz).squareRoot(), 1e-12)
                ey += side * (asinh(xi[1] / by) - asinh(xi[0] / by))
            }
            return (u * ex + v * ey + n * ez) * k
        case .disc:
            let radius = abs(surface.radius)
            guard radius > 1e-12 else { return .zero }
            let inPlane = q - n * z
            let rho = inPlane.length
            if rho < 1e-9 * radius {
                // Sull'asse: E = 2πkσ sgn(z) (1 − |z|/√(z²+R²)).
                guard abs(z) > 1e-12 else { return .zero }
                return n * (2 * Double.pi * k * (z > 0 ? 1 : -1) * (1 - abs(z) / (z * z + radius * radius).squareRoot()))
            }
            // Fuori asse non esiste una formula elementare: il disco è una somma di anelli concentrici, ciascuno
            // con la sua formula chiusa (integrali ellittici completi K ed E), integrata sul raggio con
            // quadratura di Gauss-Legendre su intervalli che si infittiscono verso il raggio ρ del punto,
            // dove la funzione ha una singolarità logaritmica.
            let scale = max(abs(z), 2e-3 * radius)
            var edges: Set<Double> = [0, radius]
            if rho < radius { edges.insert(rho) }
            var delta = scale / 2
            while delta < 2 * radius {
                for edge in [rho - delta, rho + delta] where edge > 0 && edge < radius { edges.insert(edge) }
                delta *= 3
            }
            let sorted = edges.sorted()
            var eRho = 0.0, eZ = 0.0
            for (lower, upper) in zip(sorted, sorted.dropFirst()) {
                let half = (upper - lower) / 2, mid = (upper + lower) / 2
                for (node, weight) in Self.gaussLegendre {
                    let a = mid + half * node
                    let ring = Self.ringField(radius: a, rho: rho, z: z)
                    eRho += weight * half * ring.rho
                    eZ += weight * half * ring.z
                }
            }
            return (inPlane / rho) * (k * eRho) + n * (k * eZ)
        case .torus:
            return Self.torusShellIntegrals(major: surface.majorRadius, minor: surface.tubeRadius, q: q, n: n).field * k
        }
    }

    /// Campo (per σ = 1, senza il fattore k) di una superficie toroidale. Il toro è una famiglia di anelli di raggio
    /// R + r cos φ e quota r sin φ, ciascuno con densità lineare σ r dφ e campo in forma chiusa (integrali ellittici):
    /// si integra su φ con Gauss-Legendre su intervalli che si infittiscono attorno all'angolo φ₀ del punto del tubo
    /// più vicino al punto di osservazione, dove l'integrando ha una singolarità logaritmica.
    private static func torusShellIntegrals(major: Double, minor: Double, q: Vec3, n: Vec3) -> (field: Vec3, potential: Double) {
        guard major > 1e-12, minor > 1e-12 else { return (.zero, 0) }
        let z = q.dot(n)
        let inPlane = q - n * z
        let rho = inPlane.length
        let dRho = rho - major
        let distanceFromTubeCenter = (dRho * dRho + z * z).squareRoot()
        let gap = abs(distanceFromTubeCenter - minor)
        let scale = max(gap, 1e-4 * minor)
        let phi0 = atan2(z, dRho)
        // Estremi degli intervalli per ψ = φ − φ₀ ∈ [−π, π]: sempre i quarti di giro, più quelli infittiti attorno a 0.
        var edges: [Double] = [-Double.pi, -Double.pi / 2, 0, Double.pi / 2, Double.pi]
        var delta = scale / (2 * minor)
        while delta < Double.pi {
            edges.append(delta)
            edges.append(-delta)
            delta *= 3
        }
        edges.sort()
        var eRho = 0.0, eZ = 0.0, potential = 0.0
        for index in 0..<(edges.count - 1) {
            let lower = edges[index], upper = edges[index + 1]
            guard upper - lower > 1e-14 else { continue }
            let half = (upper - lower) / 2, mid = (upper + lower) / 2
            for (node, weight) in gaussLegendre {
                let phi = phi0 + mid + half * node
                let ringRadius = major + minor * cos(phi)
                guard ringRadius > 1e-12 else { continue }
                let ring = ringField(radius: ringRadius, rho: rho, z: z - minor * sin(phi))
                eRho += weight * half * minor * ring.rho
                eZ += weight * half * minor * ring.z
                potential += weight * half * minor * ring.potential
            }
        }
        let radial = rho > 1e-9 * major ? inPlane / rho * eRho : Vec3.zero
        return (radial + n * eZ, potential)
    }

    /// Nodi e pesi di Gauss-Legendre a 4 punti su [−1, 1] (nodi ±).
    private static let gaussLegendre: [(Double, Double)] = {
        let table: [(Double, Double)] = [(0.3399810435848563, 0.6521451548625461),
                                         (0.8611363115940526, 0.3478548451374538)]
        return table.flatMap { [($0.0, $0.1), (-$0.0, $0.1)] }
    }()

    /// Campo (componenti radiale e lungo l'asse) per densità lineare unitaria, senza il fattore k,
    /// di un anello di raggio `radius` nel punto a distanza `rho` dall'asse e quota `z`:
    /// E_z = a z · 4E/(α²β),  E_ρ = a/(2ρ) · [4K/β + (ρ² − a² − z²) · 4E/(α²β)],
    /// con α² = (a − ρ)² + z², β² = (a + ρ)² + z².
    private static func ringField(radius a: Double, rho: Double, z: Double) -> (rho: Double, z: Double, potential: Double) {
        let alpha2 = (a - rho) * (a - rho) + z * z
        let beta2 = (a + rho) * (a + rho) + z * z
        guard alpha2 > 1e-300, beta2 > 0 else { return (0, 0, 0) }
        let beta = beta2.squareRoot()
        let (bigK, bigE) = completeElliptic(complementaryModulus: (alpha2 / beta2).squareRoot())
        let i1 = 4 * bigE / (alpha2 * beta)
        let i2 = 4 * bigK / beta
        let ez = a * z * i1
        let er = rho > 1e-300 ? a / (2 * rho) * (i2 + (rho * rho - a * a - z * z) * i1) : 0
        // Potenziale per densità lineare unitaria: V = 4 a K(m) / β, con m = 1 − α²/β² (sull'asse: 2πa / √(a² + z²)).
        return (er, ez, 4 * a * bigK / beta)
    }

    /// Integrali ellittici completi K(k) ed E(k) dal modulo complementare k' = √(1 − k²), con la media
    /// aritmetico-geometrica (accurata anche per k' → 0).
    private static func completeElliptic(complementaryModulus kc: Double) -> (k: Double, e: Double) {
        var a = 1.0, b = kc
        var c = (1 - kc * kc).squareRoot()
        var sum = 0.5 * c * c
        var power = 0.5
        for _ in 0..<40 {
            let next = (a + b) / 2
            c = (a - b) / 2
            b = (a * b).squareRoot()
            a = next
            power *= 2
            sum += power * c * c
            if abs(c) < 1e-16 * a { break }
        }
        let bigK = Double.pi / (2 * a)
        return (bigK, bigK * (1 - sum))
    }

    // MARK: - Potenziale elettrostatico

    /// Potenziale (V) nel punto `p` di tutte le sorgenti. Le distribuzioni finite hanno potenziale nullo all'infinito.
    /// Quelle infinite (filo, piano, cilindro, lastra) non possono: per loro il potenziale è definito a meno di una
    /// costante, e si pone V = 0 a 1 m dal filo o dall'asse del cilindro e sul piano (o sul piano medio della lastra).
    func potential(at p: Vec3, sources: [FieldSource], lineCharges: [LineCharge], surfaceCharges: [SurfaceCharge],
                   volumeCharges: [VolumeCharge]) -> Double? {
        var total = 0.0
        for source in sources {
            let r = (p - source.position).length
            if r > 1e-50 { total += constant * source.strength / r }
        }
        for line in lineCharges where line.density != 0 { total += potential(at: p, of: line) }
        for surface in surfaceCharges where surface.density != 0 { total += potential(at: p, of: surface) }
        for volume in volumeCharges where volume.density != 0 { total += potential(at: p, of: volume) }
        return total
    }

    private func potential(at p: Vec3, of line: LineCharge) -> Double {
        let k = constant * line.density
        switch line.shape {
        case .segment:
            // V = kλ [ln(L − s + r₁) − ln(−s + r₀)], con la forma stabile per gli argomenti negativi.
            let length = line.length
            guard length > 1e-12 else { return 0 }
            let t = line.unitDirection
            let r = p - line.start
            let s = r.dot(t)
            let perpendicular2 = max((r - t * s).lengthSquared, 1e-24)
            let r0 = (perpendicular2 + s * s).squareRoot()
            let r1 = (perpendicular2 + (length - s) * (length - s)).squareRoot()
            func logSum(_ u: Double, _ radius: Double) -> Double {
                u < 0 ? log(perpendicular2 / (radius - u)) : log(u + radius)
            }
            return k * (logSum(length - s, r1) - logSum(-s, r0))
        case .infiniteLine:
            let t = line.unitDirection
            let r = p - line.start
            let distance = (r - t * r.dot(t)).length
            return -2 * k * log(max(distance, 1e-9))
        case .ring:
            let radius = abs(line.radius)
            guard radius > 1e-12 else { return 0 }
            let n = line.unitDirection
            let q = p - line.start
            let z = q.dot(n)
            let rho = (q - n * z).length
            return k * Self.ringField(radius: radius, rho: rho, z: z).potential
        }
    }

    private func potential(at p: Vec3, of surface: SurfaceCharge) -> Double {
        let k = constant * surface.density
        let n = surface.unitNormal
        let q = p - surface.center
        let z = q.dot(n)
        switch surface.shape {
        case .plane:
            return -2 * Double.pi * k * abs(z)
        case .sphere:
            let radius = abs(surface.radius)
            let charge = 4 * Double.pi * radius * radius
            let distance = q.length
            return k * charge / max(distance, radius)
        case .rectangle:
            let (u, v) = surface.inPlaneBasis
            let x = q.dot(u), y = q.dot(v)
            let a = abs(surface.width) / 2, b = abs(surface.height) / 2
            guard a > 1e-12, b > 1e-12 else { return 0 }
            let xi = [-a - x, a - x], eta = [-b - y, b - y]
            // ∬ dξ dη / r = G(ξ₂,η₂) − G(ξ₁,η₂) − G(ξ₂,η₁) + G(ξ₁,η₁).
            return k * (Self.rectanglePrimitive(xi[1], eta[1], z) - Self.rectanglePrimitive(xi[0], eta[1], z)
                        - Self.rectanglePrimitive(xi[1], eta[0], z) + Self.rectanglePrimitive(xi[0], eta[0], z))
        case .disc:
            let radius = abs(surface.radius)
            guard radius > 1e-12 else { return 0 }
            let inPlane = q - n * z
            let rho = inPlane.length
            if rho < 1e-9 * radius {
                // Sull'asse: V = 2πkσ (√(z² + R²) − |z|).
                return 2 * Double.pi * k * ((z * z + radius * radius).squareRoot() - abs(z))
            }
            // Somma di anelli concentrici (quadratura con intervalli che si infittiscono attorno a a = ρ,
            // dove l'integrando ha una singolarità logaritmica).
            let scale = max(abs(z), 2e-3 * radius)
            var edges: Set<Double> = [0, radius]
            if rho < radius { edges.insert(rho) }
            var delta = scale / 2
            while delta < 2 * radius {
                for edge in [rho - delta, rho + delta] where edge > 0 && edge < radius { edges.insert(edge) }
                delta *= 3
            }
            let sorted = edges.sorted()
            var sum = 0.0
            for (lower, upper) in zip(sorted, sorted.dropFirst()) {
                let half = (upper - lower) / 2, mid = (upper + lower) / 2
                for (node, weight) in Self.gaussLegendre {
                    sum += weight * half * Self.ringField(radius: mid + half * node, rho: rho, z: z).potential
                }
            }
            return k * sum
        case .torus:
            return Self.torusShellIntegrals(major: surface.majorRadius, minor: surface.tubeRadius, q: q, n: n).potential * k
        }
    }

    private func potential(at p: Vec3, of volume: VolumeCharge) -> Double {
        let k = constant * volume.density
        let n = volume.unitNormal
        let q = p - volume.center
        switch volume.shape {
        case .ball:
            let radius = abs(volume.radius)
            let r2 = q.lengthSquared
            if r2 >= radius * radius {
                return k * (4 / 3 * Double.pi * radius * radius * radius) / max(r2.squareRoot(), 1e-12)
            }
            return k * 2 * Double.pi / 3 * (3 * radius * radius - r2)
        case .cylinder:
            let radius = abs(volume.radius)
            let d = (q - n * q.dot(n)).length
            let atSurface = -2 * k * Double.pi * radius * radius * log(radius)
            if d >= radius { return -2 * k * Double.pi * radius * radius * log(max(d, 1e-9)) }
            return atSurface - Double.pi * k * (d * d - radius * radius)
        case .slab:
            let half = abs(volume.depth) / 2
            let z = abs(q.dot(n))
            return z <= half ? -2 * Double.pi * k * z * z : -2 * Double.pi * k * half * (2 * z - half)
        case .box:
            let (u, v) = volume.inPlaneBasis
            let x = q.dot(u), y = q.dot(v), z = q.dot(n)
            let hx = abs(volume.width) / 2, hy = abs(volume.height) / 2, hz = abs(volume.depth) / 2
            // ∭ dV′ / r = Σ ± F(ξ, η, ζ) sui vertici, con ξ = x′ − x ecc. e segno + per i limiti superiori pari.
            let xi = [-hx - x, hx - x], eta = [-hy - y, hy - y], zeta = [-hz - z, hz - z]
            var sum = 0.0
            for i in 0..<2 {
                for j in 0..<2 {
                    for l in 0..<2 {
                        let sign: Double = (i + j + l) % 2 == 1 ? 1 : -1
                        sum += sign * Self.boxPotentialPrimitive(xi[i], eta[j], zeta[l])
                    }
                }
            }
            return k * sum
        case .torus:
            return Self.torusVolumeIntegrals(major: volume.majorRadius, minor: volume.tubeRadius, q: q, n: n).potential * k
        }
    }

    /// Primitiva di 1/√(ξ² + η² + z²) rispetto a ξ e η:
    /// G = ξ asinh(η/√(ξ²+z²)) + η asinh(ξ/√(η²+z²)) − |z| atan(ξη/(|z| r)).
    private static func rectanglePrimitive(_ xi: Double, _ eta: Double, _ z: Double) -> Double {
        let absZ = abs(z)
        let r = (xi * xi + eta * eta + z * z).squareRoot()
        guard r > 0 else { return 0 }
        var value = 0.0
        let b1 = (xi * xi + z * z).squareRoot()
        if xi != 0, b1 > 0 { value += xi * asinh(eta / b1) }
        let b2 = (eta * eta + z * z).squareRoot()
        if eta != 0, b2 > 0 { value += eta * asinh(xi / b2) }
        if absZ > 1e-12 { value -= absZ * atan(xi * eta / (absZ * r)) }
        return value
    }

    /// Primitiva di 1/r rispetto a x, y e z:
    /// F = xy ln(z+r) + yz ln(x+r) + zx ln(y+r) − x²/2 atan(yz/(xr)) − y²/2 atan(zx/(yr)) − z²/2 atan(xy/(zr)).
    private static func boxPotentialPrimitive(_ x: Double, _ y: Double, _ z: Double) -> Double {
        let r = (x * x + y * y + z * z).squareRoot()
        guard r > 0 else { return 0 }
        // ln(s + r), con la forma stabile per s < 0 (s + r = (r² − s²)/(r − s)).
        func logSum(_ s: Double, _ others2: Double) -> Double {
            s < 0 ? log(max(others2, 1e-300) / (r - s)) : log(s + r)
        }
        var value = 0.0
        if x != 0, y != 0 { value += x * y * logSum(z, x * x + y * y) }
        if y != 0, z != 0 { value += y * z * logSum(x, y * y + z * z) }
        if z != 0, x != 0 { value += z * x * logSum(y, z * z + x * x) }
        if x != 0 { value -= x * x / 2 * atan(y * z / (x * r)) }
        if y != 0 { value -= y * y / 2 * atan(z * x / (y * r)) }
        if z != 0 { value -= z * z / 2 * atan(x * y / (z * r)) }
        return value
    }

    /// Campo di una singola distribuzione lineare.
    private func field(at p: Vec3, of line: LineCharge) -> Vec3 {
        let k = constant * line.density
        switch line.shape {
        case .segment:
            // Segmento di lunghezza L: s = coordinata lungo il segmento, ρ = distanza dalla retta.
            let length = line.length
            guard length > 1e-12 else { return .zero }
            let t = line.unitDirection
            let r = p - line.start
            let s = r.dot(t)
            let perpendicular = r - t * s
            let rho = perpendicular.length
            let d0 = rho * rho + s * s
            let d1 = rho * rho + (s - length) * (s - length)
            guard d0 > 1e-18, d1 > 1e-18 else { return .zero }
            let inv0 = 1 / d0.squareRoot(), inv1 = 1 / d1.squareRoot()
            // E∥ = kλ (1/√(ρ²+(s−L)²) − 1/√(ρ²+s²)),  E⊥ = (kλ/ρ) (s/√(ρ²+s²) + (L−s)/√(ρ²+(L−s)²)).
            var e = t * (k * (inv1 - inv0))
            if rho > 1e-9 {
                e = e + perpendicular / rho * (k / rho * (s * inv0 + (length - s) * inv1))
            }
            return e
        case .infiniteLine:
            // E = 2kλ/ρ, radiale rispetto al filo.
            let t = line.unitDirection
            let r = p - line.start
            let perpendicular = r - t * r.dot(t)
            let rho2 = perpendicular.lengthSquared
            guard rho2 > 1e-18 else { return .zero }
            return perpendicular * (2 * k / rho2)
        case .ring:
            let radius = abs(line.radius)
            guard radius > 1e-12 else { return .zero }
            let n = line.unitDirection
            let q = p - line.start
            let z = q.dot(n)
            let inPlane = q - n * z
            let rho = inPlane.length
            if rho < 1e-9 * radius {
                // Sull'asse: E = kQ z / (R²+z²)^{3/2}, con Q = 2πRλ.
                let d2 = radius * radius + z * z
                return n * (k * 2 * Double.pi * radius * z / (d2 * d2.squareRoot()))
            }
            // Fuori asse: formula chiusa con gli integrali ellittici completi K ed E (media aritmetico-geometrica).
            let ring = Self.ringField(radius: radius, rho: rho, z: z)
            return (inPlane / rho) * (k * ring.rho) + n * (k * ring.z)
        }
    }

    /// Campo di un anello come somma di N elementi (regola dei trapezi; N cresce avvicinandosi all'anello).
    /// Non è usata dal calcolo, ma resta come riferimento indipendente per verificare la formula chiusa.
    fileprivate func ringFieldNumeric(at p: Vec3, of line: LineCharge) -> Vec3 {
        let k = constant * line.density
        let radius = abs(line.radius)
        let n = line.unitDirection
        let nearest = max(line.distance(to: p), 1e-9)
        let count = min(max(Int(13 * radius / nearest) + 64, 128), 8192)
        let (e1, e2) = LineCharge.perpendicularBasis(to: n)
        let dq = k * 2 * Double.pi * radius / Double(count)
        var total = Vec3.zero
        for i in 0..<count {
            let phi = 2 * Double.pi * (Double(i) + 0.5) / Double(count)
            let source = line.start + (e1 * cos(phi) + e2 * sin(phi)) * radius
            let d = p - source
            let d2 = d.lengthSquared
            guard d2 > 1e-18 else { continue }
            total = total + d * (dq / (d2 * d2.squareRoot()))
        }
        return total
    }
}
