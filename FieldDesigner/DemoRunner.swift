//
//  DemoRunner.swift
//  FieldDesigner
//

import SwiftUI
import Observation

/// Dimostrazione animata: costruisce una scena passo dopo passo sulla finestra vera, con didascalie, mostrando le
/// funzioni principali (cariche, sonda, viste 2D e 3D, cubo di orientamento, distribuzioni). Prima di cominciare
/// salva la scena e la vista dell'utente e alla fine le ripristina; durante la dimostrazione i comandi sono bloccati
/// e le modifiche non entrano nella cronologia di Annulla.
@MainActor
@Observable
final class DemoRunner {
    private(set) var isRunning = false
    private(set) var title = ""
    private(set) var text = ""
    private(set) var stepNumber = 0
    let stepCount = 14

    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var skipRequested = false

    // MARK: Comandi

    func start(on scene: FieldScene) {
        guard !isRunning else { return }
        isRunning = true
        stepNumber = 0
        scene.isDemoRunning = true
        let saved = Snapshot(scene)
        task = Task { @MainActor in
            do {
                try await script(scene)
            } catch {
                // Interrotta: si ripristina comunque.
            }
            saved.restore(to: scene)
            isRunning = false
            // Le modifiche di ripristino arrivano alla vista un attimo dopo: devono restare fuori dalla cronologia.
            try? await Task.sleep(for: .milliseconds(300))
            scene.isDemoRunning = false
        }
    }

    /// Interrompe la dimostrazione e ripristina la scena.
    func stop() {
        task?.cancel()
    }

    /// Passa subito al passo successivo.
    func skip() {
        skipRequested = true
    }

    // MARK: Stato da ripristinare

    private struct Snapshot {
        let configuration: FieldConfiguration
        let viewMode: ViewMode
        let projectionPlane: ProjectionPlane
        let observerOnPositiveSide: Bool
        let viewWidth: Double
        let viewCenter: Vec3
        let cameraYaw: Double, cameraPitch: Double, cameraDistance: Double
        let cameraTarget: Vec3
        let tool: EditTool
        let probe: Vec3?
        let probeHeight: Double
        let showsDisabledSources: Bool
        let showsPlaneLinesOnly: Bool

        init(_ scene: FieldScene) {
            configuration = scene.configuration
            viewMode = scene.viewMode
            projectionPlane = scene.projectionPlane
            observerOnPositiveSide = scene.observerOnPositiveSide
            viewWidth = scene.viewWidth
            viewCenter = scene.viewCenter
            cameraYaw = scene.cameraYaw
            cameraPitch = scene.cameraPitch
            cameraDistance = scene.cameraDistance
            cameraTarget = scene.cameraTarget
            tool = scene.tool
            probe = scene.probe
            probeHeight = scene.probeHeight
            showsDisabledSources = scene.showsDisabledSources
            showsPlaneLinesOnly = scene.showsPlaneLinesOnly
        }

        func restore(to scene: FieldScene) {
            scene.apply(configuration)
            scene.viewMode = viewMode
            scene.projectionPlane = projectionPlane
            scene.observerOnPositiveSide = observerOnPositiveSide
            scene.viewWidth = viewWidth
            scene.viewCenter = viewCenter
            scene.cameraYaw = cameraYaw
            scene.cameraPitch = cameraPitch
            scene.cameraDistance = cameraDistance
            scene.cameraTarget = cameraTarget
            scene.tool = tool
            scene.probe = probe
            scene.probeHeight = probeHeight
            scene.showsDisabledSources = showsDisabledSources
            scene.showsPlaneLinesOnly = showsPlaneLinesOnly
        }
    }

    // MARK: Strumenti per scrivere il copione

    /// Mostra la didascalia di un nuovo passo.
    private func say(_ title: String, _ text: String) {
        stepNumber += 1
        self.title = title
        self.text = text
        skipRequested = false
    }

    /// Attende; "Salta" la interrompe.
    private func pause(_ seconds: Double) async throws {
        let end = Date().addingTimeInterval(seconds)
        while Date() < end, !skipRequested {
            try await Task.sleep(for: .milliseconds(40))
        }
    }

    /// Anima un parametro t da 0 a 1 in `seconds` (con partenza e arrivo morbidi). Con "Salta" arriva subito a 1.
    private func animate(_ seconds: Double, _ body: (Double) -> Void) async throws {
        let start = Date()
        while !skipRequested {
            try Task.checkCancellation()
            let t = min(Date().timeIntervalSince(start) / seconds, 1)
            body(t * t * (3 - 2 * t))
            if t >= 1 { return }
            try await Task.sleep(for: .milliseconds(16))
        }
        body(1)
    }

    /// Porta la camera 3D a nuovi angoli e distanza.
    private func moveCamera(_ scene: FieldScene, yaw: Double, pitch: Double, distance: Double? = nil,
                            seconds: Double = 1.6) async throws {
        let start = (yaw: scene.cameraYaw, pitch: scene.cameraPitch, distance: scene.cameraDistance)
        let deltaYaw = atan2(sin(yaw - start.yaw), cos(yaw - start.yaw))
        try await animate(seconds) { t in
            scene.cameraYaw = start.yaw + deltaYaw * t
            scene.cameraPitch = start.pitch + (pitch - start.pitch) * t
            if let distance { scene.cameraDistance = start.distance + (distance - start.distance) * t }
        }
    }

    private func moveCamera(_ scene: FieldScene, to face: CubeFace, seconds: Double = 1.4) async throws {
        let angles = face.cameraAngles
        try await moveCamera(scene, yaw: angles.yaw, pitch: angles.pitch, seconds: seconds)
    }

    // MARK: Copione

    private func script(_ scene: FieldScene) async throws {
        let micro = 1e-6

        // Scena di partenza vuota, vista 2D standard.
        scene.apply(FieldConfiguration(sources: [], lineCharges: [], surfaceCharges: [], volumeCharges: [],
                                       linesForLargestSource: 16, chargeUnit: .microcoulomb))
        scene.tool = .probe
        scene.viewMode = .planar
        scene.projectionPlane = .xy
        scene.observerOnPositiveSide = true
        scene.resetView()
        scene.probe = nil
        scene.probeHeight = 0
        scene.showsDisabledSources = true
        scene.showsPlaneLinesOnly = false

        // 1
        say("Benvenuto in FieldDesigner",
            "Questa dimostrazione mostra le funzioni principali su una scena di prova. La tua scena verrà ripristinata alla fine. Puoi saltare un passo o interrompere in qualsiasi momento.")
        try await pause(4)

        // 2
        say("Una carica positiva",
            "Dal menu Aggiungi (o con lo strumento Inserisci) si aggiungono cariche. Le linee di campo escono dalla carica positiva in tutte le direzioni.")
        scene.sources.append(FieldSource(position: Vec3(x: -3, y: 0, z: 0), strength: micro))
        try await pause(4)

        // 3
        say("Una carica negativa: il dipolo",
            "Le linee di campo partono dalle cariche positive e arrivano su quelle negative. Dove le linee sono più fitte il campo è più intenso.")
        scene.sources.append(FieldSource(position: Vec3(x: 3, y: 0, z: 0), strength: -micro))
        try await pause(5)

        // 4
        say("Spostare le cariche",
            "Trascinando una carica con il mouse (o digitando le coordinate nella barra laterale) le linee si ridisegnano subito.")
        try await animate(2.4) { t in scene.sources[0].position = Vec3(x: -3 - 2 * sin(t * .pi), y: 2.5 * sin(t * .pi), z: 0) }
        try await animate(2.4) { t in scene.sources[1].position = Vec3(x: 3 + 1.5 * sin(t * .pi), y: -2 * sin(t * .pi), z: 0) }
        try await pause(1)

        // 5
        say("Il valore della carica",
            "Il valore si cambia nella barra laterale, nell'unità scelta (qui µC). Con una carica positiva più grande, esce un numero maggiore di linee.")
        try await animate(2.5) { t in scene.sources[0].strength = micro * (1 + 2 * t) }
        try await pause(3)
        try await animate(1.5) { t in scene.sources[0].strength = micro * (3 - 2 * t) }

        // 6
        say("La sonda",
            "Con la sonda attiva, un click mostra in alto a destra il valore del campo nel punto: modulo, componenti e direzione. Qui la sonda percorre un arco attorno alla carica positiva.")
        scene.tool = .probe
        scene.probe = Vec3(x: 0, y: 3, z: 0)
        try await pause(1.2)
        let positive = scene.sources[0].position
        try await animate(6) { t in
            let angle = t * 2 * .pi
            scene.probe = Vec3(x: positive.x + 2.2 * cos(angle), y: positive.y + 2.2 * sin(angle), z: 0)
        }

        // 7
        say("Aggancio della sonda",
            "La sonda si aggancia al centro degli assi e al bordo delle figure (⌥ + click per non agganciare). Le coordinate esatte si digitano nella sezione Sonda.")
        try await animate(2.5) { t in scene.probe = Vec3(x: 3 * (1 - t), y: 3 * (1 - t), z: 0) }
        try await pause(2.5)

        // 8
        say("La vista 3D",
            "Con il comando 2D/3D si passa alla vista spaziale: le linee si sviluppano nello spazio. Trascinando lo sfondo si ruota la camera, la rotella fa lo zoom e il tasto destro sposta la vista.")
        scene.sources[0].position = Vec3(x: -3, y: 0, z: 0)
        scene.sources[1].position = Vec3(x: 3, y: 0, z: 0)
        scene.viewMode = .spatial
        scene.cameraYaw = -70 * .pi / 180
        scene.cameraPitch = 22 * .pi / 180
        scene.cameraDistance = 30
        try await pause(2)
        try await moveCamera(scene, yaw: -70 * .pi / 180 + 2 * .pi, pitch: 0.5, distance: 26, seconds: 6)

        // 9
        say("Il cubo di orientamento",
            "Un click su una faccia del cubo, in alto a sinistra, porta la camera a guardare da +x, −x, +y, −y, +z o −z. Si può anche trascinare il cubo per ruotare la scena.")
        for face in [CubeFace.positiveZ, .negativeY, .positiveX, .positiveZ] {
            try await moveCamera(scene, to: face)
            try await pause(1.2)
        }

        // 10
        say("Quota delle cariche e della sonda",
            "In 3D ⇧ + trascinare una carica la sposta in verticale. La sonda può stare a qualunque quota: con ⇧ + trascinare si cambia z, oppure si digita il valore.")
        try await moveCamera(scene, yaw: -70 * .pi / 180, pitch: 0.4, distance: 26)
        try await animate(2.4) { t in scene.sources[0].position.z = 3 * t }
        scene.probe = Vec3(x: 0, y: 0, z: 0)
        try await animate(2.4) { t in
            scene.probe = Vec3(x: 0, y: 0, z: 4 * t)
            scene.probeHeight = 4 * t
        }
        try await pause(1.5)

        // 11
        say("Solo le linee del piano della sonda",
            "Con questa opzione (sezione Unità e disegno) la vista 3D mostra solo le linee che stanno nel piano della sonda: guardando da +z coincidono con quelle della sezione 2D.")
        try await animate(1.8) { t in
            scene.sources[0].position.z = 3 * (1 - t)
            scene.probeHeight = 4 * (1 - t)
            scene.probe = Vec3(x: 0, y: 0, z: 4 * (1 - t))
        }
        scene.showsPlaneLinesOnly = true
        try await moveCamera(scene, to: .positiveZ, seconds: 2)
        try await pause(3)
        scene.showsPlaneLinesOnly = false
        try await moveCamera(scene, yaw: -70 * .pi / 180, pitch: 0.4, seconds: 1.6)

        // 12
        say("Disattivare una sorgente",
            "L'interruttore accanto a ogni sorgente la disattiva senza cancellarla: non genera più campo e appare in grigio chiaro. Il comando accanto alla sonda sceglie se mostrarla o nasconderla.")
        scene.sources[1].isEnabled = false
        try await pause(4)
        scene.sources[1].isEnabled = true
        try await pause(1)

        // 13
        say("Distribuzioni di carica",
            "Oltre alle cariche puntiformi ci sono distribuzioni lineari (segmento, anello, filo), superficiali (piano, rettangolo, disco, guscio, toro) e volumiche (sfera, cilindro, lastra, parallelepipedo, toro pieno). Qui un toro pieno carico positivamente.")
        scene.sources = []
        scene.probe = nil
        scene.probeHeight = 0
        scene.volumeCharges = [VolumeCharge(shape: .torus, center: .zero, height: 0.9, radius: 3, density: micro)]
        try await moveCamera(scene, yaw: -70 * .pi / 180, pitch: 0.9, distance: 16, seconds: 1.5)
        try await moveCamera(scene, yaw: -70 * .pi / 180 + 2 * .pi, pitch: 0.9, distance: 16, seconds: 7)

        say("Fine", "La dimostrazione è finita: la tua scena viene ripristinata. La guida in linea (⌘?) descrive tutte le funzioni.")
        try await pause(3)
    }
}

/// Didascalia della dimostrazione, in basso sopra la finestra, con i comandi.
struct DemoOverlay: View {
    let demo: DemoRunner

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(demo.title).font(.headline)
                Spacer()
                Text("Passo \(demo.stepNumber) di \(demo.stepCount)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Text(platformText(demo.text))
                .fixedSize(horizontal: false, vertical: true)
            ProgressView(value: Double(demo.stepNumber), total: Double(demo.stepCount))
            HStack {
                Spacer()
                Button("Passo successivo") { demo.skip() }
                Button("Interrompi", role: .destructive) { demo.stop() }
            }
        }
        .padding(14)
        .frame(maxWidth: 560)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .shadow(radius: 8)
        .padding(.bottom, 24)
    }
}
