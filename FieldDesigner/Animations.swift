//
//  Animations.swift
//  FieldDesigner
//
//  Animazioni su una distribuzione di cariche fissata: flusso lungo le linee di campo, carica di prova che si muove
//  nel campo, sonda che percorre un cammino con il grafico del campo.
//

import SwiftUI
import Charts

// MARK: - Flusso lungo le linee di campo

/// Linee di campo con le lunghezze cumulate e (se richiesto) il modulo del campo in ogni punto: da qui si ricava,
/// per ogni linea, il tempo di percorrenza e quindi la posizione dei punti che scorrono.
nonisolated struct FlowData {
    struct Path {
        var points: [Vec3]
        /// Lunghezza cumulata (m) fino a ciascun punto.
        var distances: [Double]
        /// Modulo del campo (N/C) in ciascun punto; vuoto se la velocità non dipende dal campo.
        var magnitudes: [Double]
    }

    var paths: [Path]
    /// Media geometrica del modulo del campo su tutti i punti: la velocità è quella di base dove il campo vale questo.
    var referenceMagnitude = 1.0

    init(lines: [FieldLine], magnitude: ((Vec3) -> Double)?) {
        let pointSets = lines.map(\.points)
        var magnitudes = [[Double]](repeating: [], count: pointSets.count)
        if let magnitude, !pointSets.isEmpty {
            // Ogni linea è indipendente dalle altre: si calcola in parallelo (la scena non cambia nel frattempo).
            let evaluate = UncheckedSendable(value: magnitude)
            magnitudes.withUnsafeMutableBufferPointer { buffer in
                let slots = UncheckedSendable(value: buffer)
                DispatchQueue.concurrentPerform(iterations: pointSets.count) { index in
                    slots.value[index] = pointSets[index].map { max(evaluate.value($0), 1e-300) }
                }
            }
            let all = magnitudes.flatMap { $0 }
            if !all.isEmpty { referenceMagnitude = exp(all.reduce(0) { $0 + log($1) } / Double(all.count)) }
        }
        paths = zip(pointSets, magnitudes).map { points, mags in
            var distances = [0.0]
            distances.reserveCapacity(points.count)
            for index in points.indices.dropFirst() {
                distances.append(distances[index - 1] + (points[index] - points[index - 1]).length)
            }
            return Path(points: points, distances: distances, magnitudes: mags)
        }
    }

    /// Tempi cumulati (s) di ogni linea con punti distanziati di `spacing` metri e un periodo di 2 s per tratto.
    /// Con la velocità dipendente dal campo il punto va più veloce dove il campo è più intenso
    /// (proporzionale alla radice del modulo, limitata a un fattore da 0,15 a 6), e quindi si addensa dove è lento.
    func timings(spacing: Double, fieldDependent: Bool) -> [[Double]] {
        let base = max(spacing, 1e-12) / 2
        return paths.map { path in
            var tau = [0.0]
            tau.reserveCapacity(path.points.count)
            for index in path.points.indices.dropFirst() {
                var speed = base
                if fieldDependent, path.magnitudes.count == path.points.count {
                    let magnitude = (path.magnitudes[index] + path.magnitudes[index - 1]) / 2
                    speed *= min(max((magnitude / referenceMagnitude).squareRoot(), 0.15), 6)
                }
                tau.append(tau[index - 1] + (path.distances[index] - path.distances[index - 1]) / speed)
            }
            return tau
        }
    }
}

/// Memorizza i dati del flusso finché le linee (e le impostazioni) non cambiano.
final class FlowCache {
    private var key: [AnyHashable] = []
    private var data: FlowData?
    private var timings: [[Double]] = []
    private var timingKey: [AnyHashable] = []

    func render(lines: [FieldLine], fieldDependent: Bool, spacing: Double,
                magnitude: @escaping (Vec3) -> Double) -> (FlowData, [[Double]]) {
        let newKey: [AnyHashable] = [lines.count, lines.first?.id, lines.last?.id, fieldDependent]
        if key != newKey || data == nil {
            data = FlowData(lines: lines, magnitude: fieldDependent ? magnitude : nil)
            key = newKey
            timingKey = []
        }
        let quantized = (spacing * 1000).rounded()
        let newTimingKey: [AnyHashable] = [quantized, fieldDependent]
        if timingKey != newTimingKey, let data {
            timings = data.timings(spacing: spacing, fieldDependent: fieldDependent)
            timingKey = newTimingKey
        }
        return (data ?? FlowData(lines: [], magnitude: nil), timings)
    }
}

// MARK: - Carica di prova

/// Carica di prova che si muove nel campo. Le grandezze sono in unità SI; il tempo simulato scorre più
/// velocemente o più lentamente di quello reale secondo `timeScale`, scelto al lancio perché il moto sia ben visibile.
nonisolated struct TestParticle {
    enum Status { case ready, running, paused, captured, escaped, landed }

    var position: Vec3
    var velocity: Vec3
    var charge: Double
    var mass: Double
    /// Attrito (1/s di tempo reale): rallenta la carica come in un mezzo viscoso.
    var damping: Double
    /// Senza inerzia: la carica si muove sempre lungo la linea di campo, a velocità costante.
    var followsLines: Bool
    var trail: [Vec3]
    /// Tempo simulato in secondi.
    var time = 0.0
    var timeScale: Double
    /// Lunghezza tipica della scena (m).
    var scale: Double
    /// Con la vista 2D il moto resta nel piano di proiezione: componente bloccata.
    var constrainedAxis: Axis?
    /// Centro della scena al lancio, per riconoscere la fuga lontano.
    var home: Vec3
    var status = Status.running
    var field = Vec3.zero
    /// Posizione e velocità al momento dell'avvio, per il reset.
    var startPosition = Vec3.zero
    var startVelocity = Vec3.zero
    /// Volumi solidi (campo gravitazionale) in cui la particella si trovava già al lancio: non la fermano finché
    /// non ne è uscita.
    var ignoredVolumes: Set<UUID> = []

    var force: Vec3 { field * charge }
    var kineticEnergy: Double { 0.5 * mass * velocity.lengthSquared }
}

extension FieldScene {
    /// Grandezza che accoppia la particella al campo: la carica nel campo elettrico, la massa in quello gravitazionale
    /// (così F = m g e l'accelerazione è g, qualunque sia la massa).
    var particleCoupling: Double { fieldKind == .electric ? particleCharge : particleMass }

    /// Distanza dalla sorgente più vicina (cariche puntiformi, fili e superfici), per limitare il passo vicino ad esse.
    /// Nel campo gravitazionale conta anche la distanza dalla superficie delle sfere solide (non meno di `solidFloor`),
    /// così il passo si accorcia avvicinandosi ad esse e l'atterraggio è preciso.
    private func nearestSourceDistance(_ p: Vec3, solidFloor: Double) -> Double {
        var best = Double.infinity
        if fieldKind == .gravitational {
            for volume in activeVolumeCharges where volume.shape == .ball {
                best = min(best, max(abs((p - volume.center).length - volume.radius), solidFloor))
            }
        }
        for source in activeSources { best = min(best, (p - source.position).length) }
        for line in activeLineCharges { best = min(best, line.distance(to: p)) }
        for surface in activeSurfaceCharges { best = min(best, surface.distance(to: p)) }
        return best
    }

    /// Velocità iniziale (m/s) dei valori inseriti nella barra laterale, nel piano o nello spazio della vista corrente.
    var launchVelocity: Vec3 {
        get {
            let v = particleSpeed
            if viewMode == .planar {
                let a = particlePlaneAngle * .pi / 180
                var result = Vec3.zero
                result[projectionPlane.horizontal] = v * cos(a)
                result[projectionPlane.vertical] = v * sin(a)
                return result
            }
            let az = particleAzimuth * .pi / 180, el = particleElevation * .pi / 180
            return Vec3(x: v * cos(el) * cos(az), y: v * cos(el) * sin(az), z: v * sin(el))
        }
        set { setLaunchVelocity(newValue) }
    }

    /// Imposta modulo e direzione da un vettore velocità. Se il vettore è nullo le direzioni restano quelle di prima.
    func setLaunchVelocity(_ v: Vec3) {
        var v = v
        if viewMode == .planar { v[projectionPlane.normal] = 0 }
        let speed = v.length
        particleSpeed = speed
        guard speed > 1e-300 else { return }
        if viewMode == .planar {
            particlePlaneAngle = atan2(v[projectionPlane.vertical], v[projectionPlane.horizontal]) * 180 / .pi
        } else {
            particleAzimuth = atan2(v.y, v.x) * 180 / .pi
            particleElevation = asin(max(-1, min(1, v.z / speed))) * 180 / .pi
        }
    }

    /// Secondi simulati per secondo reale al lancio da `position` con velocità iniziale di modulo `speed`:
    /// quello impostato dall'utente, oppure uno scelto perché il moto sia ben visibile (un tratto tipico in circa 2 s).
    func launchTimeScale(at position: Vec3, speed: Double) -> Double {
        if let override = particleTimeScaleOverride, override > 0 { return override }
        let scale = max(viewMode == .planar ? viewWidth / 4 : cameraDistance / 4, 1e-15)
        // Campo di riferimento: nel punto, o a una distanza tipica se lì è nullo.
        let reference = max(field(at: position).length, field(at: position + Vec3(x: scale, y: 0, z: 0)).length, 1e-9)
        let acceleration = abs(particleCoupling) / max(particleMass, 1e-60) * reference
        // Un tratto lungo `scale` da fermo si percorre in circa 2 s di tempo reale.
        var timeScale = (2 * scale / max(acceleration, 1e-300)).squareRoot() / 2
        // Con una velocità iniziale elevata il moto non deve attraversare la scena troppo in fretta.
        if speed > 1e-300 { timeScale = min(timeScale, scale / (2 * speed)) }
        return max(timeScale, 1e-30)
    }

    /// Posiziona la particella di prova in `point`, ferma e pronta: l'utente ha il tempo di impostare velocità,
    /// carica, massa e posizione, e poi preme Avvia.
    func placeParticle(at point: Vec3) {
        createParticle(at: point, velocity: launchVelocity, run: false)
    }

    /// Come `placeParticle(at:)`, trascinando: `drag` è lo spostamento (m) che la particella percorrerebbe in un
    /// secondo di tempo reale. La velocità risultante viene scritta nei campi della barra laterale, dove si può rifinire.
    func placeParticle(at point: Vec3, drag: Vec3) {
        var position = point
        if viewMode == .planar { position[projectionPlane.normal] = probeHeight }
        // Il tempo simulato dipende dalla velocità, che dipende dal tempo: si risolve con il tempo "da fermo".
        let timeScale = launchTimeScale(at: position, speed: 0)
        createParticle(at: point, velocity: drag / timeScale, run: false)
    }

    /// Anteprima del lancio: velocità (m/s) che un trascinamento da `from` a `to` darebbe alla particella.
    func dragLaunchVelocity(from: Vec3, to: Vec3) -> Vec3 {
        var v = (to - from) / launchTimeScale(at: from, speed: 0)
        if viewMode == .planar { v[projectionPlane.normal] = 0 }
        return v
    }

    /// Avvia il moto della particella pronta, con i valori che si trovano ora nella barra laterale.
    func startParticle() {
        guard let current = particle, current.status == .ready else { return }
        createParticle(at: current.position, velocity: launchVelocity, run: true)
    }

    private func createParticle(at point: Vec3, velocity requested: Vec3, run: Bool) {
        stopParticle()
        stopAtom()
        let planar = viewMode == .planar
        let axis: Axis? = planar ? projectionPlane.normal : nil
        var position = point
        if let axis { position[axis] = probeHeight }
        let scale = max(planar ? viewWidth / 4 : cameraDistance / 4, 1e-15)
        var velocity = requested
        if let axis { velocity[axis] = 0 }
        let ignored = solidBodyAdjustment(&position, tolerance: 0.02 * scale)
        setLaunchVelocity(velocity)
        let timeScale = launchTimeScale(at: position, speed: velocity.length)
        particle = TestParticle(position: position, velocity: velocity, charge: particleCoupling, mass: max(particleMass, 1e-60),
                                damping: particleDamping, followsLines: particleFollowsLines, trail: [position],
                                timeScale: timeScale, scale: scale, constrainedAxis: axis,
                                home: planar ? viewCenter : cameraTarget)
        particle?.ignoredVolumes = ignored
        particle?.field = field(at: position)
        particle?.startPosition = position
        particle?.startVelocity = velocity
        if run {
            runParticle()
        } else {
            particle?.status = .ready
        }
    }

    /// Riporta la particella nella situazione iniziale (posizione e velocità del lancio), ferma e pronta:
    /// si possono cambiare i parametri e premere di nuovo Avvia.
    func resetParticle() {
        guard var current = particle, current.status != .ready else { return }
        particleTask?.cancel()
        particleTask = nil
        current.position = current.startPosition
        current.velocity = current.startVelocity
        current.trail = [current.startPosition]
        current.time = 0
        current.status = .ready
        current.field = field(at: current.startPosition)
        setLaunchVelocity(current.startVelocity)
        particle = current
    }

    /// Mette in pausa o riprende la carica di prova.
    func toggleParticlePause() {
        guard var current = particle else { return }
        switch current.status {
        case .running:
            particleTask?.cancel()
            current.status = .paused
            particle = current
        case .paused:
            current.status = .running
            particle = current
            runParticle()
        case .ready:
            startParticle()
        case .captured, .escaped, .landed:
            break
        }
    }

    /// Ferma e toglie la carica di prova con la sua traccia.
    func stopParticle() {
        particleTask?.cancel()
        particleTask = nil
        particle = nil
        launchPreview = nil
    }

    private func runParticle() {
        particleTask?.cancel()
        particleTask = Task { @MainActor in
            var last = Date()
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(16))
                guard !Task.isCancelled, var current = particle, current.status == .running else { return }
                let now = Date()
                stepParticle(&current, realSeconds: min(now.timeIntervalSince(last), 0.05))
                last = now
                particle = current
            }
        }
    }

    /// Campo gravitazionale: i volumi sono corpi solidi. Se la particella nasce dentro una sfera, ma a una profondità
    /// inferiore a `tolerance` (il click sul bordo non è preciso), la porta sulla superficie. Restituisce gli altri
    /// volumi che la contengono: li attraverserà senza fermarsi finché non ne esce.
    func solidBodyAdjustment(_ position: inout Vec3, tolerance: Double) -> Set<UUID> {
        guard fieldKind == .gravitational else { return [] }
        var ignored = Set<UUID>()
        for volume in activeVolumeCharges where volume.contains(position) {
            let offset = position - volume.center
            if volume.shape == .ball, volume.radius - offset.length <= tolerance, offset.length > 0 {
                position = volume.center + offset * (volume.radius / offset.length)
            } else {
                ignored.insert(volume.id)
            }
        }
        return ignored
    }

    /// Campo gravitazionale: se nel passo da `previous` a `p.position` la particella è entrata in un corpo solido,
    /// la ferma sulla sua superficie (ricerca per bisezione del punto d'ingresso).
    private func land(_ p: inout TestParticle, from previous: Vec3) -> Bool {
        for volume in activeVolumeCharges {
            let inside = volume.contains(p.position)
            if p.ignoredVolumes.contains(volume.id) {
                if !inside { p.ignoredVolumes.remove(volume.id) }
                continue
            }
            guard inside else { continue }
            var outside = previous, within = p.position
            if volume.contains(previous) {
                // Partita dalla superficie e rientrata subito: resta dov'era.
                within = previous
            } else {
                for _ in 0..<50 {
                    let middle = (outside + within) / 2
                    if volume.contains(middle) { within = middle } else { outside = middle }
                }
            }
            p.position = within
            p.velocity = .zero
            p.status = .landed
            return true
        }
        return false
    }

    /// Avanza la carica di `realSeconds` secondi di tempo reale: integrazione di Runge-Kutta del 4° ordine con
    /// sotto-passi che si accorciano vicino alle sorgenti (dove il campo cresce).
    private func stepParticle(_ p: inout TestParticle, realSeconds: Double) {
        var remaining = realSeconds * p.timeScale
        let charge = p.charge, mass = p.mass
        let damping = p.damping / p.timeScale
        let axis = p.constrainedAxis
        let captureRadius = max(0.02 * p.scale, 1e-15)
        let followsSign = charge >= 0 ? 1.0 : -1.0
        // Velocità lungo le linee (senza inerzia): mezza lunghezza tipica al secondo di tempo reale.
        let lineSpeed = 0.5 * p.scale / p.timeScale

        func constrain(_ v: Vec3) -> Vec3 {
            var result = v
            if let axis { result[axis] = 0 }
            return result
        }
        func acceleration(_ x: Vec3, _ v: Vec3) -> Vec3 {
            constrain(field(at: x) * (charge / mass) - v * damping)
        }
        func direction(_ x: Vec3) -> Vec3 {
            let e = constrain(field(at: x))
            let length = e.length
            return length > 1e-300 ? e * (followsSign / length) : .zero
        }

        var substeps = 0
        // Soglia relativa: a scale molto piccole (atomi) il tempo simulato di un fotogramma è minuscolo.
        let tolerance = remaining * 1e-9
        while remaining > tolerance, substeps < 400, p.status == .running {
            substeps += 1
            let previous = p.position
            let distance = min(nearestSourceDistance(p.position, solidFloor: 1e-4 * p.scale), 50 * p.scale)
            var h: Double
            if p.followsLines {
                h = min(remaining, 0.02 * min(distance, p.scale) / max(lineSpeed, 1e-300))
                let k1 = direction(p.position)
                let k2 = direction(p.position + k1 * (lineSpeed * h / 2))
                let k3 = direction(p.position + k2 * (lineSpeed * h / 2))
                let k4 = direction(p.position + k3 * (lineSpeed * h))
                p.position = p.position + (k1 + k2 * 2 + k3 * 2 + k4) * (lineSpeed * h / 6)
                p.velocity = k1 * lineSpeed
            } else {
                let a = acceleration(p.position, p.velocity).length
                let floorDistance = 1e-9 * p.scale
                let speed = max(p.velocity.length, (a * max(distance, floorDistance)).squareRoot(), 1e-12 * p.scale / p.timeScale)
                h = min(remaining, 0.02 * max(distance, floorDistance) / speed)
                let x = p.position, v = p.velocity
                let a1 = acceleration(x, v)
                let x2 = x + v * (h / 2), v2 = v + a1 * (h / 2)
                let a2 = acceleration(x2, v2)
                let x3 = x + v2 * (h / 2), v3 = v + a2 * (h / 2)
                let a3 = acceleration(x3, v3)
                let x4 = x + v3 * h, v4 = v + a3 * h
                let a4 = acceleration(x4, v4)
                p.position = x + (v + v2 * 2 + v3 * 2 + v4) * (h / 6)
                p.velocity = v + (a1 + a2 * 2 + a3 * 2 + a4) * (h / 6)
            }
            remaining -= h
            p.time += h
            if fieldKind == .gravitational, land(&p, from: previous) { break }
            // Entra in una carica puntiforme: si ferma lì.
            if let hit = activeSources.first(where: { ($0.position - p.position).length < captureRadius }) {
                p.position = hit.position
                p.velocity = .zero
                p.status = .captured
            } else if (p.position - p.home).length > 40 * p.scale {
                p.status = .escaped
            }
        }
        p.field = field(at: p.position)
        p.trail.append(p.position)
        if p.trail.count > 3000 { p.trail.removeFirst(p.trail.count - 3000) }
    }
}

// MARK: - Percorso della sonda e grafico

/// Cammino lungo il quale si fa passare la sonda: un segmento oppure una circonferenza.
struct ProbePath: Equatable {
    enum Kind: String, CaseIterable, Identifiable {
        case none, segment, circle

        var id: Self { self }

        var title: String {
            switch self {
            case .none: "Nessuno"
            case .segment: "Segmento"
            case .circle: "Circonferenza"
            }
        }
    }

    var kind = Kind.none
    var start = Vec3(x: -6, y: 0, z: 0)
    var end = Vec3(x: 6, y: 0, z: 0)
    var center = Vec3.zero
    var radius = 4.0
    var plane = ProjectionPlane.xy

    /// Lunghezza del cammino in metri.
    var length: Double {
        switch kind {
        case .none: 0
        case .segment: (end - start).length
        case .circle: 2 * Double.pi * abs(radius)
        }
    }

    /// Punto del cammino per u da 0 a 1.
    func point(_ u: Double) -> Vec3 {
        switch kind {
        case .none:
            return start
        case .segment:
            return start + (end - start) * u
        case .circle:
            var p = center
            let angle = 2 * Double.pi * u
            p[plane.horizontal] += abs(radius) * cos(angle)
            p[plane.vertical] += abs(radius) * sin(angle)
            return p
        }
    }
}

struct PathSample: Identifiable {
    let id: Int
    /// Ascissa curvilinea in metri.
    let distance: Double
    let field: Vec3
}

/// Grandezza riportata nel grafico.
enum PathQuantity: String, CaseIterable, Identifiable {
    case magnitude, x, y, z

    var id: Self { self }

    /// Nome della grandezza, con il simbolo del campo corrente (E oppure g).
    func title(symbol: String) -> String {
        switch self {
        case .magnitude: "|\(symbol)|"
        case .x: "\(symbol)x"
        case .y: "\(symbol)y"
        case .z: "\(symbol)z"
        }
    }

    func value(of field: Vec3) -> Double {
        switch self {
        case .magnitude: field.length
        case .x: field.x
        case .y: field.y
        case .z: field.z
        }
    }
}

extension FieldScene {
    /// Calcola il campo lungo il cammino scelto (500 punti) per il grafico.
    func samplePath() {
        guard probePath.kind != .none, probePath.length > 1e-9 else {
            pathSamples = []
            return
        }
        let count = 500
        pathSamples = (0...count).map { index in
            let u = Double(index) / Double(count)
            return PathSample(id: index, distance: u * probePath.length, field: field(at: probePath.point(u)))
        }
    }

    /// Calcola il grafico e fa percorrere il cammino alla sonda in 6 secondi, mentre un cursore scorre sul grafico.
    func walkPath() {
        pathTask?.cancel()
        samplePath()
        guard !pathSamples.isEmpty else { return }
        let path = probePath
        pathTask = Task { @MainActor in
            let start = Date()
            let duration = 6.0
            while !Task.isCancelled {
                let raw = min(Date().timeIntervalSince(start) / duration, 1)
                let u = raw * raw * (3 - 2 * raw)
                probe = path.point(u)
                pathProgress = u
                if raw >= 1 { break }
                try? await Task.sleep(for: .milliseconds(16))
            }
        }
    }

    func clearPath() {
        pathTask?.cancel()
        pathTask = nil
        pathSamples = []
        pathProgress = nil
    }
}

/// Grafico del campo lungo il cammino della sonda, in basso sopra la scena.
struct PathPlotPanel: View {
    @Bindable var scene: FieldScene

    private func plotted(_ sample: PathSample) -> Double {
        let value = scene.pathQuantity.value(of: sample.field)
        // In scala logaritmica servono valori positivi.
        return scene.pathLogScale && scene.pathQuantity == .magnitude ? max(value, 1e-12) : value
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Campo lungo il cammino")
                    .font(.headline)
                Picker("Grandezza", selection: $scene.pathQuantity) {
                    ForEach(PathQuantity.allCases) { Text($0.title(symbol: scene.model.fieldSymbol)).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 190)
                Toggle("Scala logaritmica", isOn: $scene.pathLogScale)
                    .disabled(scene.pathQuantity != .magnitude)
                    .controlSize(.small)
                Spacer()
                Button {
                    scene.clearPath()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.borderless)
                .help("Chiudi il grafico")
            }
            Chart {
                ForEach(scene.pathSamples) { sample in
                    LineMark(x: .value("s (m)", sample.distance),
                             y: .value(scene.pathQuantity.title(symbol: scene.model.fieldSymbol), plotted(sample)))
                        .foregroundStyle(.blue)
                }
                if let progress = scene.pathProgress {
                    RuleMark(x: .value("s (m)", progress * scene.probePath.length))
                        .foregroundStyle(.orange)
                }
            }
            .chartXAxisLabel("distanza lungo il cammino (m)")
            .chartYAxisLabel("\(scene.pathQuantity.title(symbol: scene.model.fieldSymbol)) (\(scene.model.fieldUnit))")
            .chartYScale(type: scene.pathLogScale && scene.pathQuantity == .magnitude ? .log : .linear)
            .frame(height: 150)
        }
        .padding(10)
        .frame(maxWidth: 680)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        .shadow(radius: 4)
        .padding(12)
    }
}

// MARK: - Pannello della carica di prova

/// Barra di riproduzione sopra l'area di disegno: Avvia/Pausa, Reset, Ferma e velocità del tempo simulato, per la
/// particella di prova o per l'atomo. Compare solo quando c'è qualcosa da animare, in qualunque scheda della barra laterale.
struct PlaybackBar: View {
    @Bindable var scene: FieldScene

    private enum State { case ready, running, paused, finished(String) }

    private var state: State? {
        if let atom = scene.atom {
            switch atom.status {
            case .ready: return .ready
            case .running: return .running
            case .paused: return .paused
            }
        }
        guard let particle = scene.particle else { return nil }
        switch particle.status {
        case .ready: return .ready
        case .running: return .running
        case .paused: return .paused
        case .captured: return .finished("Catturata")
        case .escaped: return .finished("Allontanata")
        case .landed: return .finished("Sulla superficie")
        }
    }

    private var title: String {
        scene.atom != nil ? "Atomo" : scene.fieldKind == .electric ? "Carica di prova" : "Massa di prova"
    }

    private func toggle() {
        if scene.atom != nil { scene.toggleAtomPause() } else { scene.toggleParticlePause() }
    }

    private func reset() {
        if scene.atom != nil { scene.resetAtom() } else { scene.resetParticle() }
    }

    private func stop() {
        if scene.atom != nil { scene.stopAtom() } else { scene.stopParticle() }
    }

    /// Cambia la velocità del tempo simulato di un fattore.
    private func speed(by factor: Double) {
        if var atom = scene.atom {
            atom.timeScale *= factor
            scene.atom = atom
        } else if var particle = scene.particle {
            particle.timeScale *= factor
            scene.particle = particle
            if scene.particleTimeScaleOverride != nil { scene.particleTimeScaleOverride = particle.timeScale }
        }
    }

    var body: some View {
        if let state {
            // Se lo spazio non basta (iPad in verticale) si passa alla versione con sole icone.
            ViewThatFits(in: .horizontal) {
                bar(state, compact: false)
                bar(state, compact: true)
            }
            .padding(.top, 12)
        }
    }

    @ViewBuilder
    private func bar(_ state: State, compact: Bool) -> some View {
        if compact { content(state, compact: true).labelStyle(.iconOnly) }
        else { content(state, compact: false).labelStyle(.titleAndIcon) }
    }

    private func content(_ state: State, compact: Bool) -> some View {
        HStack(spacing: compact ? 8 : 14) {
            if !compact { Text(title).font(.headline) }
            Button { toggle() } label: {
                switch state {
                case .running: Label("Pausa", systemImage: "pause.fill")
                case .paused: Label("Riprendi", systemImage: "play.fill")
                default: Label("Avvia", systemImage: "play.fill")
                }
            }
            .disabled({ if case .finished = state { true } else { false } }())
            Button { reset() } label: { Label("Reset", systemImage: "arrow.counterclockwise") }
                .disabled({ if case .ready = state { true } else { false } }())
            Button { stop() } label: { Label("Ferma", systemImage: "stop.fill") }
            Toggle(isOn: $scene.showsFieldLines) { Label("Linee", systemImage: "scribble.variable") }
                .toggleStyle(.button)
                .help("Mostra o nasconde le linee di campo")
            Menu {
                Button("Più lento (÷2)") { speed(by: 0.5) }
                Button("Più veloce (×2)") { speed(by: 2) }
            } label: {
                Label("Tempo", systemImage: "speedometer")
            }
            if !compact {
                Group {
                    switch state {
                    case .ready: Text("Pronta")
                    case .running: Text("In corso")
                    case .paused: Text("In pausa")
                    case .finished(let text): Text(text)
                    }
                }
                .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.regular)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: Capsule())
        .fixedSize()
    }
}

struct ParticleReadout: View {
    @Bindable var scene: FieldScene

    private func f(_ value: Double) -> String { String(format: "%.4g", value) }

    var body: some View {
        if let particle = scene.particle {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(scene.fieldKind == .electric ? "Carica di prova" : "Massa di prova").font(.headline)
                }
                switch particle.status {
                case .ready:
                    Text("Pronta: imposta i valori e premi Avvia").foregroundStyle(.secondary)
                case .running: EmptyView()
                case .paused: Text("In pausa").foregroundStyle(.secondary)
                case .captured: Text(scene.fieldKind == .electric ? "Catturata da una carica" : "Catturata da una massa").foregroundStyle(.orange)
                case .escaped: Text("Allontanata dalla scena").foregroundStyle(.orange)
                case .landed: Text("Ferma sulla superficie").foregroundStyle(.orange)
                }
                Text("t = \(f(particle.time)) s  (1 s reale = \(f(particle.timeScale)) s)")
                Text("|v| = \(f(particle.velocity.length)) m/s")
                Text("|\(scene.model.fieldSymbol)| = \(f(particle.field.length)) \(scene.model.fieldUnit)")
                Text("|F| = \(f(particle.force.length)) N")
                Text("Ec = \(f(particle.kineticEnergy)) J")
            }
            .font(.system(size: 11).monospacedDigit())
            .padding(8)
            .frame(width: 190, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
            .padding(12)
        }
    }
}

// MARK: - Disegno comune a 2D e 3D

/// Disegna i punti del flusso, la carica di prova e il cammino della sonda. La proiezione sullo schermo è
/// un parametro (2D: sul piano scelto; 3D: prospettica), per avere un solo codice per le due viste.
struct AnimationDrawing {
    let scene: FieldScene
    /// Punto del mondo → punto dello schermo (nil se non visibile).
    let project: (Vec3) -> CGPoint?
    /// Lunghezza tipica in metri di un tratto fra due punti che scorrono.
    let flowSpacing: Double

    // MARK: Flusso

    func drawFlow(data: FlowData, timings: [[Double]], time: Double, in context: inout GraphicsContext) {
        let trailLength = 4
        let trailStep = 0.1
        for (path, tau) in zip(data.paths, timings) {
            guard let total = tau.last, total > 0, let length = path.distances.last, length > flowSpacing * 0.5 else { continue }
            let dots = max(1, Int((length / flowSpacing).rounded()))
            for index in 0..<dots {
                let base = time + Double(index) * total / Double(dots)
                for step in 0..<trailLength {
                    var target = (base - Double(step) * trailStep).truncatingRemainder(dividingBy: total)
                    if target < 0 { target += total }
                    guard let position = position(on: path, tau: tau, at: target),
                          let point = project(position) else { continue }
                    let alpha = 0.9 * pow(0.55, Double(step))
                    let radius = 2.6 - 0.45 * Double(step)
                    context.fill(Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius,
                                                        width: radius * 2, height: radius * 2)),
                                 with: .color(.orange.opacity(alpha)))
                }
            }
        }
    }

    private func position(on path: FlowData.Path, tau: [Double], at target: Double) -> Vec3? {
        guard tau.count == path.points.count, tau.count >= 2 else { return nil }
        // Ricerca binaria dell'intervallo che contiene `target`.
        var low = 0, high = tau.count - 1
        while high - low > 1 {
            let mid = (low + high) / 2
            if tau[mid] <= target { low = mid } else { high = mid }
        }
        let span = tau[high] - tau[low]
        let fraction = span > 1e-300 ? (target - tau[low]) / span : 0
        return path.points[low] + (path.points[high] - path.points[low]) * fraction
    }

    // MARK: Carica di prova

    func drawParticle(in context: inout GraphicsContext) {
        guard var particle = scene.particle else { return }
        // Prima dell'avvio la particella mostra i valori che l'utente sta impostando.
        if particle.status == .ready {
            particle.charge = scene.particleCoupling
            particle.field = scene.field(at: particle.position)
        }
        let color: Color = scene.fieldKind == .gravitational ? .orange : particle.charge >= 0 ? .red : .blue
        // Traccia, che sbiadisce verso il passato.
        let points = particle.trail.compactMap(project)
        if points.count >= 2 {
            let chunks = 6
            let size = max(points.count / chunks, 1)
            for chunk in 0..<chunks {
                let lower = max(chunk * size - 1, 0)
                let upper = chunk == chunks - 1 ? points.count : min((chunk + 1) * size, points.count)
                guard upper - lower >= 2 else { continue }
                var path = Path()
                path.move(to: points[lower])
                for point in points[(lower + 1)..<upper] { path.addLine(to: point) }
                context.stroke(path, with: .color(color.opacity(0.15 + 0.7 * Double(chunk + 1) / Double(chunks))),
                               style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }
        }
        guard let center = project(particle.position) else { return }
        // Vettore forza F = qE, di lunghezza fissa sullo schermo.
        let force = particle.force
        if force.length > 1e-300, let tip = project(particle.position + force.normalized * (particle.scale * 0.25)) {
            let dx = tip.x - center.x, dy = tip.y - center.y
            let norm = hypot(dx, dy)
            if norm > 1e-6 {
                let end = CGPoint(x: center.x + dx / norm * 46, y: center.y + dy / norm * 46)
                drawArrow(from: center, to: end, color: .purple, width: 2.5, in: &context)
                context.draw(Text("F").font(.system(size: 11, weight: .bold)).foregroundColor(.purple),
                             at: CGPoint(x: end.x + dx / norm * 9, y: end.y + dy / norm * 9))
            }
        }
        // Prima dell'avvio: freccia della velocità iniziale (lunghezza = tratto percorso in un secondo reale).
        if particle.status == .ready {
            let v = scene.launchVelocity
            let timeScale = scene.launchTimeScale(at: particle.position, speed: v.length)
            if v.length > 1e-300, let tip = project(particle.position + v * timeScale) {
                drawArrow(from: center, to: tip, color: .green, width: 2.5, in: &context)
                context.draw(Text("v = \(String(format: "%.4g", v.length)) m/s")
                                .font(.system(size: 11, weight: .semibold).monospacedDigit()).foregroundColor(.green),
                             at: CGPoint(x: tip.x + 8, y: tip.y - 10), anchor: .leading)
            }
        }
        let radius: CGFloat = 7
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: rect), with: .color(color))
        context.stroke(Path(ellipseIn: rect), with: .color(.white), lineWidth: 1.5)
        context.draw(Text(scene.fieldKind == .gravitational ? "m" : particle.charge >= 0 ? "+" : "−").font(.system(size: 10, weight: .bold)).foregroundColor(.white),
                     at: center)
    }

    // MARK: Atomo

    /// Elettroni dell'atomo in simulazione, con la loro scia (posizioni in unità atomiche → metri).
    func drawAtom(in context: inout GraphicsContext) {
        guard let atom = scene.atom else { return }
        let bohr = AtomState.bohrRadius
        for electron in atom.electrons {
            let color: Color = electron.spin == 0 ? .blue : .cyan
            let points = electron.trail.compactMap { project($0 * bohr) }
            if points.count >= 2 {
                let chunks = 5
                let size = max(points.count / chunks, 1)
                for chunk in 0..<chunks {
                    let lower = max(chunk * size - 1, 0)
                    let upper = chunk == chunks - 1 ? points.count : min((chunk + 1) * size, points.count)
                    guard upper - lower >= 2 else { continue }
                    var path = Path()
                    path.move(to: points[lower])
                    for point in points[(lower + 1)..<upper] { path.addLine(to: point) }
                    context.stroke(path, with: .color(color.opacity(0.1 + 0.6 * Double(chunk + 1) / Double(chunks))),
                                   style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                }
            }
            guard let center = project(electron.position * bohr) else { continue }
            let rect = CGRect(x: center.x - 5, y: center.y - 5, width: 10, height: 10)
            context.fill(Path(ellipseIn: rect), with: .color(color))
            context.stroke(Path(ellipseIn: rect), with: .color(.white), lineWidth: 1.2)
        }
    }

    /// Anteprima del lancio: freccia dal punto di partenza alla fine del trascinamento.
    func drawLaunchPreview(in context: inout GraphicsContext) {
        guard let preview = scene.launchPreview, let a = project(preview.from), let b = project(preview.to) else { return }
        let color: Color = scene.fieldKind == .gravitational ? .orange : scene.particleCharge >= 0 ? .red : .blue
        context.fill(Path(ellipseIn: CGRect(x: a.x - 6, y: a.y - 6, width: 12, height: 12)), with: .color(color.opacity(0.6)))
        drawArrow(from: a, to: b, color: .gray, width: 2, in: &context)
        // Velocità che il lancio darebbe alla particella, accanto alla punta della freccia.
        let speed = scene.dragLaunchVelocity(from: preview.from, to: preview.to).length
        let label = Text("v = \(String(format: "%.4g", speed)) m/s")
            .font(.system(size: 11, weight: .semibold).monospacedDigit())
            .foregroundStyle(.primary)
        context.draw(label, at: CGPoint(x: b.x + 8, y: b.y - 10), anchor: .leading)
    }

    private func drawArrow(from a: CGPoint, to b: CGPoint, color: Color, width: CGFloat, in context: inout GraphicsContext) {
        var shaft = Path()
        shaft.move(to: a)
        shaft.addLine(to: b)
        context.stroke(shaft, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
        let angle = atan2(b.y - a.y, b.x - a.x)
        var head = Path()
        head.move(to: b)
        head.addLine(to: CGPoint(x: b.x - 9 * cos(angle - 0.45), y: b.y - 9 * sin(angle - 0.45)))
        head.addLine(to: CGPoint(x: b.x - 9 * cos(angle + 0.45), y: b.y - 9 * sin(angle + 0.45)))
        head.closeSubpath()
        context.fill(head, with: .color(color))
    }

    // MARK: Cammino della sonda

    func drawPath(in context: inout GraphicsContext) {
        let path = scene.probePath
        guard path.kind != .none, path.length > 1e-9 else { return }
        let steps = path.kind == .circle ? 120 : 2
        var shape = Path()
        var started = false
        for index in 0...steps {
            guard let point = project(path.point(Double(index) / Double(steps))) else { started = false; continue }
            if started { shape.addLine(to: point) } else { shape.move(to: point); started = true }
        }
        context.stroke(shape, with: .color(.green.opacity(0.8)),
                       style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [7, 5]))
    }
}

#Preview("Barra di riproduzione") {
    let scene = FieldScene()
    scene.setUpOrbit(OrbitCalculation.standard(for: .gravitational), run: false)
    return PlaybackBar(scene: scene).frame(width: 640, height: 80)
}
