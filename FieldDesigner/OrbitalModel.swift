//
//  OrbitalModel.swift
//  FieldDesigner
//
//  Orbitali atomici: funzioni d'onda idrogenoidi con carica nucleare efficace (regole di Slater) per gli atomi
//  da H a Ne, densità di probabilità, sezione 2D (immagine) e nuvola di punti 3D.
//

import SwiftUI
import Dispatch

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
        case (4, 0): return k / 4 * (1 - 3 * rho / 4 + rho * rho / 8 - rho * rho * rho / 192) * exp(-rho / 4)
        case (4, 1): return 5.0.squareRoot() / (16 * 3.0.squareRoot()) * k * rho * (1 - rho / 4 + rho * rho / 80) * exp(-rho / 4)
        case (4, 2): return k / (64 * 5.0.squareRoot()) * rho * rho * (1 - rho / 12) * exp(-rho / 4)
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
        (n == 1 ? 5.0 : n == 2 ? 16.0 : n == 3 ? 36.0 : 64.0) / zeff
    }

    static let all: [Orbital] = [
        Orbital(n: 1, angular: .s), Orbital(n: 2, angular: .s),
        Orbital(n: 2, angular: .px), Orbital(n: 2, angular: .py), Orbital(n: 2, angular: .pz),
        Orbital(n: 3, angular: .s),
        Orbital(n: 3, angular: .px), Orbital(n: 3, angular: .py), Orbital(n: 3, angular: .pz),
        Orbital(n: 3, angular: .dz2), Orbital(n: 3, angular: .dxz), Orbital(n: 3, angular: .dyz),
        Orbital(n: 3, angular: .dxy), Orbital(n: 3, angular: .dx2y2),
        Orbital(n: 4, angular: .s),
        Orbital(n: 4, angular: .px), Orbital(n: 4, angular: .py), Orbital(n: 4, angular: .pz),
        Orbital(n: 4, angular: .dz2), Orbital(n: 4, angular: .dxz), Orbital(n: 4, angular: .dyz),
        Orbital(n: 4, angular: .dxy), Orbital(n: 4, angular: .dx2y2)
    ]
}

/// Orbitale occupato da un certo numero di elettroni, con la sua carica efficace.
nonisolated struct OccupiedOrbital: Identifiable {
    var orbital: Orbital
    var electrons: Int
    var zeff: Double

    var id: String { orbital.id }
}

/// Configurazione elettronica degli atomi neutri da H (Z = 1) a Kr (Z = 36).
nonisolated enum OrbitalAtom {
    static let maxZ = 36

    static let symbols = ["H", "He", "Li", "Be", "B", "C", "N", "O", "F", "Ne", "Na", "Mg", "Al", "Si", "P", "S", "Cl", "Ar",
                          "K", "Ca", "Sc", "Ti", "V", "Cr", "Mn", "Fe", "Co", "Ni", "Cu", "Zn", "Ga", "Ge", "As", "Se", "Br", "Kr"]
    static let elementNames = ["Idrogeno", "Elio", "Litio", "Berillio", "Boro", "Carbonio", "Azoto", "Ossigeno", "Fluoro", "Neon",
                               "Sodio", "Magnesio", "Alluminio", "Silicio", "Fosforo", "Zolfo", "Cloro", "Argon",
                               "Potassio", "Calcio", "Scandio", "Titanio", "Vanadio", "Cromo", "Manganese", "Ferro", "Cobalto",
                               "Nichel", "Rame", "Zinco", "Gallio", "Germanio", "Arsenico", "Selenio", "Bromo", "Kripton"]

    static func symbol(z: Int) -> String { symbols[min(max(z, 1), maxZ) - 1] }
    static func elementName(z: Int) -> String { elementNames[min(max(z, 1), maxZ) - 1] }

    /// Sottolivello con il suo numero di elettroni.
    struct Subshell: Equatable {
        var n: Int
        var l: Int
        var electrons: Int

        var label: String { "\(n)\(["s", "p", "d"][l])" }
    }

    /// Sottolivelli occupati dell'atomo neutro, nell'ordine di riempimento (1s 2s 2p 3s 3p 4s 3d 4p), con le
    /// eccezioni del cromo e del rame.
    static func subshells(z: Int) -> [Subshell] {
        let z = min(max(z, 1), maxZ)
        var order: [(n: Int, l: Int, capacity: Int)] = [(1, 0, 2), (2, 0, 2), (2, 1, 6), (3, 0, 2), (3, 1, 6),
                                                          (4, 0, 2), (3, 2, 10), (4, 1, 6)]
        if z == 24 { order[5].capacity = 1; order[6].capacity = 5 }      // Cr: 4s1 3d5
        if z == 29 { order[5].capacity = 1; order[6].capacity = 10 }     // Cu: 4s1 3d10
        var remaining = z
        var result: [Subshell] = []
        for entry in order where remaining > 0 {
            var electrons = min(entry.capacity, remaining)
            // Per Cr e Cu la capacità ridotta del 4s va completata dal 3d: gli elettroni avanzati passano avanti.
            if z == 24 || z == 29, entry.n == 4, entry.l == 0 { electrons = min(1, remaining) }
            result.append(Subshell(n: entry.n, l: entry.l, electrons: electrons))
            remaining -= electrons
        }
        return result.sorted { ($0.n, $0.l) < ($1.n, $1.l) }
    }

    /// Schermatura (regole di Slater) su un elettrone di un sottolivello (n, l) dovuta agli elettroni `others`.
    private static func screening(n: Int, l: Int, others: [Subshell]) -> Double {
        var total = 0.0
        for shell in others {
            let count = Double(shell.electrons)
            if l < 2 {
                if shell.n == n, shell.l < 2 { total += (n == 1 ? 0.30 : 0.35) * count }
                else if shell.n == n - 1 { total += 0.85 * count }
                else if shell.n < n - 1 { total += count }
            } else {
                if shell.n == n, shell.l == 2 { total += 0.35 * count }
                else if shell.n < n || (shell.n == n && shell.l < 2) { total += count }
            }
        }
        return total
    }

    /// Carica nucleare efficace (Slater) per un elettrone nel sottolivello (n, l). Se il sottolivello è occupato
    /// nello stato fondamentale vale per uno dei suoi elettroni; altrimenti (stato eccitato) si toglie un elettrone
    /// dal sottolivello più esterno e lo si mette in (n, l).
    static func zeff(z: Int, n: Int, l: Int) -> Double {
        var shells = subshells(z: z)
        if let index = shells.firstIndex(where: { $0.n == n && $0.l == l }) {
            shells[index].electrons -= 1
        } else if let outer = shells.indices.max(by: { (shells[$0].n, shells[$0].l) < (shells[$1].n, shells[$1].l) }) {
            shells[outer].electrons -= 1
        }
        return max(Double(z) - screening(n: n, l: l, others: shells), 1)
    }

    /// Un orbitale è occupato se il suo sottolivello contiene elettroni che, con la regola di Hund, lo riempiono.
    static func isOccupied(_ orbital: Orbital, z: Int) -> Bool {
        occupied(z: z).contains { $0.orbital == orbital }
    }

    /// Orbitali occupati, con gli elettroni di ogni sottolivello distribuiti secondo la regola di Hund
    /// (prima uno per orbitale, poi si accoppiano) e la carica efficace di Slater.
    static func occupied(z: Int) -> [OccupiedOrbital] {
        var result: [OccupiedOrbital] = []
        for shell in subshells(z: z) where shell.electrons > 0 {
            let zeff = Self.zeff(z: z, n: shell.n, l: shell.l)
            let angulars: [OrbitalAngular] = shell.l == 0 ? [.s] : shell.l == 1 ? [.px, .py, .pz]
                : [.dz2, .dxz, .dyz, .dxy, .dx2y2]
            var counts = [Int](repeating: 0, count: angulars.count)
            for i in 0..<shell.electrons { counts[i % angulars.count] += 1 }
            for (angular, count) in zip(angulars, counts) where count > 0 {
                result.append(OccupiedOrbital(orbital: Orbital(n: shell.n, angular: angular), electrons: count, zeff: zeff))
            }
        }
        return result
    }

    /// Configurazione in forma testuale, per esempio "1s² 2s² 2p³".
    static func configuration(z: Int) -> String {
        let digits = Array("⁰¹²³⁴⁵⁶⁷⁸⁹")
        func superscript(_ value: Int) -> String {
            value == 1 ? "" : String(String(value).compactMap { $0.wholeNumberValue.map { digits[$0] } })
        }
        return subshells(z: z).filter { $0.electrons > 0 }.map { $0.label + superscript($0.electrons) }.joined(separator: " ")
    }
}

/// Colori dei sottolivelli (un colore per ogni coppia n, l) e, per un orbitale singolo, del segno della funzione d'onda.
nonisolated enum OrbitalPalette {
    typealias RGB = (r: Double, g: Double, b: Double)

    static let subshells: [(n: Int, l: Int)] = [(1, 0), (2, 0), (2, 1), (3, 0), (3, 1), (3, 2), (4, 0), (4, 1), (4, 2)]
    private static let colors: [RGB] = [
        (1.00, 0.25, 0.25),   // 1s rosso
        (1.00, 0.60, 0.10),   // 2s arancione
        (0.95, 0.80, 0.10),   // 2p giallo
        (0.40, 0.80, 0.20),   // 3s verde
        (0.10, 0.75, 0.60),   // 3p verde acqua
        (0.20, 0.50, 1.00),   // 3d blu
        (0.60, 0.35, 0.95),   // 4s viola
        (0.90, 0.30, 0.80),   // 4p magenta
        (0.55, 0.55, 0.60)    // 4d grigio
    ]
    /// Numero massimo di gruppi di colore (i sottolivelli da 1s a 4d).
    static let groupCount = 9
    static let positiveSign: RGB = (1.0, 0.55, 0.1)
    static let negativeSign: RGB = (0.2, 0.55, 1.0)

    /// Indice del colore di un sottolivello.
    static func index(n: Int, l: Int) -> UInt8 {
        UInt8(subshells.firstIndex { $0.n == n && $0.l == l } ?? 0)
    }

    /// Colore di un indice: per un atomo è il sottolivello, per un orbitale singolo 0 = segno positivo, 1 = negativo.
    static func color(_ index: UInt8, single: Bool) -> RGB {
        if single { return index == 0 ? positiveSign : negativeSign }
        return colors[min(Int(index), colors.count - 1)]
    }

    static func swiftUIColor(_ rgb: RGB) -> Color { Color(red: rgb.r, green: rgb.g, blue: rgb.b) }
}

/// Come si disegnano gli orbitali nella vista 3D.
nonisolated enum OrbitalStyle: String, CaseIterable, Identifiable {
    case continuous, cloud

    var id: Self { self }
    var title: String { self == .continuous ? "Colorazione continua" : "Nuvola di punti" }
}

/// Che cosa si disegna: un atomo (tutti gli orbitali occupati) oppure un solo orbitale idrogenoide.
nonisolated enum OrbitalSelection: Hashable {
    case atom
    case single(Orbital)
}

/// Stato di visualizzazione degli orbitali: funzione d'onda (o densità) da disegnare e nuvola di punti per il 3D.
/// Generatore pseudocasuale veloce (SplitMix64): quello di sistema è molto più lento e qui servono centinaia di migliaia di numeri.
nonisolated struct FastRandom: RandomNumberGenerator {
    private var state: UInt64

    init() { state = UInt64.random(in: UInt64.min...UInt64.max) }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Punti di un livello in array separati (coordinate in metri), pensati per cicli veloci e paralleli.
nonisolated struct FlatCloud {
    var x: [Double] = [], y: [Double] = [], z: [Double] = []
    /// Distanza dal nucleo (m) e segno della funzione d'onda.
    var radius: [Double] = []
    var color: [UInt8] = []

    init(_ samples: [(position: Vec3, color: UInt8)], scale: Double) {
        x.reserveCapacity(samples.count); y.reserveCapacity(samples.count); z.reserveCapacity(samples.count)
        for sample in samples {
            let p = sample.position * scale
            x.append(p.x); y.append(p.y); z.append(p.z)
            radius.append(p.length)
            color.append(sample.color)
        }
    }

    var count: Int { x.count }
}

nonisolated struct OrbitalDisplay {
    /// Identifica questa nuvola: serve alle cache delle immagini (cambia solo se la nuvola viene rigenerata).
    let id = UUID()
    var z: Int
    var selection: OrbitalSelection
    /// Semi-lato (raggi di Bohr) della regione che contiene la nuvola.
    var extent: Double
    typealias Sample = (position: Vec3, color: UInt8)
    /// Punti campionati con la densità di probabilità, in raggi di Bohr, con il segno della funzione d'onda.
    /// Il livello 0 copre tutta la nuvola; ogni livello successivo è limitato a un raggio 4 volte minore, così
    /// avvicinandosi al nucleo restano abbastanza punti per disegnare gli orbitali interni.
    var levels: [[Sample]]
    /// Gli stessi punti in forma piatta (metri) per il disegno veloce: un livello per ogni livello di `levels`.
    var flat: [FlatCloud] = []

    var points: [Sample] { levels.first ?? [] }

    /// Raggio (raggi di Bohr) entro cui cade il livello di punti di indice `level`.
    func cutoff(level: Int) -> Double { extent / pow(4, Double(level)) }

    /// Livello più adatto a mostrare la nuvola entro il raggio `radius` (raggi di Bohr).
    func level(forRadius radius: Double) -> Int {
        var best = 0
        for k in 1..<max(levels.count, 1) where cutoff(level: k) >= radius { best = k }
        return best
    }

    static let bohrRadius = 5.29177210903e-11

    /// Semi-lato (raggi di Bohr) della nuvola per una scelta, senza calcolare i punti.
    static func extent(z: Int, selection: OrbitalSelection) -> Double {
        let terms = OrbitalDisplay(z: z, selection: selection, extent: 1, levels: []).terms
        return terms.map { $0.orbital.extent(zeff: $0.zeff) }.max() ?? 5
    }

    /// Raggio medio (raggi di Bohr) dell'orbitale più esterno: serve a inquadrare la nuvola.
    static func outerRadius(z: Int, selection: OrbitalSelection) -> Double {
        let terms = OrbitalDisplay(z: z, selection: selection, extent: 1, levels: []).terms
        return terms.map { (3 * Double($0.orbital.n * $0.orbital.n) - Double($0.orbital.l * ($0.orbital.l + 1))) / (2 * $0.zeff) }.max() ?? 2
    }

    /// Orbitali da sommare, con la loro occupazione e la carica efficace.
    var terms: [OccupiedOrbital] {
        switch selection {
        case .atom: OrbitalAtom.occupied(z: z)
        case .single(let orbital): [OccupiedOrbital(orbital: orbital, electrons: 1, zeff: OrbitalAtom.zeff(z: z, n: orbital.n, l: orbital.l))]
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

    private static func randomDirection(_ generator: inout FastRandom) -> (Double, Double, Double) {
        let z = Double.random(in: -1...1, using: &generator)
        let phi = Double.random(in: 0..<(2 * Double.pi), using: &generator)
        let s = (1 - z * z).squareRoot()
        return (s * cos(phi), s * sin(phi), z)
    }

    /// Crea la visualizzazione campionando circa `count` punti.
    /// Nuvole già calcolate, per scelta: tornare a una scelta precedente è immediato.
    private struct CacheKey: Hashable { var z: Int; var selection: OrbitalSelection }
    nonisolated(unsafe) private static var memo: [CacheKey: OrbitalDisplay] = [:]
    private static let memoLock = NSLock()

    static func make(z: Int, selection: OrbitalSelection, count: Int = 24000) -> OrbitalDisplay {
        let key = CacheKey(z: z, selection: selection)
        memoLock.lock()
        let cached = memo[key]
        memoLock.unlock()
        if let cached { return cached }
        var display = OrbitalDisplay(z: z, selection: selection, extent: 1, levels: [])
        let terms = display.terms
        let extent = terms.map { $0.orbital.extent(zeff: $0.zeff) }.max() ?? 5
        display.extent = extent
        // I quattro livelli sono indipendenti: si calcolano in parallelo.
        let levelCount = 5
        var results = [[Sample]](repeating: [], count: levelCount)
        let lock = NSLock()
        DispatchQueue.concurrentPerform(iterations: levelCount) { level in
            var generator = FastRandom()
            let points = samples(terms: terms, selection: selection, count: count,
                                 cutoff: extent / pow(4, Double(level)), generator: &generator)
            lock.lock()
            results[level] = points
            lock.unlock()
        }
        display.levels = results
        display.flat = results.map { FlatCloud($0, scale: bohrRadius) }
        memoLock.lock()
        if memo.count > 12 { memo.removeAll() }
        memo[key] = display
        memoLock.unlock()
        return display
    }

    /// Campiona `count` punti con la densità di probabilità entro il raggio `cutoff` (raggi di Bohr).
    /// La densità totale è la somma delle densità dei singoli orbitali: si sceglie un orbitale con probabilità
    /// proporzionale alla sua occupazione e alla probabilità che cade entro `cutoff`, poi si campiona il raggio dalla
    /// distribuzione radiale (funzione di ripartizione tabulata) e la direzione per rifiuto sulla parte angolare.
    private static func samples(terms: [OccupiedOrbital], selection: OrbitalSelection, count: Int, cutoff: Double,
                                generator: inout FastRandom) -> [Sample] {
        let bins = 600
        struct Table { var term: OccupiedOrbital; var limit: Double; var cumulative: [Double]; var weight: Double }
        var tables: [Table] = []
        for term in terms {
            let limit = min(term.orbital.extent(zeff: term.zeff), cutoff)
            var cumulative = [Double](repeating: 0, count: bins + 1)
            for i in 1...bins {
                let r = (Double(i) - 0.5) / Double(bins) * limit
                let f = term.orbital.radial(r, zeff: term.zeff)
                cumulative[i] = cumulative[i - 1] + r * r * f * f
            }
            // Probabilità dell'orbitale entro `limit` (integrale con passo limit/bins), pesata con le occupazioni.
            let weight = Double(term.electrons) * (cumulative.last ?? 0) * limit / Double(bins)
            if weight > 0 { tables.append(Table(term: term, limit: limit, cumulative: cumulative, weight: weight)) }
        }
        let totalWeight = tables.reduce(0) { $0 + $1.weight }
        guard totalWeight > 0 else { return [] }
        var result: [Sample] = []
        for table in tables {
            let share = Int((Double(count) * table.weight / totalWeight).rounded())
            let orbital = table.term.orbital
            let total = table.cumulative[bins]
            var angularMax = 0.0
            for _ in 0..<3000 {
                let (x, y, z) = randomDirection(&generator)
                angularMax = max(angularMax, pow(orbital.angular.value(x, y, z), 2))
            }
            angularMax *= 1.1
            var produced = 0
            while produced < share {
                let (x, y, z) = randomDirection(&generator)
                let a = orbital.angular.value(x, y, z)
                guard Double.random(in: 0...angularMax, using: &generator) < a * a else { continue }
                let target = Double.random(in: 0..<total, using: &generator)
                var low = 0, high = bins
                while high - low > 1 {
                    let mid = (low + high) / 2
                    if table.cumulative[mid] <= target { low = mid } else { high = mid }
                }
                let span = table.cumulative[high] - table.cumulative[low]
                let fraction = span > 0 ? (target - table.cumulative[low]) / span : 0.5
                let r = (Double(low) + fraction) / Double(bins) * table.limit
                var colorIndex = OrbitalPalette.index(n: orbital.n, l: orbital.l)
                if case .single = selection { colorIndex = a * orbital.radial(r, zeff: table.term.zeff) >= 0 ? 0 : 1 }
                result.append((Vec3(x: x * r, y: y * r, z: z * r), colorIndex))
                produced += 1
            }
        }
        return result
    }

    /// Descrizione breve: configurazione e carica efficace.
    var summary: String {
        switch selection {
        case .atom:
            let occ = OrbitalAtom.occupied(z: z)
            let zeffs = occ.map { "\($0.orbital.n)\(["s", "p", "d"][$0.orbital.l]) \(String(format: "%.2f", $0.zeff))" }
            var seen = Set<String>()
            let unique = zeffs.filter { seen.insert($0).inserted }
            return "\(OrbitalAtom.elementName(z: z)) (\(OrbitalAtom.symbol(z: z))): \(OrbitalAtom.configuration(z: z)). Z efficace: " + unique.joined(separator: ", ")
        case .single(let orbital):
            let state = OrbitalAtom.isOccupied(orbital, z: z) ? "occupato" : "eccitato"
            let zeff = OrbitalAtom.zeff(z: z, n: orbital.n, l: orbital.l)
            return "Orbitale \(orbital.name) di \(OrbitalAtom.elementName(z: z)) (\(state)), Z efficace \(String(format: "%.2f", zeff)). Colori: funzione d'onda positiva / negativa."
        }
    }
}

// MARK: - Disegno

extension OrbitalDisplay {
    /// Immagine della sezione del piano di proiezione (coordinata normale = 0) di dimensione `width`×`height` pixel.
    /// `world` dà il punto del mondo (in metri) corrispondente a un pixel.
    func sliceImage(width: Int, height: Int, world: @Sendable (Double, Double) -> Vec3) -> CGImage? {
        guard width > 0, height > 0 else { return nil }
        let terms = self.terms
        let isSingle = self.isSingle
        // Colore di ogni termine: sottolivello (atomo) oppure segno della funzione d'onda (orbitale singolo).
        let termColors: [OrbitalPalette.RGB] = terms.map {
            OrbitalPalette.color(OrbitalPalette.index(n: $0.orbital.n, l: $0.orbital.l), single: false)
        }
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        var values = [Double](repeating: 0, count: width * height)
        var colors = [Float](repeating: 0, count: width * height * 3)
        let a0 = Self.bohrRadius
        // Le righe sono indipendenti: si calcolano in parallelo.
        values.withUnsafeMutableBufferPointer { valueBuffer in
            colors.withUnsafeMutableBufferPointer { colorBuffer in
                nonisolated(unsafe) let valueOut = valueBuffer, colorOut = colorBuffer
                DispatchQueue.concurrentPerform(iterations: height) { j in
                    for i in 0..<width {
                        let p = world(Double(i) + 0.5, Double(j) + 0.5)
                        let x = p.x / a0, y = p.y / a0, z = p.z / a0
                        var total = 0.0, r = 0.0, g = 0.0, b = 0.0
                        for (k, term) in terms.enumerated() {
                            let psi = term.orbital.psi(x, y, z, zeff: term.zeff)
                            let d = Double(term.electrons) * psi * psi
                            total += d
                            let c = isSingle ? (psi >= 0 ? OrbitalPalette.positiveSign : OrbitalPalette.negativeSign) : termColors[k]
                            r += d * c.r; g += d * c.g; b += d * c.b
                        }
                        let index = j * width + i
                        valueOut[index] = total
                        if total > 0 {
                            colorOut[index * 3] = Float(r / total)
                            colorOut[index * 3 + 1] = Float(g / total)
                            colorOut[index * 3 + 2] = Float(b / total)
                        }
                    }
                }
            }
        }
        let peak = values.max() ?? 0
        guard peak > 0 else { return nil }
        // Scala logaritmica su 3,5 decadi sotto il massimo: si vede anche la coda della nuvola.
        let decades = 3.5
        for index in 0..<values.count where values[index] > 0 {
            let t = (log10(values[index] / peak) + decades) / decades
            guard t > 0 else { continue }
            let alpha = min(t, 1) * 0.9
            // Formato con alfa premoltiplicato.
            pixels[index * 4] = UInt8(Double(colors[index * 3]) * alpha * 255)
            pixels[index * 4 + 1] = UInt8(Double(colors[index * 3 + 1]) * alpha * 255)
            pixels[index * 4 + 2] = UInt8(Double(colors[index * 3 + 2]) * alpha * 255)
            pixels[index * 4 + 3] = UInt8(alpha * 255)
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                       space: CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    var isSingle: Bool {
        if case .single = selection { true } else { false }
    }

    /// Sottolivelli presenti con il loro colore, per la legenda (vuota per un orbitale singolo).
    var legend: [(label: String, color: OrbitalPalette.RGB)] {
        guard !isSingle else { return [] }
        var seen = Set<UInt8>()
        var result: [(String, OrbitalPalette.RGB)] = []
        for term in terms {
            let index = OrbitalPalette.index(n: term.orbital.n, l: term.orbital.l)
            guard seen.insert(index).inserted else { continue }
            result.append((OrbitalAtom.Subshell(n: term.orbital.n, l: term.orbital.l, electrons: 0).label,
                           OrbitalPalette.color(index, single: false)))
        }
        return result
    }

    /// Peso di visibilità di un punto a distanza `radius` dal nucleo quando la camera dista `viewRadius` dal nucleo:
    /// avvicinandosi al centro (viaggio dentro l'atomo) spariscono gli strati più esterni dei punti.
    @_optimize(speed)
    private static func visibility(radius: Double, viewRadius: Double) -> Float {
        let limit = cutoffFactor * viewRadius
        let t = (1.15 * limit - radius) / (0.3 * limit)
        return Float(min(max(t, 0), 1))
    }

    /// Frazione della distanza camera-nucleo entro cui si vedono i punti: avvicinandosi, gli strati esterni spariscono.
    static let cutoffFactor = 0.9

    /// Colorazione continua in 3D: la densità dei punti proiettati sullo schermo (densità di colonna) si trasforma in
    /// un'immagine con la stessa scala colori della sezione 2D. `viewRadius` è la distanza (m) della camera dal
    /// nucleo: i punti più lontani dal nucleo di essa non si vedono, e il loro livello di campionamento si adegua.
    /// `cell` è il lato in punti di una cella e `pointStride` prende un punto ogni tanti: valori grandi danno
    /// un'anteprima rapida (durante lo zoom), i valori normali l'immagine definitiva.
    @_optimize(speed)
    func continuousImage(camera: Camera3D, viewRadius: Double, cell: CGFloat = OrbitalDisplay.continuousCell,
                         pointStride: Int = 1) -> CGImage? {
        let size = camera.size
        let width = Int(size.width / cell), height = Int(size.height / cell)
        guard width > 2, height > 2 else { return nil }
        let a0 = Self.bohrRadius
        let level = level(forRadius: 1.15 * Self.cutoffFactor * viewRadius / a0)
        // Raggio (m) con cui si "spalma" ogni punto: proporzionale alla sua distanza dal nucleo (vicino al nucleo i
        // punti sono fitti, lontano sono radi), con un minimo.
        let minSplat = 0.004 * extent * a0 / pow(4, Double(level))
        let cloud = flat[level]
        // Parametri della camera come numeri semplici (l'elaborazione parallela non tocca tipi dell'interfaccia).
        let cam = (px: camera.position.x, py: camera.position.y, pz: camera.position.z,
                   fx: camera.forward.x, fy: camera.forward.y, fz: camera.forward.z,
                   rx: camera.right.x, ry: camera.right.y, rz: camera.right.z,
                   ux: camera.up.x, uy: camera.up.y, uz: camera.up.z,
                   focal: camera.focal, near: camera.nearPlane)
        let halfWidth = Double(size.width) / 2, halfHeight = Double(size.height) / 2
        let cellSize = Double(cell)
        // I punti si dividono in blocchi elaborati in parallelo, ognuno con i propri accumulatori, poi sommati.
        let chunks = 8
        let chunkSize = (cloud.count + chunks - 1) / chunks
        // Per ogni cella si accumula il peso di ciascun gruppo (sottolivello, o segno per un orbitale singolo):
        // ogni gruppo si normalizza sul proprio massimo, così si vedono tutti gli strati, anche quelli diffusi.
        let groups = OrbitalPalette.groupCount
        let cellCount = width * height
        // Un accumulatore per blocco (memoria non controllata), liberati alla fine.
        let partials = (0..<chunks).map { _ -> UnsafeMutablePointer<Float> in
            let buffer = UnsafeMutablePointer<Float>.allocate(capacity: cellCount * groups)
            buffer.initialize(repeating: 0, count: cellCount * groups)
            return buffer
        }
        defer { partials.forEach { $0.deallocate() } }
        let single = isSingle
        DispatchQueue.concurrentPerform(iterations: chunks) { chunk in
            // Buffer non controllato: nel ciclo interno il controllo dei limiti degli array costa troppo.
            let acc = partials[chunk]
            let start = chunk * chunkSize, end = min(start + chunkSize, cloud.count)
            if start < end {
                cloud.x.withUnsafeBufferPointer { xs in cloud.y.withUnsafeBufferPointer { ys in
                cloud.z.withUnsafeBufferPointer { zs in cloud.radius.withUnsafeBufferPointer { radii in
                cloud.color.withUnsafeBufferPointer { colors in
                Self.splat(xs: xs.baseAddress!, ys: ys.baseAddress!, zs: zs.baseAddress!, radii: radii.baseAddress!,
                           colors: colors.baseAddress!, start: start, end: end, pointStride: pointStride,
                           cam: cam, viewRadius: viewRadius, minSplat: minSplat, halfWidth: halfWidth,
                           halfHeight: halfHeight, cellSize: cellSize, width: width, height: height,
                           groups: groups, acc: acc)
                } } } } }
            }
        }
        // Somma dei blocchi e massimo di ogni gruppo, in parallelo su fasce di celle.
        let total = UnsafeMutablePointer<Float>.allocate(capacity: cellCount * groups)
        defer { total.deallocate() }
        let bands = 8
        let bandSize = (cellCount + bands - 1) / bands
        var bandPeaks = [Float](repeating: 0, count: bands * groups)
        partials.withUnsafeBufferPointer { partsBuffer in
            bandPeaks.withUnsafeMutableBufferPointer { peaksBuffer in
                nonisolated(unsafe) let parts = partsBuffer.baseAddress!
                nonisolated(unsafe) let peakOut = peaksBuffer.baseAddress!
                DispatchQueue.concurrentPerform(iterations: bands) { band in
                    let lo = band * bandSize, hi = min(lo + bandSize, cellCount)
                    Self.combine(parts: parts, partCount: chunks, total: total, peaks: peakOut + band * groups,
                                 groups: groups, lo: lo, hi: hi)
                }
            }
        }
        var peaks = [Float](repeating: 0, count: groups)
        for band in 0..<bands { for g in 0..<groups { peaks[g] = max(peaks[g], bandPeaks[band * groups + g]) } }
        guard peaks.contains(where: { $0 > 0 }) else { return nil }
        var paletteValues = [Double](repeating: 0, count: groups * 3)
        for k in 0..<groups {
            let color = OrbitalPalette.color(UInt8(k), single: single)
            paletteValues[k * 3] = color.r; paletteValues[k * 3 + 1] = color.g; paletteValues[k * 3 + 2] = color.b
        }
        let pixels = UnsafeMutablePointer<UInt8>.allocate(capacity: cellCount * 4)
        pixels.initialize(repeating: 0, count: cellCount * 4)
        paletteValues.withUnsafeBufferPointer { paletteBuffer in
            peaks.withUnsafeBufferPointer { peakBuffer in
                nonisolated(unsafe) let palette = paletteBuffer.baseAddress!
                nonisolated(unsafe) let peakIn = peakBuffer.baseAddress!
                DispatchQueue.concurrentPerform(iterations: bands) { band in
                    let lo = band * bandSize, hi = min(lo + bandSize, cellCount)
                    Self.shade(total: total, peaks: peakIn, palette: palette, pixels: pixels, groups: groups,
                               lo: lo, hi: hi)
                }
            }
        }
        let data = Data(bytes: pixels, count: cellCount * 4)
        pixels.deallocate()
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                       space: CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    /// Disegna (come "tende" di peso) i punti `start..<end` di una nuvola nell'accumulatore `acc` (celle × gruppi).
    /// Funzione a parte con ottimizzazione forzata: nelle build di debug il ciclo interno sarebbe molto lento.
    @_optimize(speed)
    private static func splat(xs: UnsafePointer<Double>, ys: UnsafePointer<Double>, zs: UnsafePointer<Double>,
                              radii: UnsafePointer<Double>, colors: UnsafePointer<UInt8>,
                              start: Int, end: Int, pointStride: Int,
                              cam: (px: Double, py: Double, pz: Double, fx: Double, fy: Double, fz: Double,
                                    rx: Double, ry: Double, rz: Double, ux: Double, uy: Double, uz: Double,
                                    focal: Double, near: Double),
                              viewRadius: Double, minSplat: Double, halfWidth: Double, halfHeight: Double,
                              cellSize: Double, width: Int, height: Int, groups: Int,
                              acc: UnsafeMutablePointer<Float>) {
        var n = start
        while n < end {
            defer { n += pointStride }
            let visible = visibility(radius: radii[n], viewRadius: viewRadius)
            guard visible > 0 else { continue }
            let vx = xs[n] - cam.px, vy = ys[n] - cam.py, vz = zs[n] - cam.pz
            let depth = vx * cam.fx + vy * cam.fy + vz * cam.fz
            guard depth > cam.near else { continue }
            // Nebbia: i punti lontani dalla camera contano meno, così si distingue ciò che sta vicino (profondità).
            let weight = visible * Float(exp(-1.5 * depth / viewRadius))
            let sx = halfWidth + cam.focal * (vx * cam.rx + vy * cam.ry + vz * cam.rz) / depth
            let sy = halfHeight - cam.focal * (vx * cam.ux + vy * cam.uy + vz * cam.uz) / depth
            // Un punto vicino alla camera appare più grande: il suo raggio in celle cresce e il peso si ripartisce.
            let pointSplat = max(0.3 * radii[n], minSplat)
            let radiusCells = min(max(Int((cam.focal * pointSplat / depth / cellSize).rounded(.up)), 1), 6)
            guard sx.isFinite, sy.isFinite else { continue }
            let cx = Int((sx / cellSize).rounded(.down)), cy = Int((sy / cellSize).rounded(.down))
            guard cx >= 0, cy >= 0, cx < width, cy < height else { continue }
            let group = min(Int(colors[n]), groups - 1)
            // Nucleo "a tenda" (più morbido di un quadrato uniforme), con pesi a somma 1.
            let norm = Float((radiusCells + 1) * (radiusCells + 1) * (radiusCells + 1) * (radiusCells + 1))
            let x0 = max(cx - radiusCells, 0), x1 = min(cx + radiusCells, width - 1)
            var yy = max(cy - radiusCells, 0)
            let y1 = min(cy + radiusCells, height - 1)
            while yy <= y1 {
                let wy = Float(radiusCells + 1 - abs(yy - cy)) * weight / norm
                var xx = x0
                while xx <= x1 {
                    acc[(yy * width + xx) * groups + group] += wy * Float(radiusCells + 1 - abs(xx - cx))
                    xx += 1
                }
                yy += 1
            }
        }
    }

    /// Somma gli accumulatori dei blocchi per le celle `lo..<hi` e aggiorna il massimo di ogni gruppo.
    @_optimize(speed)
    private static func combine(parts: UnsafePointer<UnsafeMutablePointer<Float>>, partCount: Int,
                                total: UnsafeMutablePointer<Float>, peaks: UnsafeMutablePointer<Float>,
                                groups: Int, lo: Int, hi: Int) {
        guard lo < hi else { return }
        var cell = lo
        while cell < hi {
            for g in 0..<groups {
                let i = cell * groups + g
                var sum: Float = 0
                for p in 0..<partCount { sum += parts[p][i] }
                total[i] = sum
                if sum > peaks[g] { peaks[g] = sum }
            }
            cell += 1
        }
    }

    /// Trasforma i pesi accumulati in colori (scala logaritmica, ogni gruppo sul proprio massimo) per le celle `lo..<hi`.
    @_optimize(speed)
    private static func shade(total: UnsafePointer<Float>, peaks: UnsafePointer<Float>, palette: UnsafePointer<Double>,
                              pixels: UnsafeMutablePointer<UInt8>, groups: Int, lo: Int, hi: Int) {
        let decades = 1.6
        var i = lo
        while i < hi {
            defer { i += 1 }
            var sumT = 0.0, r = 0.0, g = 0.0, b = 0.0, transparency = 1.0
            for k in 0..<groups {
                let value = total[i * groups + k]
                guard value > 0, peaks[k] > 0 else { continue }
                let t = (Double(log10f(value / peaks[k])) + decades) / decades
                guard t > 0 else { continue }
                let weight = min(t, 1)
                sumT += weight
                r += weight * palette[k * 3]; g += weight * palette[k * 3 + 1]; b += weight * palette[k * 3 + 2]
                transparency *= 1 - 0.55 * weight
            }
            guard sumT > 0 else { continue }
            let alpha = min(1 - transparency, 0.92)
            pixels[i * 4] = UInt8(r / sumT * alpha * 255)
            pixels[i * 4 + 1] = UInt8(g / sumT * alpha * 255)
            pixels[i * 4 + 2] = UInt8(b / sumT * alpha * 255)
            pixels[i * 4 + 3] = UInt8(alpha * 255)
        }
    }

    /// Lato (punti) di una cella dell'immagine della colorazione continua.
    static let continuousCell: CGFloat = 8

    /// Nuvola di punti in 3D: `project` converte un punto del mondo (metri) in coordinate schermo; `viewRadius` è la
    /// distanza (m) della camera dal nucleo: i punti più lontani dal nucleo non si disegnano.
    func drawCloud(in context: inout GraphicsContext, viewRadius: Double, project: (Vec3) -> CGPoint?) {
        let a0 = Self.bohrRadius
        var paths = [Path](repeating: Path(), count: 16)
        // Nella nuvola di punti se ne disegna uno ogni quattro: i punti sono tanti perché servono alla colorazione continua.
        for point in levels[level(forRadius: 1.15 * Self.cutoffFactor * viewRadius / a0)].lazy.enumerated().filter({ $0.offset % 4 == 0 }).map(\.element) {
            let world = point.position * a0
            guard world.length <= Self.cutoffFactor * viewRadius, let p = project(world) else { continue }
            paths[Int(min(point.color, 15))].addEllipse(in: CGRect(x: p.x - 1.7, y: p.y - 1.7, width: 3.4, height: 3.4))
        }
        let single = isSingle
        // Dagli strati esterni (più diffusi) a quelli interni, così i colori interni restano in primo piano.
        for (index, path) in paths.enumerated().reversed() where !path.isEmpty {
            context.fill(path, with: .color(OrbitalPalette.swiftUIColor(OrbitalPalette.color(UInt8(index), single: single)).opacity(0.85)))
        }
    }
}

// MARK: - Scena

extension FieldScene {
    /// Toglie gli orbitali dalla scena e annulla un eventuale calcolo in corso.
    func hideOrbitals() {
        orbitalRequest += 1
        orbitalsActive = false
        orbitalDisplay = nil
    }

    /// Mostra gli orbitali di un atomo (Z da 1 a 10) oppure un solo orbitale idrogenoide: nucleo al centro, vista
    /// adattata alla scala atomica. Sostituisce lo scenario del campo elettrico (si può annullare con ⌘Z).
    func setUpOrbitals(z: Int, selection: OrbitalSelection, synchronous: Bool = false) {
        if fieldKind != .electric { switchField(to: .electric) }
        removeAll()
        stopParticle()
        stopAtom()
        sources.append(FieldSource(position: .zero, strength: Double(z) * ReferenceTables.e))
        // La nuvola si calcola in un altro thread (può richiedere qualche istante per gli atomi pesanti): la scena
        // e la vista si preparano subito, la nuvola compare appena pronta. Richieste più vecchie si scartano.
        orbitalRequest += 1
        let request = orbitalRequest
        orbitalsActive = true
        let extent = OrbitalDisplay.extent(z: z, selection: selection)
        let outer = OrbitalDisplay.outerRadius(z: z, selection: selection)
        if synchronous { orbitalDisplay = OrbitalDisplay.make(z: z, selection: selection) } else {
        Task { @MainActor in
            let display = await Task.detached(priority: .userInitiated) {
                OrbitalDisplay.make(z: z, selection: selection)
            }.value
            if request == orbitalRequest { orbitalDisplay = display }
        }
        }
        projectionPlane = .xy
        observerOnPositiveSide = true
        probeHeight = 0
        viewCenter = .zero
        cameraTarget = .zero
        viewWidth = 2.6 * outer * OrbitalDisplay.bohrRadius
        // La camera parte a 0,8 volte il raggio massimo della nuvola: la parte densa riempie la vista e si può entrare
        // con lo zoom.
        cameraDistance = 2.6 * outer * OrbitalDisplay.bohrRadius
    }
}


/// Ultima immagine calcolata per gli orbitali e i parametri con cui è stata calcolata: finché la vista non cambia
/// (per esempio mentre scorre il flusso o si muove la sonda) si ridisegna la stessa immagine senza ricalcolarla.
final class OrbitalImageCache {
    private var key: AnyHashable?
    private var image: CGImage?

    func image(for key: AnyHashable, compute: () -> CGImage?) -> CGImage? {
        if self.key != key {
            image = compute()
            self.key = key
        }
        return image
    }
}


/// Calcola in background l'immagine definitiva della colorazione continua: si avvia dopo una breve attesa senza
/// nuove richieste (durante lo zoom o la rotazione) e scarta i risultati superati dal movimento successivo.
final class OrbitalFineRenderer {
    private var readyKey: AnyHashable?
    private var readyImage: CGImage?
    private var pendingKey: AnyHashable?

    func image(for key: AnyHashable) -> CGImage? { readyKey == key ? readyImage : nil }

    func request(key: AnyHashable, compute: @escaping @Sendable () -> CGImage?, completion: @escaping () -> Void) {
        guard pendingKey != key else { return }
        pendingKey = key
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(120))
            guard let self, self.pendingKey == key else { return }
            let image = await Task.detached(priority: .userInitiated) { compute() }.value
            guard self.pendingKey == key else { return }
            self.readyKey = key
            self.readyImage = image
            completion()
        }
    }
}
