//
//  SimulationPresets.swift
//  FieldDesigner
//
//  Simulazioni predefinite: atomi idrogenoidi (modello di Bohr), diffusione di Rutherford, orbite e lanci
//  nel campo gravitazionale. Ognuna prepara la scena e la particella di prova, pronta per Avvia.
//

import Foundation

/// Una simulazione predefinita.
struct SimulationPreset: Identifiable {
    let id: String
    let title: String
    let kind: FieldKind
    /// Descrizione e valori principali, mostrati nella barra laterale.
    let summary: String
    /// Scena da preparare con un corpo mobile (orbite, lanci, Rutherford)...
    var setup: ScenarioSetup?
    /// ...oppure atomo con più elettroni (protoni, elettroni).
    var atom: (z: Int, electrons: Int)?

    /// Prepara la simulazione nella scena.
    func prepare(in scene: FieldScene, run: Bool) {
        if let atom {
            scene.setUpAtom(z: atom.z, electrons: atom.electrons, run: run)
        } else if let setup {
            scene.setUp(setup, run: run)
        }
    }

    static func presets(for kind: FieldKind) -> [SimulationPreset] {
        kind == .electric ? electric : gravitational
    }

    // MARK: - Costanti

    private static let e = ReferenceTables.e
    private static let electronMass = 9.1093837015e-31
    private static let alphaMass = 6.6446573357e-27
    private static let bohrRadius = 5.29177210903e-11
    /// Velocità dell'elettrone nella prima orbita di Bohr dell'idrogeno.
    private static let bohrSpeed = 2.18769126e6
    private static let rydberg = 13.605693123
    private static let earth = (mass: 5.9722e24, radius: 6.371e6)
    private static let sun = (mass: 1.98847e30, radius: 6.957e8)
    private static let bigG = 6.6743e-11

    private static func number(_ value: Double) -> String { SmartNumberFormat().format(value) }

    // MARK: - Campo elettrico

    /// Atomo idrogenoide di numero atomico `z`, con l'elettrone nel livello `n`: orbita circolare di Bohr.
    private static func hydrogenic(id: String, title: String, z: Double, n: Double, nucleus: String) -> SimulationPreset {
        let radius = n * n * bohrRadius / z
        let speed = z * bohrSpeed / n
        let period = 2 * Double.pi * radius / speed
        let energy = -rydberg * z * z / (n * n)
        let summary = "Modello di Bohr: un elettrone su un'orbita circolare attorno a \(nucleus) (carica +\(Int(z)) e). "
            + "Livello n = \(Int(n)): raggio \(number(radius)) m, velocità \(number(speed)) m/s, periodo \(number(period)) s, "
            + "energia \(number(energy)) eV. È il modello classico: non c'è meccanica quantistica né radiazione."
        return SimulationPreset(id: id, title: title, kind: .electric, summary: summary,
                                setup: ScenarioSetup(kind: .electric, centralStrength: z * e, centralRadius: 0,
                                                     orbiterMass: electronMass, orbiterCharge: -e,
                                                     position: Vec3(x: radius, y: 0, z: 0),
                                                     velocity: Vec3(x: 0, y: speed, z: 0), viewWidth: 3 * radius))
    }

    /// Particella alfa da 5 MeV su un nucleo d'oro fermo (Z = 79), con parametro d'urto `impact`.
    private static func rutherford(id: String, title: String, impact: Double) -> SimulationPreset {
        let charge = 2 * e
        let gold = 79 * e
        let energy = 5e6 * e
        let speed = (2 * energy / alphaMass).squareRoot()
        // Distanza di minimo avvicinamento del moto kepleriano repulsivo: r = d/2 (1 + √(1 + (2b/d)²)), d = k Q q / E.
        let k = abs(ElectricFieldModel(kind: .electric).constant)
        let d = k * charge * gold / energy
        let closest = d / 2 * (1 + (1 + (2 * impact / d) * (2 * impact / d)).squareRoot())
        let deflection = 2 * atan(d / (2 * impact)) * 180 / Double.pi
        let summary = "Esperimento di Rutherford: una particella alfa da 5 MeV (velocità \(number(speed)) m/s) "
            + "passa vicino a un nucleo d'oro fermo, con parametro d'urto \(number(impact)) m. "
            + "La repulsione la devia di circa \(Int(deflection.rounded())) gradi; si avvicina al nucleo fino a \(number(closest)) m. "
            + "Il nucleo è tenuto fermo: il rinculo (circa 2% in massa) non è simulato."
        return SimulationPreset(id: id, title: title, kind: .electric, summary: summary,
                                setup: ScenarioSetup(kind: .electric, centralStrength: gold, centralRadius: 0,
                                                     orbiterMass: alphaMass, orbiterCharge: charge,
                                                     position: Vec3(x: -6e-13, y: impact, z: 0),
                                                     velocity: Vec3(x: speed, y: 0, z: 0), viewWidth: 1.5e-12))
    }

    /// Atomo o ione con `z` protoni ed `n` elettroni, modello classico con vincoli di Heisenberg e di Pauli.
    private static func atomPreset(id: String, title: String, z: Int, electrons n: Int) -> SimulationPreset {
        let initial = AtomModel.initialElectrons(z: z, count: n)
        let energy = AtomState.totalEnergy(z: z, initial) * AtomState.hartreeInEV
        let shells = AtomModel.shells(electrons: n).map(String.init).joined(separator: " + ")
        var summary = "Nucleo di carica +\(z) e e \(n) elettroni che interagiscono fra loro (disposti su gusci: \(shells)), "
            + "in un piano. Modello classico con vincoli di Heisenberg e di Pauli: gli elettroni di spin opposto "
            + "hanno colori diversi. Energia iniziale \(number(energy)) eV"
        if let real = AtomModel.realEnergy(z: z, electrons: n) {
            summary += " (valore reale \(number(-real * AtomState.hartreeInEV)) eV)"
        }
        summary += ". Il nucleo è tenuto fermo."
        return SimulationPreset(id: id, title: title, kind: .electric, summary: summary, setup: nil,
                                atom: (z: z, electrons: n))
    }

    static let electric: [SimulationPreset] = [
        atomPreset(id: "atomHe", title: "Atomo di elio (2 elettroni)", z: 2, electrons: 2),
        atomPreset(id: "atomLi", title: "Atomo di litio (3 elettroni)", z: 3, electrons: 3),
        atomPreset(id: "ionLi", title: "Ione litio Li+ (2 elettroni)", z: 3, electrons: 2),
        hydrogenic(id: "h1", title: "Idrogeno, stato fondamentale (n = 1)", z: 1, n: 1, nucleus: "un protone"),
        hydrogenic(id: "h2", title: "Idrogeno, primo livello eccitato (n = 2)", z: 1, n: 2, nucleus: "un protone"),
        hydrogenic(id: "h3", title: "Idrogeno, n = 3", z: 1, n: 3, nucleus: "un protone"),
        hydrogenic(id: "he1", title: "Ione elio He+ (n = 1)", z: 2, n: 1, nucleus: "un nucleo di elio"),
        hydrogenic(id: "he2", title: "Ione elio He+ (n = 2)", z: 2, n: 2, nucleus: "un nucleo di elio"),
        hydrogenic(id: "li1", title: "Ione litio Li2+ (n = 1)", z: 3, n: 1, nucleus: "un nucleo di litio"),
        rutherford(id: "ru1", title: "Rutherford: deviazione moderata", impact: 1e-13),
        rutherford(id: "ru2", title: "Rutherford: deviazione forte", impact: 1e-14),
        rutherford(id: "ru3", title: "Rutherford: urto quasi frontale", impact: 1e-15),
    ]

    // MARK: - Campo gravitazionale

    /// Orbita circolare di un corpo di massa `mass` a distanza `radius` dal centro del corpo `center`.
    private static func circular(id: String, title: String, center: (mass: Double, radius: Double), mass: Double,
                                 radius: Double, note: String) -> SimulationPreset {
        let mu = bigG * center.mass
        let speed = (mu / radius).squareRoot()
        let period = 2 * Double.pi * radius / speed
        let summary = "\(note) Orbita circolare di raggio \(number(radius)) m: velocità \(number(speed)) m/s, "
            + "periodo \(durationText(period)). Il corpo centrale è tenuto fermo."
        return SimulationPreset(id: id, title: title, kind: .gravitational, summary: summary,
                                setup: ScenarioSetup(kind: .gravitational, centralStrength: center.mass,
                                                     centralRadius: center.radius, orbiterMass: mass, orbiterCharge: 0,
                                                     position: Vec3(x: radius, y: 0, z: 0),
                                                     velocity: Vec3(x: 0, y: speed, z: 0), viewWidth: 3 * radius))
    }

    /// Lancio radiale dalla superficie della Terra con velocità `speed`.
    private static func verticalLaunch(id: String, title: String, speed: Double, note: String) -> SimulationPreset {
        let mu = bigG * earth.mass
        let escape = (2 * mu / earth.radius).squareRoot()
        let summary = "\(note) Velocità di fuga dalla superficie: \(number(escape)) m/s; lancio a \(number(speed)) m/s."
        return SimulationPreset(id: id, title: title, kind: .gravitational, summary: summary,
                                setup: ScenarioSetup(kind: .gravitational, centralStrength: earth.mass,
                                                     centralRadius: earth.radius, orbiterMass: 1000, orbiterCharge: 0,
                                                     position: Vec3(x: earth.radius, y: 0, z: 0),
                                                     velocity: Vec3(x: speed, y: 0, z: 0),
                                                     viewWidth: 10 * earth.radius,
                                                     viewCenter: Vec3(x: 2 * earth.radius, y: 0, z: 0)))
    }

    /// Terra attorno al Sole: orbita ellittica con eccentricità 0,0167, partendo dal perielio (inizio gennaio).
    private static let earthSun: SimulationPreset = {
        let perihelion = 1.4709e11, eccentricity = 0.0167
        let mu = bigG * sun.mass
        let speed = (mu * (1 + eccentricity) / perihelion).squareRoot()
        let aphelion = perihelion * (1 + eccentricity) / (1 - eccentricity)
        let semiMajor = (perihelion + aphelion) / 2
        let period = 2 * Double.pi * (semiMajor * semiMajor * semiMajor / mu).squareRoot()
        let summary = "La Terra attorno al Sole (tenuto fermo), dal perielio: distanza \(number(perihelion)) m, "
            + "velocità \(number(speed)) m/s, eccentricità \(number(eccentricity)): l'orbita è quasi circolare ma "
            + "un po' ellittica. Afelio a \(number(aphelion)) m, periodo \(number(period / 86400)) giorni."
        return SimulationPreset(id: "earthSun", title: "Terra attorno al Sole", kind: .gravitational,
                                summary: summary,
                                setup: ScenarioSetup(kind: .gravitational, centralStrength: sun.mass,
                                                     centralRadius: sun.radius, orbiterMass: earth.mass, orbiterCharge: 0,
                                                     position: Vec3(x: perihelion, y: 0, z: 0),
                                                     velocity: Vec3(x: 0, y: speed, z: 0), viewWidth: 4.5e11))
    }()

    /// Fionda gravitazionale: volo ravvicinato di Giove, descritto nel sistema di riferimento del pianeta, dove
    /// Giove è fermo e la sonda cambia solo direzione (non velocità). Nel sistema del Sole, il moto di Giove si somma
    /// e la sonda esce con una velocità diversa.
    private static let slingshot: SimulationPreset = {
        let mass = 1.8982e27, radius = 6.9911e7
        let mu = bigG * mass
        let vInf = 1e4                    // velocità all'infinito rispetto a Giove
        let periapsis = 5 * radius
        let planetSpeed = 1.307e4         // velocità orbitale di Giove attorno al Sole
        let eccentricity = 1 + periapsis * vInf * vInf / mu
        let impact = periapsis * (1 + 2 * mu / (periapsis * vInf * vInf)).squareRoot()
        let deflection = 2 * asin(1 / eccentricity)
        // Sistema del Sole: Giove si muove lungo −y; la sonda arriva lungo +x e viene deviata verso −y.
        let inSun = (x: vInf, y: -planetSpeed)
        let outSun = (x: vInf * cos(deflection), y: -vInf * sin(deflection) - planetSpeed)
        let speedIn = hypot(inSun.x, inSun.y), speedOut = hypot(outSun.x, outSun.y)
        let startX = -3e9
        let startSpeed = (vInf * vInf + 2 * mu / hypot(startX, impact)).squareRoot()
        let summary = "Sonda che passa vicino a Giove (massa \(number(mass)) kg), a \(number(periapsis)) m dal centro. "
            + "Si vede nel sistema di riferimento di Giove, tenuto fermo: qui la velocità all'infinito (\(number(vInf)) m/s) "
            + "non cambia, ma la traiettoria si piega di \(number(deflection * 180 / Double.pi))°. "
            + "Aggiungendo il moto di Giove attorno al Sole (\(number(planetSpeed)) m/s) la velocità rispetto al Sole "
            + "passa da \(number(speedIn)) a \(number(speedOut)) m/s: è la fionda gravitazionale. "
            + "La velocità mostrata nella simulazione è quella rispetto a Giove."
        return SimulationPreset(id: "slingshot", title: "Fionda gravitazionale (Giove)", kind: .gravitational,
                                summary: summary,
                                setup: ScenarioSetup(kind: .gravitational, centralStrength: mass, centralRadius: radius,
                                                     orbiterMass: 721, orbiterCharge: 0,
                                                     position: Vec3(x: startX, y: impact, z: 0),
                                                     velocity: Vec3(x: startSpeed, y: 0, z: 0), viewWidth: 6e9))
    }()

    /// Cometa di Halley: orbita ellittica attorno al Sole, partendo dal perielio.
    private static let halley: SimulationPreset = {
        let perihelion = 8.766e10, eccentricity = 0.967
        let mu = bigG * sun.mass
        let speed = (mu * (1 + eccentricity) / perihelion).squareRoot()
        let aphelion = perihelion * (1 + eccentricity) / (1 - eccentricity)
        let semiMajor = (perihelion + aphelion) / 2
        let period = 2 * Double.pi * (semiMajor * semiMajor * semiMajor / mu).squareRoot()
        let summary = "Cometa di Halley attorno al Sole (tenuto fermo), dal perielio: distanza \(number(perihelion)) m, "
            + "velocità \(number(speed)) m/s, eccentricità \(number(eccentricity)). Afelio a \(number(aphelion)) m, "
            + "periodo \(number(period / 3.15576e7)) anni. Le linee di campo sono quelle del Sole, che qui è troppo piccolo per essere visto."
        return SimulationPreset(id: "halley", title: "Cometa di Halley (orbita ellittica)", kind: .gravitational,
                                summary: summary,
                                setup: ScenarioSetup(kind: .gravitational, centralStrength: sun.mass,
                                                     centralRadius: sun.radius, orbiterMass: 2.2e14, orbiterCharge: 0,
                                                     position: Vec3(x: perihelion, y: 0, z: 0),
                                                     velocity: Vec3(x: 0, y: speed, z: 0), viewWidth: 8e12,
                                                     viewCenter: Vec3(x: -2.5e12, y: 0, z: 0), timeScale: 2.5e7))
    }()

    static let gravitational: [SimulationPreset] = [
        circular(id: "iss", title: "Satellite a 400 km dalla Terra", center: earth, mass: 1000,
                 radius: earth.radius + 4e5, note: "Un satellite di 1000 kg a 400 km di quota, come la ISS."),
        circular(id: "geo", title: "Satellite geostazionario", center: earth, mass: 2000, radius: 4.2164e7,
                 note: "Il periodo è il giorno siderale: il satellite resta sopra lo stesso punto della Terra."),
        circular(id: "moon", title: "Luna attorno alla Terra", center: earth, mass: 7.342e22, radius: 3.844e8,
                 note: "Approssimazione circolare; la Terra è tenuta ferma."),
        earthSun,
        halley,
        slingshot,
        verticalLaunch(id: "up10", title: "Lancio verticale a 10 km/s (ricade)", speed: 1e4,
                       note: "Sotto la velocità di fuga: la massa sale, si ferma e ricade, fermandosi sulla superficie."),
        verticalLaunch(id: "up11", title: "Lancio verticale a 11,2 km/s (fuga)", speed: 1.12e4,
                       note: "Appena sopra la velocità di fuga: la massa si allontana per sempre."),
    ]
}
