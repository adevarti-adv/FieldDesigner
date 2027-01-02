//
//  AtomSimulation.swift
//  FieldDesigner
//
//  Simulazione classica di un atomo completo: il nucleo (carica +Z) è fermo nell'origine e gli N elettroni si
//  muovono nel piano xy attratti dal nucleo e respinti fra loro. Il calcolo è in unità atomiche (lunghezze in raggi
//  di Bohr, tempi in unità atomiche, energie in hartree); la scena lavora in unità SI.
//

import Foundation

/// Stato di una simulazione atomica.
struct AtomState {
    enum Status { case ready, running, paused }

    struct Electron {
        /// Posizione e quantità di moto (canonica) in unità atomiche.
        var position: Vec3
        var momentum: Vec3
        /// Spin: gli elettroni con lo stesso spin si respingono per il principio di Pauli.
        var spin: Int
        /// Posizioni passate, in unità atomiche.
        var trail: [Vec3]
    }

    var z: Int
    var electrons: [Electron]
    /// Stato iniziale, per il reset.
    var initial: [Electron]
    /// Tempo simulato in unità atomiche e unità atomiche per secondo reale.
    var time = 0.0
    var timeScale: Double
    var status = Status.ready
    /// Energia totale all'avvio (hartree), per mostrare quanto si conserva.
    var initialEnergy = 0.0
    /// Energia totale (hartree) ora.
    var energy = 0.0

    static let bohrRadius = 5.29177210903e-11
    static let atomicTime = 2.4188843265857e-17
    static let hartreeInEV = 27.211386245988

    /// Energia totale (hartree): cinetica, attrazione del nucleo, repulsione fra gli elettroni e termini di
    /// Heisenberg e di Pauli.
    static func totalEnergy(z: Int, _ electrons: [Electron]) -> Double {
        var energy = 0.0
        for (i, a) in electrons.enumerated() {
            energy += 0.5 * a.momentum.lengthSquared - Double(z) / a.position.length
                + AtomModel.constraint(AtomModel.heisenberg, r: a.position.length, p: a.momentum.length).value
            for b in electrons[(i + 1)...] {
                let d = (a.position - b.position).length
                energy += 1 / d
                if a.spin == b.spin {
                    energy += AtomModel.constraint(AtomModel.pauli, r: d, p: (a.momentum - b.momentum).length / 2).value
                }
            }
        }
        return energy
    }
}

/// Modello a gusci dell'atomo: costruzione dello stato iniziale e passo di integrazione.
///
/// Un atomo classico puro non sta in piedi: gli elettroni cadono sul nucleo e gli anelli si disfano. Si usa il modello
/// di Kirschbaum e Wilets: a ogni elettrone si aggiunge un potenziale di Heisenberg V(r, p), che impedisce di
/// avere insieme r e p troppo piccoli, e fra elettroni con lo stesso spin un potenziale di Pauli.
/// V(r, p) = ξ² / (4 α μ r²) · exp{α [1 − (r p / ξ)⁴]}.
enum AtomModel {
    struct Constraint {
        var xi: Double
        var alpha: Double
        var mu: Double
    }

    /// Vincolo di Heisenberg fra un elettrone e il nucleo. Con α = 5 e ξ² = 1 / (1 + 1/(2α)) l'idrogeno ha il minimo
    /// di energia a r = 1 e E = −0,5 hartree.
    static let heisenberg = Constraint(xi: (1 / 1.1).squareRoot(), alpha: 5, mu: 1)
    /// Vincolo di Pauli fra due elettroni con lo stesso spin (massa ridotta 1/2).
    static let pauli = Constraint(xi: 2.767, alpha: 2.767, mu: 0.5)

    /// Valore e derivate (rispetto a r e a p) del potenziale di vincolo.
    static func constraint(_ c: Constraint, r: Double, p: Double) -> (value: Double, dr: Double, dp: Double) {
        let x = pow(r * p / c.xi, 4)
        let value = c.xi * c.xi / (4 * c.alpha * c.mu * r * r) * exp(c.alpha * (1 - x))
        return (value, value * (-2 / r - 4 * c.alpha * x / r), p > 1e-12 ? value * (-4 * c.alpha * x / p) : 0)
    }

    /// Energia totale reale dello stato fondamentale (hartree, non relativistica) di un atomo o ione con `z` protoni
    /// ed `n` elettroni; nil se non è tabulata.
    static func realEnergy(z: Int, electrons n: Int) -> Double? {
        switch (z, n) {
        case (1, 1): 0.5
        case (2, 2): 2.903724
        case (3, 3): 7.478060
        case (2, 1): 2.0
        case (3, 2): 7.279913
        case (3, 1): 4.5
        default: nil
        }
    }

    /// Elettroni per guscio: 2, poi 8 (fino a Z = 10).
    static func shells(electrons count: Int) -> [Int] {
        var left = count
        var result: [Int] = []
        for capacity in [2, 8] where left > 0 {
            result.append(min(capacity, left))
            left -= result.last!
        }
        return result
    }

    /// Fattore di repulsione mutua di N elettroni equispaziati su un anello: ¼ Σ 1 / sin(π j / N).
    private static func ringRepulsion(_ n: Int) -> Double {
        guard n > 1 else { return 0 }
        return 0.25 * (1..<n).reduce(0.0) { $0 + 1 / sin(Double.pi * Double($1) / Double(n)) }
    }

    /// Raggio e velocità (unità atomiche) dell'anello del guscio `shell` (0 = n 1) con `count` elettroni, quando i
    /// gusci interni schermano `inner` cariche. Orbita circolare con momento angolare n: (Zeff − f) R = n².
    static func ring(z: Int, shell: Int, count: Int, inner: Int) -> (radius: Double, speed: Double) {
        let n = Double(shell + 1)
        let effective = Double(z - inner) - ringRepulsion(count)
        let radius = n * n / max(effective, 0.05)
        return (radius, n / radius)
    }

    /// Stato iniziale: anelli di elettroni equispaziati, ciascuno sul proprio guscio, in moto antiorario.
    static func initialElectrons(z: Int, count: Int) -> [AtomState.Electron] {
        var electrons: [AtomState.Electron] = []
        var inner = 0
        for (shell, members) in shells(electrons: count).enumerated() {
            let (radius, speed) = ring(z: z, shell: shell, count: members, inner: inner)
            // Ogni anello è ruotato di mezzo passo rispetto al precedente.
            let phase = Double(shell) * Double.pi / Double(max(members, 1))
            for index in 0..<members {
                let angle = phase + 2 * Double.pi * Double(index) / Double(members)
                let position = Vec3(x: radius * cos(angle), y: radius * sin(angle), z: 0)
                electrons.append(AtomState.Electron(position: position,
                                                    momentum: Vec3(x: -speed * sin(angle), y: speed * cos(angle), z: 0),
                                                    spin: electrons.count % 2, trail: [position]))
            }
            inner += members
        }
        return electrons
    }

    /// Periodo (unità atomiche) dell'anello più esterno.
    static func outerPeriod(z: Int, count: Int) -> Double {
        let shells = shells(electrons: count)
        guard let last = shells.last else { return 1 }
        let inner = shells.dropLast().reduce(0, +)
        let (radius, speed) = ring(z: z, shell: shells.count - 1, count: last, inner: inner)
        return 2 * Double.pi * radius / speed
    }

    /// Derivate temporali (Hamilton): velocità dr/dt e forza dp/dt di ogni elettrone.
    private static func derivatives(z: Int, spins: [Int], _ r: [Vec3], _ p: [Vec3]) -> (dr: [Vec3], dp: [Vec3]) {
        var velocity = p
        var force = [Vec3](repeating: .zero, count: r.count)
        for i in r.indices {
            let d = r[i].length
            // Nucleo: attrazione e vincolo di Heisenberg.
            let h = constraint(heisenberg, r: d, p: p[i].length)
            force[i] = force[i] + r[i] * (-Double(z) / (d * d * d) - h.dr / d)
            if p[i].length > 1e-12 { velocity[i] = velocity[i] + p[i] * (h.dp / p[i].length) }
            for j in r.indices where j != i {
                let delta = r[i] - r[j]
                let l = delta.length
                force[i] = force[i] + delta * (1 / (l * l * l))
                if spins[i] == spins[j] {
                    let q = p[i] - p[j]
                    let pair = constraint(pauli, r: l, p: q.length / 2)
                    force[i] = force[i] + delta * (-pair.dr / l)
                    if q.length > 1e-12 { velocity[i] = velocity[i] + q * (pair.dp / (2 * q.length)) }
                }
            }
        }
        return (velocity, force)
    }

    /// Passo temporale adattivo: una piccola frazione del tempo caratteristico più breve.
    private static func timeStep(z: Int, _ electrons: [AtomState.Electron]) -> Double {
        var shortest = Double.infinity
        for (i, a) in electrons.enumerated() {
            let r = a.position.length
            shortest = min(shortest, (r * r * r / Double(z)).squareRoot(), r / max(a.momentum.length, 1e-12))
            for b in electrons[(i + 1)...] {
                let d = (a.position - b.position).length
                shortest = min(shortest, (d * d * d / 2).squareRoot())
            }
        }
        return 0.02 * shortest
    }

    /// Avanza di `duration` unità atomiche (Runge-Kutta del quarto ordine con passo adattivo).
    static func advance(_ atom: inout AtomState, by duration: Double) {
        var remaining = duration
        var steps = 0
        var r = atom.electrons.map(\.position)
        var p = atom.electrons.map(\.momentum)
        let spins = atom.electrons.map(\.spin)
        let z = atom.z
        while remaining > 1e-12, steps < 3000 {
            steps += 1
            let current = zip(r, p).map { AtomState.Electron(position: $0, momentum: $1, spin: 0, trail: []) }
            let h = min(timeStep(z: z, current), remaining)
            func add(_ base: [Vec3], _ k: [Vec3], _ f: Double) -> [Vec3] { zip(base, k).map { $0 + $1 * f } }
            let k1 = derivatives(z: z, spins: spins, r, p)
            let k2 = derivatives(z: z, spins: spins, add(r, k1.dr, h / 2), add(p, k1.dp, h / 2))
            let k3 = derivatives(z: z, spins: spins, add(r, k2.dr, h / 2), add(p, k2.dp, h / 2))
            let k4 = derivatives(z: z, spins: spins, add(r, k3.dr, h), add(p, k3.dp, h))
            for i in r.indices {
                r[i] = r[i] + (k1.dr[i] + k2.dr[i] * 2 + k3.dr[i] * 2 + k4.dr[i]) * (h / 6)
                p[i] = p[i] + (k1.dp[i] + k2.dp[i] * 2 + k3.dp[i] * 2 + k4.dp[i]) * (h / 6)
            }
            remaining -= h
            atom.time += h
        }
        for i in atom.electrons.indices {
            atom.electrons[i].position = r[i]
            atom.electrons[i].momentum = p[i]
            atom.electrons[i].trail.append(r[i])
            if atom.electrons[i].trail.count > 600 { atom.electrons[i].trail.removeFirst(atom.electrons[i].trail.count - 600) }
        }
        atom.energy = AtomState.totalEnergy(z: z, atom.electrons)
    }
}

// MARK: - Nella scena

extension FieldScene {
    /// Prepara l'atomo (o ione) con `z` protoni e `count` elettroni: sostituisce lo scenario del campo elettrico con il
    /// nucleo nell'origine e mette gli elettroni sui loro gusci. Con `run` parte subito.
    func setUpAtom(z: Int, electrons count: Int, run: Bool) {
        if fieldKind != .electric { switchField(to: .electric) }
        removeAll()
        stopParticle()
        stopAtom()
        sources.append(FieldSource(position: .zero, strength: Double(z) * ReferenceTables.e))

        let electrons = AtomModel.initialElectrons(z: z, count: count)
        let outerRadius = electrons.map(\.position.length).max() ?? 1
        projectionPlane = .xy
        observerOnPositiveSide = true
        probeHeight = 0
        viewCenter = .zero
        cameraTarget = .zero
        viewWidth = 3 * outerRadius * AtomState.bohrRadius
        cameraDistance = viewWidth * 5 / 3

        // Il periodo dell'anello più esterno dura circa 8 secondi reali.
        var atom = AtomState(z: z, electrons: electrons, initial: electrons,
                             timeScale: AtomModel.outerPeriod(z: z, count: count) / 8)
        atom.initialEnergy = AtomState.totalEnergy(z: z, electrons)
        atom.energy = atom.initialEnergy
        self.atom = atom
        if run { startAtom() }
    }

    func startAtom() {
        guard var current = atom else { return }
        current.status = .running
        atom = current
        runAtom()
    }

    func toggleAtomPause() {
        guard var current = atom else { return }
        switch current.status {
        case .ready: startAtom()
        case .running:
            atomTask?.cancel()
            current.status = .paused
            atom = current
        case .paused: startAtom()
        }
    }

    /// Riporta gli elettroni alla configurazione iniziale, ferma e pronta.
    func resetAtom() {
        guard var current = atom else { return }
        atomTask?.cancel()
        atomTask = nil
        current.electrons = current.initial
        current.time = 0
        current.status = .ready
        current.energy = current.initialEnergy
        atom = current
    }

    func stopAtom() {
        atomTask?.cancel()
        atomTask = nil
        atom = nil
        hideOrbitals()
    }

    private func runAtom() {
        atomTask?.cancel()
        atomTask = Task { @MainActor in
            var last = Date()
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(16))
                guard !Task.isCancelled, var current = atom, current.status == .running else { return }
                let now = Date()
                AtomModel.advance(&current, by: min(now.timeIntervalSince(last), 0.05) * current.timeScale)
                last = now
                atom = current
            }
        }
    }
}

// MARK: - Pannello dei dati

import SwiftUI

/// Dati e comandi dell'atomo in simulazione, in basso a sinistra sull'area di disegno.
struct AtomReadout: View {
    let scene: FieldScene

    var body: some View {
        if let atom = scene.atom {
            let format = SmartNumberFormat()
            let electronVolt = AtomState.hartreeInEV
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Atomo: Z = \(atom.z), \(atom.electrons.count) elettroni").font(.headline)
                }
                if atom.status == .ready { Text("Pronto: premi Avvia").foregroundStyle(.secondary) }
                Text("t = \(format.format(atom.time * AtomState.atomicTime)) s")
                Text("1 s reale = \(format.format(atom.timeScale * AtomState.atomicTime)) s")
                Text("E = \(format.format(atom.energy * electronVolt)) eV")
                if let real = AtomModel.realEnergy(z: atom.z, electrons: atom.electrons.count) {
                    Text("Valore reale: \(format.format(-real * electronVolt)) eV")
                }
                HStack(spacing: 4) {
                    Circle().fill(.blue).frame(width: 8, height: 8)
                    Text("spin su")
                    Circle().fill(.cyan).frame(width: 8, height: 8)
                    Text("spin giù")
                }
                .foregroundStyle(.secondary)
            }
            .font(.system(size: 11).monospacedDigit())
            .padding(8)
            .frame(width: 210, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
            .padding(12)
        }
    }
}
