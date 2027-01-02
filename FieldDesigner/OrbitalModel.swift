//
//  OrbitalModel.swift
//  FieldDesigner
//
//  Orbitali atomici: funzioni d'onda idrogenoidi con carica nucleare efficace (regole di Slater) per gli atomi
//  da H a Ne, densità di probabilità, sezione 2D (immagine) e nuvola di punti 3D.
//

import SwiftUI

/// Parte angolare reale di un orbitale.
nonisolated enum OrbitalAngular: String, CaseIterable {
    case s, px, py, pz, dz2, dxz, dyz, dxy, dx2y2

    var l: Int {
        switch self {
        case .s: 0
        case .px, .py, .pz: 1
        default: 2
        }
    }

    /// Valore della parte angolare (normalizzata) nella direzione (x, y, z).
    func value(_ x: Double, _ y: Double, _ z: Double) -> Double {
        let r2 = x * x + y * y + z * z
        if self == .s { return 0.5 / Double.pi.squareRoot() }
        guard r2 > 0 else { return 0 }
        let r = r2.squareRoot()
        switch self {
        case .s: return 0
        case .px: return (3 / (4 * Double.pi)).squareRoot() * x / r
        case .py: return (3 / (4 * Double.pi)).squareRoot() * y / r
        case .pz: return (3 / (4 * Double.pi)).squareRoot() * z / r
        case .dz2: return (5 / (16 * Double.pi)).squareRoot() * (3 * z * z - r2) / r2
        case .dxz: return (15 / (4 * Double.pi)).squareRoot() * x * z / r2
        case .dyz: return (15 / (4 * Double.pi)).squareRoot() * y * z / r2
        case .dxy: return (15 / (4 * Double.pi)).squareRoot() * x * y / r2
        case .dx2y2: return (15 / (16 * Double.pi)).squareRoot() * (x * x - y * y) / r2
        }
    }

    var subscriptName: String {
        switch self {
        case .s: ""
        case .px: "x"
        case .py: "y"
        case .pz: "z"
        case .dz2: "z²"
        case .dxz: "xz"
        case .dyz: "yz"
        case .dxy: "xy"
        case .dx2y2: "x²−y²"
        }
    }
}

/// Un orbitale: numero quantico principale e parte angolare.
nonisolated struct Orbital: Hashable, Identifiable {
    var n: Int
    var angular: OrbitalAngular

    var id: String { name }
    var l: Int { angular.l }

    var name: String {
        let letter = ["s", "p", "d"][angular.l]
        return "\(n)\(letter)" + (angular == .s ? "" : " (\(angular.subscriptName))")
    }

    /// Parte radiale R_nl(r), con r in raggi di Bohr e carica efficace `zeff`.
    func radial(_ r: Double, zeff z: Double) -> Double {
        let rho = z * r
        let k = z * z.squareRoot()
        switch (n, l) {
        case (1, 0): return 2 * k * exp(-rho)
        case (2, 0): return k / (2 * 2.0.squareRoot()) * (2 - rho) * exp(-rho / 2)
        case (2, 1): return k / (2 * 6.0.squareRoot()) * rho * exp(-rho / 2)
        case (3, 0): return 2 * k / (81 * 3.0.squareRoot()) * (27 - 18 * rho + 2 * rho * rho) * exp(-rho / 3)
        case (3, 1): return 8 * k / (27 * 6.0.squareRoot()) * (1 - rho / 6) * rho * exp(-rho / 3)
        case (3, 2): return 4 * k / (81 * 30.0.squareRoot()) * rho * rho * exp(-rho / 3)
        default: return 0
        }
    }

    /// Funzione d'onda (reale) nel punto (x, y, z), in raggi di Bohr.
    func psi(_ x: Double, _ y: Double, _ z: Double, zeff: Double) -> Double {
        let r = (x * x + y * y + z * z).squareRoot()
        return radial(r, zeff: zeff) * angular.value(x, y, z)
    }

    /// Raggio (raggi di Bohr) oltre il quale la probabilità è trascurabile.
    func extent(zeff: Double) -> Double {
        (n == 1 ? 5.0 : n == 2 ? 16.0 : 36.0) / zeff
    }

    static let all: [Orbital] = [
        Orbital(n: 1, angular: .s), Orbital(n: 2, angular: .s),
        Orbital(n: 2, angular: .px), Orbital(n: 2, angular: .py), Orbital(n: 2, angular: .pz),
        Orbital(n: 3, angular: .s),
        Orbital(n: 3, angular: .px), Orbital(n: 3, angular: .py), Orbital(n: 3, angular: .pz),
        Orbital(n: 3, angular: .dz2), Orbital(n: 3, angular: .dxz), Orbital(n: 3, angular: .dyz),
        Orbital(n: 3, angular: .dxy), Orbital(n: 3, angular: .dx2y2)
    ]
}

/// Orbitale occupato da un certo numero di elettroni, con la sua carica efficace.
nonisolated struct OccupiedOrbital: Identifiable {
    var orbital: Orbital
    var electrons: Int
    var zeff: Double

    var id: String { orbital.id }
}

/// Configurazione elettronica degli atomi neutri da H (Z = 1) a Ne (Z = 10).
nonisolated enum OrbitalAtom {
    static let names = ["H", "He", "Li", "Be", "B", "C", "N", "O", "F", "Ne"]

    static func symbol(z: Int) -> String { names[min(max(z, 1), 10) - 1] }

    /// Orbitali occupati: 1s, 2s e 2p con riempimento di Hund. Carica efficace secondo le regole di Slater.
    static func occupied(z: Int) -> [OccupiedOrbital] {
        let z = min(max(z, 1), 10)
        var result: [OccupiedOrbital] = []
        let inner = min(z, 2)
        result.append(OccupiedOrbital(orbital: Orbital(n: 1, angular: .s), electrons: inner,
                                      zeff: Double(z) - 0.30 * Double(inner - 1)))
        let outer = z - inner
        guard outer > 0 else { return result }
        // Gli elettroni del livello 2 si schermano tra loro per 0,35 ciascuno e sono schermati per 0,85 da quelli 1s.
        let zeff2 = Double(z) - 2 * 0.85 - 0.35 * Double(outer - 1)
        let twoS = min(outer, 2)
        result.append(OccupiedOrbital(orbital: Orbital(n: 2, angular: .s), electrons: twoS, zeff: zeff2))
        var p = outer - twoS
        guard p > 0 else { return result }
        // Regola di Hund: prima un elettrone per orbitale p, poi si accoppiano.
        let axes: [OrbitalAngular] = [.px, .py, .pz]
        var counts = [0, 0, 0]
        for i in 0..<p { counts[i % 3] += 1 }
        p = 0
        for (axis, count) in zip(axes, counts) where count > 0 {
            result.append(OccupiedOrbital(orbital: Orbital(n: 2, angular: axis), electrons: count, zeff: zeff2))
        }
        return result
    }

    /// Configurazione in forma testuale, per esempio "1s² 2s² 2p³".
    static func configuration(z: Int) -> String {
        let occ = occupied(z: z)
        let sup = ["", "", "²", "³", "⁴", "⁵", "⁶"]
        var parts: [String] = []
        let s1 = occ.filter { $0.orbital.n == 1 }.reduce(0) { $0 + $1.electrons }
        parts.append("1s" + (s1 == 1 ? "" : "²"))
        let s2 = occ.filter { $0.orbital.n == 2 && $0.orbital.l == 0 }.reduce(0) { $0 + $1.electrons }
        if s2 > 0 { parts.append("2s" + (s2 == 1 ? "" : "²")) }
        let p2 = occ.filter { $0.orbital.l == 1 }.reduce(0) { $0 + $1.electrons }
        if p2 > 0 { parts.append("2p" + (p2 == 1 ? "" : sup[min(p2, 6)])) }
        return parts.joined(separator: " ")
    }
}

/// Che cosa si disegna: un atomo (tutti gli orbitali occupati) oppure un solo orbitale idrogenoide.
nonisolated enum OrbitalSelection: Hashable {
    case atom
    case single(Orbital)
}

/// Stato di visualizzazione degli orbitali: funzione d'onda (o densità) da disegnare e nuvola di punti per il 3D.
nonisolated struct OrbitalDisplay {
    var z: Int
    var selection: OrbitalSelection
    /// Semi-lato (raggi di Bohr) della regione che contiene la nuvola.
    var extent: Double
    /// Punti campionati con la densità di probabilità, in raggi di Bohr, con il segno della funzione d'onda.
    var points: [(position: Vec3, positive: Bool)]

    static let bohrRadius = 5.29177210903e-11

    /// Orbitali da sommare, con la loro occupazione e la carica efficace.
    var terms: [OccupiedOrbital] {
        switch selection {
        case .atom: OrbitalAtom.occupied(z: z)
        case .single(let orbital): [OccupiedOrbital(orbital: orbital, electrons: 1, zeff: Double(z))]
        }
    }

    /// Densità di probabilità (elettroni per raggio di Bohr al cubo) nel punto dato (raggi di Bohr).
    static func density(_ terms: [OccupiedOrbital], _ x: Double, _ y: Double, _ z: Double) -> Double {
        var sum = 0.0
        for t in terms {
            let p = t.orbital.psi(x, y, z, zeff: t.zeff)
            sum += Double(t.electrons) * p * p
        }
        return sum
    }

    /// Crea la visualizzazione campionando `count` punti con il metodo del rifiuto.
    static func make(z: Int, selection: OrbitalSelection, count: Int = 5000) -> OrbitalDisplay {
        var display = OrbitalDisplay(z: z, selection: selection, extent: 1, points: [])
        let terms = display.terms
        let extent = terms.map { $0.orbital.extent(zeff: $0.zeff) }.max() ?? 5
        display.extent = extent

        // Massimo della densità su una griglia (più l'origine, dove gli orbitali s hanno il picco).
        var peak = density(terms, 0, 0, 0)
        let steps = 24
        for i in 0...steps { for j in 0...steps { for k in 0...steps {
            let x = (Double(i) / Double(steps) * 2 - 1) * extent
            let y = (Double(j) / Double(steps) * 2 - 1) * extent
            let z = (Double(k) / Double(steps) * 2 - 1) * extent
            peak = max(peak, density(terms, x, y, z))
        } } }
        peak *= 1.2

        var generator = SystemRandomNumberGenerator()
        var tries = 0
        while display.points.count < count, tries < 4_000_000 {
            tries += 1
            let x = Double.random(in: -extent...extent, using: &generator)
            let y = Double.random(in: -extent...extent, using: &generator)
            let z = Double.random(in: -extent...extent, using: &generator)
            guard Double.random(in: 0...peak, using: &generator) < density(terms, x, y, z) else { continue }
            var sign = true
            if case .single(let orbital) = selection, let t = terms.first {
                sign = orbital.psi(x, y, z, zeff: t.zeff) >= 0
            }
            display.points.append((Vec3(x: x, y: y, z: z), sign))
        }
        return display
    }

    /// Descrizione breve: configurazione e carica efficace.
    var summary: String {
        switch selection {
        case .atom:
            let occ = OrbitalAtom.occupied(z: z)
            let zeffs = occ.map { "\($0.orbital.n)\(["s", "p", "d"][$0.orbital.l]) \(String(format: "%.2f", $0.zeff))" }
            var seen = Set<String>()
            let unique = zeffs.filter { seen.insert($0).inserted }
            return "\(OrbitalAtom.symbol(z: z)): \(OrbitalAtom.configuration(z: z)). Z efficace: " + unique.joined(separator: ", ")
        case .single(let orbital):
            return "Orbitale \(orbital.name) con Z = \(z). Colori: funzione d'onda positiva / negativa."
        }
    }
}

// MARK: - Disegno

extension OrbitalDisplay {
    /// Immagine della sezione del piano di proiezione (coordinata normale = 0) di dimensione `width`×`height` pixel.
    /// `world` dà il punto del mondo (in metri) corrispondente a un pixel.
    func sliceImage(width: Int, height: Int, world: (Double, Double) -> Vec3) -> CGImage? {
        guard width > 0, height > 0 else { return nil }
        let terms = self.terms
        let isSingle: Bool
        if case .single = selection { isSingle = true } else { isSingle = false }
        var pixels = [UInt8](repeating: 0, count: width * height * 4)

        // Massimo della densità nella sezione, per normalizzare la scala dei colori.
        var values = [Double](repeating: 0, count: width * height)
        var signs = [Bool](repeating: true, count: width * height)
        var peak = 0.0
        let a0 = Self.bohrRadius
        for j in 0..<height {
            for i in 0..<width {
                let p = world(Double(i) + 0.5, Double(j) + 0.5)
                let x = p.x / a0, y = p.y / a0, z = p.z / a0
                let d = Self.density(terms, x, y, z)
                values[j * width + i] = d
                peak = max(peak, d)
                if isSingle, let t = terms.first {
                    signs[j * width + i] = t.orbital.psi(x, y, z, zeff: t.zeff) >= 0
                }
            }
        }
        guard peak > 0 else { return nil }
        // Scala logaritmica su 3,5 decadi sotto il massimo: si vede anche la coda della nuvola.
        let decades = 3.5
        for index in 0..<values.count where values[index] > 0 {
            let t = (log10(values[index] / peak) + decades) / decades
            guard t > 0 else { continue }
            let alpha = min(t, 1) * 0.9
            let color: (Double, Double, Double) = isSingle
                ? (signs[index] ? (1.0, 0.55, 0.1) : (0.2, 0.55, 1.0))
                : (0.2, 0.75, 1.0)
            // Formato con alfa premoltiplicato.
            pixels[index * 4] = UInt8(color.0 * alpha * 255)
            pixels[index * 4 + 1] = UInt8(color.1 * alpha * 255)
            pixels[index * 4 + 2] = UInt8(color.2 * alpha * 255)
            pixels[index * 4 + 3] = UInt8(alpha * 255)
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                       space: CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    /// Nuvola di punti in 3D: `project` converte un punto del mondo (metri) in coordinate schermo.
    func drawCloud(in context: inout GraphicsContext, project: (Vec3) -> CGPoint?) {
        let a0 = Self.bohrRadius
        var positive = Path(), negative = Path()
        for point in points {
            guard let p = project(point.position * a0) else { continue }
            let dot = CGRect(x: p.x - 1.2, y: p.y - 1.2, width: 2.4, height: 2.4)
            if point.positive { positive.addEllipse(in: dot) } else { negative.addEllipse(in: dot) }
        }
        var isSingle = false
        if case .single = selection { isSingle = true }
        context.fill(positive, with: .color(isSingle ? Color.orange.opacity(0.45) : Color.cyan.opacity(0.35)))
        context.fill(negative, with: .color(Color.blue.opacity(0.5)))
    }
}

// MARK: - Scena

extension FieldScene {
    /// Mostra gli orbitali di un atomo (Z da 1 a 10) oppure un solo orbitale idrogenoide: nucleo al centro, vista
    /// adattata alla scala atomica. Sostituisce lo scenario del campo elettrico (si può annullare con ⌘Z).
    func setUpOrbitals(z: Int, selection: OrbitalSelection) {
        if fieldKind != .electric { switchField(to: .electric) }
        removeAll()
        stopParticle()
        stopAtom()
        sources.append(FieldSource(position: .zero, strength: Double(z) * ReferenceTables.e))
        let display = OrbitalDisplay.make(z: z, selection: selection)
        orbitalDisplay = display
        projectionPlane = .xy
        observerOnPositiveSide = true
        probeHeight = 0
        viewCenter = .zero
        cameraTarget = .zero
        viewWidth = 2.2 * display.extent * OrbitalDisplay.bohrRadius
        cameraDistance = viewWidth * 5 / 3
    }
}
