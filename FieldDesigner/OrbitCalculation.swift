//
//  OrbitCalculation.swift
//  FieldDesigner
//
//  Calcolo dell'orbita circolare di una massa attorno a un corpo (campo gravitazionale) o di una carica attorno a
//  una carica di segno opposto (campo elettrico), e preparazione della simulazione corrispondente.
//

import Foundation

/// Dati e risultati del calcolo di un'orbita circolare. Tutte le grandezze sono in unità SI.
struct OrbitCalculation: Equatable {
    /// Quale grandezza si conosce: il calcolo ricava le altre.
    enum Given: String, CaseIterable, Identifiable {
        case altitude, radius, period

        var id: Self { self }

        var title: String {
            switch self {
            case .altitude: "Quota sul suolo"
            case .radius: "Raggio dell'orbita"
            case .period: "Periodo"
            }
        }

        var unit: String { self == .period ? "s" : "m" }
    }

    /// Perché il calcolo non è possibile.
    enum Problem: Error, Equatable {
        case missingData
        case repulsive
        case insideBody(radius: Double)
        case insufficient
        case inconsistent

        var message: String {
            switch self {
            case .missingData: "Inserisci valori positivi e diversi da zero."
            case .repulsive: "Le due cariche hanno lo stesso segno: si respingono e non esiste un'orbita."
            case .insufficient:
                "Dati insufficienti: lascia vuota una sola grandezza da calcolare e compila le altre (servono il corpo centrale e almeno uno fra raggio, quota, velocità e periodo; oppure due fra raggio, velocità e periodo)."
            case .inconsistent:
                "I dati non sono coerenti fra loro (scarto oltre il 2%): svuota la grandezza che vuoi calcolare."
            case .insideBody(let radius):
                "L'orbita sarebbe dentro il corpo centrale, che ha raggio \(SmartNumberFormat().format(radius)) m."
            }
        }
    }

    /// Risultati del calcolo.
    struct Outcome {
        /// Raggio dell'orbita, dal centro del corpo centrale.
        var radius: Double
        /// Quota sul suolo (raggio dell'orbita meno il raggio del corpo centrale).
        var altitude: Double
        var speed: Double
        var period: Double
        var angularSpeed: Double
        /// Velocità con cui si lascerebbe l'orbita per andare all'infinito (velocità di fuga da quel raggio).
        var escapeSpeed: Double
        /// Accelerazione centripeta v²/r (l'intensità del campo a quel raggio, per la gravità).
        var acceleration: Double
        /// Forza centripeta m·v²/r.
        var force: Double
        var kineticEnergy: Double
        /// Energia totale (negativa: il sistema è legato).
        var totalEnergy: Double
    }

    var kind: FieldKind
    /// Massa (kg) o carica (C) del corpo centrale.
    var centralStrength: Double
    /// Raggio del corpo centrale (m); serve per la quota sul suolo e per disegnarlo (0 = puntiforme).
    var centralRadius: Double
    /// Massa (kg) del corpo che orbita.
    var orbiterMass: Double
    /// Carica (C) del corpo che orbita (solo campo elettrico).
    var orbiterCharge: Double
    var given: Given
    /// Valore della grandezza data, in m oppure in s.
    var value: Double

    /// Valori iniziali: un satellite di 1000 kg a 400 km dalla Terra; un elettrone attorno a un protone al raggio di Bohr.
    static func standard(for kind: FieldKind) -> OrbitCalculation {
        switch kind {
        case .gravitational:
            return OrbitCalculation(kind: kind, centralStrength: 5.9722e24, centralRadius: 6.371e6, orbiterMass: 1000,
                                    orbiterCharge: 0, given: .altitude, value: 4e5)
        case .electric:
            return OrbitCalculation(kind: kind, centralStrength: ReferenceTables.e, centralRadius: 0,
                                    orbiterMass: 9.1093837015e-31, orbiterCharge: -ReferenceTables.e,
                                    given: .radius, value: 5.29177210903e-11)
        }
    }

    /// Le grandezze tra cui scegliere quella data: nel campo elettrico non c'è un suolo.
    var availableGivens: [Given] {
        kind == .electric ? [.radius, .period] : Given.allCases
    }

    /// Accelerazione centripeta per unità di raggio: μ = v² r. Vale G·M (gravità) oppure k·|Q q|/m (elettrico).
    private var mu: Double? {
        let constant = abs(ElectricFieldModel(kind: kind).constant)
        switch kind {
        case .gravitational:
            return constant * centralStrength
        case .electric:
            return constant * abs(centralStrength * orbiterCharge) / orbiterMass
        }
    }

    func solve() -> Result<Outcome, Problem> {
        guard centralStrength != 0, orbiterMass > 0, value > 0, centralRadius >= 0,
              kind == .gravitational ? centralStrength > 0 : orbiterCharge != 0,
              let mu, mu.isFinite, mu > 0 else { return .failure(.missingData) }
        if kind == .electric, centralStrength * orbiterCharge > 0 { return .failure(.repulsive) }

        let given = availableGivens.contains(self.given) ? self.given : .radius
        let radius: Double
        switch given {
        case .altitude: radius = centralRadius + value
        case .radius: radius = value
        case .period: radius = cbrt(mu * value * value / (4 * Double.pi * Double.pi))
        }
        if radius < centralRadius || radius <= 0 { return .failure(.insideBody(radius: centralRadius)) }

        let speed = (mu / radius).squareRoot()
        let period = 2 * Double.pi * (radius * radius * radius / mu).squareRoot()
        let kinetic = 0.5 * orbiterMass * speed * speed
        return .success(Outcome(radius: radius, altitude: radius - centralRadius, speed: speed, period: period,
                                angularSpeed: speed / radius, escapeSpeed: (2 * mu / radius).squareRoot(),
                                acceleration: speed * speed / radius, force: orbiterMass * speed * speed / radius,
                                kineticEnergy: kinetic, totalEnergy: -kinetic))
    }
}

/// Dati dell'orbita circolare, tutti facoltativi: si compilano quelli noti e si lasciano vuoti quelli da calcolare.
struct OrbitInputs: Equatable {
    /// Massa (kg) o carica (C) del corpo centrale.
    var strength: Double?
    var radius: Double?
    /// Quota sul suolo (solo gravità).
    var altitude: Double?
    var speed: Double?
    var period: Double?

    static func standard(for kind: FieldKind) -> OrbitInputs {
        let base = OrbitCalculation.standard(for: kind)
        return kind == .gravitational
            ? OrbitInputs(strength: base.centralStrength, altitude: base.value)
            : OrbitInputs(strength: base.centralStrength, radius: base.value)
    }

    /// Completa i dati mancanti con le leggi dell'orbita circolare (v² r = μ, T = 2π r / v) e restituisce il calcolo
    /// completo più i nomi delle grandezze ricavate. `base` fornisce kind, raggio del corpo centrale e corpo orbitante.
    func resolve(_ base: OrbitCalculation) -> Result<(calculation: OrbitCalculation, computed: [String]), OrbitCalculation.Problem> {
        let kind = base.kind
        let constant = abs(ElectricFieldModel(kind: kind).constant)
        let factor = kind == .gravitational ? constant : constant * abs(base.orbiterCharge) / base.orbiterMass
        guard factor.isFinite, factor > 0, base.orbiterMass > 0, base.centralRadius >= 0 else { return .failure(.missingData) }
        let given = [strength.map(abs), radius, altitude, speed, period].compactMap { $0 }
        guard given.allSatisfy({ $0 > 0 && $0.isFinite }) else { return .failure(.missingData) }
        if kind == .electric, let strength, strength * base.orbiterCharge > 0 { return .failure(.repulsive) }

        var mu = strength.map { abs($0) * factor }
        var r = radius ?? altitude.map { base.centralRadius + $0 }
        var v = speed, t = period
        let twoPi = 2 * Double.pi
        for _ in 0..<4 {
            if r == nil, let mu, let v { r = mu / (v * v) }
            if r == nil, let mu, let t { r = cbrt(mu * t * t / (twoPi * twoPi)) }
            if r == nil, let v, let t { r = v * t / twoPi }
            if v == nil, let mu, let r { v = (mu / r).squareRoot() }
            if v == nil, let r, let t { v = twoPi * r / t }
            if t == nil, let r, let v { t = twoPi * r / v }
            if mu == nil, let r, let v { mu = v * v * r }
        }
        guard let mu, let r, let v, let t else { return .failure(.insufficient) }

        func close(_ a: Double, _ b: Double) -> Bool { abs(a - b) <= 0.02 * max(abs(a), abs(b)) }
        guard close(v * v * r, mu), close(t * v, twoPi * r) else { return .failure(.inconsistent) }
        if let radius, let altitude, !close(radius, base.centralRadius + altitude) { return .failure(.inconsistent) }

        var calculation = base
        let magnitude = mu / factor
        calculation.centralStrength = strength
            ?? (kind == .gravitational ? magnitude : (base.orbiterCharge > 0 ? -magnitude : magnitude))
        calculation.given = .radius
        calculation.value = r
        var computed: [String] = []
        if strength == nil { computed.append(kind == .gravitational ? "massa del corpo centrale" : "carica centrale") }
        if radius == nil { computed.append("raggio") }
        if altitude == nil, kind == .gravitational { computed.append("quota") }
        if speed == nil { computed.append("velocità") }
        if period == nil { computed.append("periodo") }
        return .success((calculation, computed))
    }
}

/// Un intervallo di tempo in forma leggibile: "1 h 32 min 34 s", "5,5 giorni" ...
func durationText(_ seconds: Double) -> String {
    guard seconds.isFinite, seconds >= 0 else { return "-" }
    if seconds < 60 { return "\(SmartNumberFormat().format(seconds)) s" }
    if seconds >= 2 * 86400 { return "\(SmartNumberFormat().format(seconds / 86400)) giorni" }
    let total = Int(seconds.rounded())
    let hours = total / 3600, minutes = total % 3600 / 60, rest = total % 60
    return hours > 0 ? "\(hours) h \(minutes) min \(rest) s" : "\(minutes) min \(rest) s"
}

// MARK: - Preparazione della simulazione

/// Descrizione completa di una simulazione da preparare: corpo centrale fisso e corpo mobile con posizione e velocità
/// iniziali, nel piano xy. Usata dal calcolo dell'orbita e dalle simulazioni predefinite.
struct ScenarioSetup {
    var kind: FieldKind
    /// Massa (kg) o carica (C) del corpo centrale, posto nell'origine.
    var centralStrength: Double
    /// Raggio del corpo centrale (m): se maggiore di zero e nel campo gravitazionale è una sfera piena, altrimenti
    /// una sorgente puntiforme.
    var centralRadius: Double
    var orbiterMass: Double
    var orbiterCharge: Double
    var position: Vec3
    var velocity: Vec3
    /// Larghezza (m) della porzione di piano da mostrare, e suo centro.
    var viewWidth: Double
    var viewCenter = Vec3.zero
    /// Secondi simulati per secondo reale, se si vuole un valore diverso da quello automatico.
    var timeScale: Double?
}

extension FieldScene {
    /// Prepara la scena per l'orbita calcolata: corpo centrale al centro e corpo che orbita alla distanza giusta, con
    /// la velocità tangente (antioraria, nel piano xy) calcolata. Vedi `setUp(_:run:)`.
    func setUpOrbit(_ calculation: OrbitCalculation, run: Bool) {
        guard case .success(let outcome) = calculation.solve() else { return }
        setUp(ScenarioSetup(kind: calculation.kind, centralStrength: calculation.centralStrength,
                            centralRadius: calculation.centralRadius, orbiterMass: calculation.orbiterMass,
                            orbiterCharge: calculation.orbiterCharge,
                            position: Vec3(x: outcome.radius, y: 0, z: 0),
                            velocity: Vec3(x: 0, y: outcome.speed, z: 0), viewWidth: 3 * outcome.radius),
              run: run)
    }

    /// Sostituisce lo scenario del campo (si può annullare con ⌘Z) con quello descritto, adatta la vista e mette il
    /// corpo mobile nella posizione iniziale, con la sua velocità, senza attrito e con inerzia. Con `run` la
    /// simulazione parte subito; altrimenti la particella resta pronta e si avvia con Avvia.
    func setUp(_ setup: ScenarioSetup, run: Bool) {
        if fieldKind != setup.kind { switchField(to: setup.kind) }
        removeAll()
        stopParticle()
        stopAtom()

        // Il corpo centrale: sfera piena a densità uniforme se ha dimensioni, altrimenti sorgente puntiforme.
        if setup.kind == .gravitational, setup.centralRadius > 0 {
            let radius = setup.centralRadius
            let density = setup.centralStrength / (4.0 / 3.0 * Double.pi * radius * radius * radius)
            volumeCharges.append(VolumeCharge(shape: .ball, center: .zero, radius: radius, density: density))
        } else {
            sources.append(FieldSource(position: .zero, strength: setup.centralStrength))
        }

        // Vista: piano xy visto da +z.
        projectionPlane = .xy
        observerOnPositiveSide = true
        probeHeight = 0
        viewCenter = setup.viewCenter
        cameraTarget = setup.viewCenter
        viewWidth = setup.viewWidth
        cameraDistance = setup.viewWidth * 5 / 3

        particleMass = setup.orbiterMass
        if setup.kind == .electric { particleCharge = setup.orbiterCharge }
        particleDamping = 0
        particleFollowsLines = false
        particleTimeScaleOverride = setup.timeScale
        launchVelocity = setup.velocity
        placeParticle(at: setup.position)
        if run { startParticle() }
    }
}
