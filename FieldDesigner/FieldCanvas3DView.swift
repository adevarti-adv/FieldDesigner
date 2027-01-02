//
//  FieldCanvas3DView.swift
//  FieldDesigner
//

import SwiftUI

#Preview("3D – orbita elettrone-protone preparata dal calcolo") {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.setUpOrbit(OrbitCalculation.standard(for: .electric), run: false)
    return FieldCanvas3DView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("3D – dipolo con una carica sollevata") {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.showAxisValues = true
    scene.sources = [FieldSource(position: Vec3(x: -3, y: 0, z: 0), strength: 1e-6),
                     FieldSource(position: Vec3(x: 3, y: 0, z: 3), strength: -1e-6)]
    scene.probe = Vec3(x: 0, y: 2, z: 0)
    return FieldCanvas3DView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("3D – superfici trasparenti") {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.surfaceCharges = [
        SurfaceCharge(shape: .rectangle, center: Vec3(x: 0, y: 0, z: 1.5), width: 5, height: 4, density: 1e-6),
        SurfaceCharge(shape: .disc, center: Vec3(x: 0, y: 0, z: -1.5), radius: 2.5, density: -1e-6),
        SurfaceCharge(shape: .sphere, center: Vec3(x: 5, y: 0, z: 0), radius: 1.2, density: 1e-6)
    ]
    return FieldCanvas3DView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("3D – distribuzioni volumiche") {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.volumeCharges = [
        VolumeCharge(shape: .ball, center: Vec3(x: -4, y: 0, z: 0), radius: 1.5, density: 1e-6),
        VolumeCharge(shape: .box, center: Vec3(x: 4, y: 0, z: 0), width: 3, height: 2.5, depth: 2, density: -1e-6)
    ]
    return FieldCanvas3DView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("3D – sorgenti disattivate") {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.sources = [FieldSource(position: Vec3(x: -3, y: 0, z: 0), strength: 1e-6),
                     FieldSource(position: Vec3(x: 3, y: 0, z: 0), strength: -1e-6)]
    scene.sources[1].isEnabled = false
    scene.volumeCharges = [VolumeCharge(shape: .ball, center: Vec3(x: 0, y: 4, z: 0), radius: 1, density: 1e-6)]
    scene.volumeCharges[0].isEnabled = false
    return FieldCanvas3DView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("3D – toro carico") {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.surfaceCharges = [SurfaceCharge(shape: .torus, center: .zero, height: 0.8, radius: 3, density: 1e-6)]
    scene.cameraPitch = 0.9
    scene.cameraDistance = 14
    return FieldCanvas3DView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("3D – toro pieno") {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.volumeCharges = [VolumeCharge(shape: .torus, center: .zero, height: 0.8, radius: 3, density: 1e-6)]
    scene.cameraPitch = 0.9
    scene.cameraDistance = 14
    return FieldCanvas3DView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("3D – quattro cariche viste da +z") {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.sources = [(-4.0, 4.0), (4.0, 4.0), (4.0, -4.0), (-4.0, -4.0)].map {
        FieldSource(position: Vec3(x: $0.0, y: $0.1, z: 0), strength: 1e-6)
    }
    scene.cameraYaw = CubeFace.positiveZ.cameraAngles.yaw
    scene.cameraPitch = CubeFace.positiveZ.cameraAngles.pitch
    scene.cameraDistance = 20
    return FieldCanvas3DView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("3D – quattro cariche da +z, solo linee del piano") {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.sources = [(-4.0, 4.0), (4.0, 4.0), (4.0, -4.0), (-4.0, -4.0)].map {
        FieldSource(position: Vec3(x: $0.0, y: $0.1, z: 0), strength: 1e-6)
    }
    scene.cameraYaw = CubeFace.positiveZ.cameraAngles.yaw
    scene.cameraPitch = CubeFace.positiveZ.cameraAngles.pitch
    scene.cameraDistance = 20
    scene.showsPlaneLinesOnly = true
    return FieldCanvas3DView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("3D – zoom massimo (0,05 m) sulla carica positiva") {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.sources = [FieldSource(position: Vec3(x: -3, y: 0, z: 0), strength: 1e-6),
                     FieldSource(position: Vec3(x: 3, y: 0, z: 0), strength: -1e-6)]
    scene.cameraDistance = 0.05
    scene.cameraTarget = scene.sources[0].position
    return FieldCanvas3DView(scene: scene)
        .frame(width: 640, height: 480)
}

/// Visualizzazione 3D: camera orbitale con proiezione prospettica disegnata nel Canvas.
///
/// Comandi:
/// - trascinare con il tasto sinistro sullo sfondo: ruota la camera attorno alla scena
/// - click sinistro sullo sfondo (senza trascinare): sonda del campo sul piano alla quota scelta
/// - trascinare una carica: la sposta nel piano orizzontale alla sua quota
/// - ⇧ + trascinare una carica: la sposta in verticale (quota z)
/// - trascinare il mirino della sonda: la sposta nel piano orizzontale alla sua quota
/// - ⇧ + trascinare con la sonda attiva: sposta la sonda in verticale (quota z)
/// - tasto destro + trascinare: sposta il punto osservato (pan)
/// - rotella / trackpad: zoom (avvicina o allontana la camera)
struct FieldCanvas3DView: View {
    @Bindable var scene: FieldScene

    private enum DragMode: Equatable {
        case source(FieldSource.ID, vertical: Bool)
        case background(orbiting: Bool)
        /// ⇧ + trascinamento con la sonda attiva: sposta la sonda in verticale.
        case probeVertical
        /// Trascinamento del mirino della sonda: la sposta nel piano orizzontale alla sua quota.
        case probeHorizontal
        /// Inserimento di una carica o distribuzione con lo strumento attivo (la camera non ruota).
        case create
        /// Un gesto a più dita ha preso il posto del trascinamento: non si fa più nulla fino al rilascio.
        case cancelled
    }

    @State private var dragMode: DragMode?
    /// Animazione in corso verso una vista standard (si interrompe se l'utente prende la camera).
    @State private var viewAnimation: Task<Void, Never>?
    @State private var lastDragPoint = CGPoint.zero
    @State private var rightLastPoint = CGPoint.zero
    /// Differenza fra la quota della sonda e quella del punto afferrato: la sonda non salta sotto il puntatore.
    @State private var probeGrabOffset = 0.0
    /// Differenza (x, y) fra la sonda e il punto afferrato sul piano orizzontale.
    @State private var probeGrabOffsetXY = Vec3.zero
    /// Distanza (in punti) dal mirino entro cui un trascinamento afferra la sonda.
    private let probeGrabRadius: CGFloat = 14
    /// Linee di campo calcolate, riusate mentre si ruota la camera.
    @State private var cache = FieldLineCache()
    /// Dati del flusso lungo le linee, riusati finché le linee non cambiano.
    @State private var flowCache = FlowCache()
    /// Immagine della colorazione continua degli orbitali, riusata finché la camera non cambia.
    @State private var orbitalCache = OrbitalImageCache()
    @State private var orbitalFine = OrbitalFineRenderer()
    @State private var orbitalRefreshTick = 0

    private let minDistance = 1e-12
    private let maxDistance = 1e12
    private let orbitSpeed = 0.008
    /// Spostamento (in punti) oltre il quale il click sullo sfondo diventa una rotazione.
    private let clickThreshold: CGFloat = 4
    private let sourceWorldRadius = 0.3
    /// Distanza (in punti) entro cui la sonda si aggancia all'origine.
    private let snapRadius: CGFloat = 8

    var body: some View {
        GeometryReader { geometry in
            let camera = Camera3D(size: geometry.size,
                                  yaw: scene.cameraYaw,
                                  pitch: scene.cameraPitch,
                                  distance: scene.cameraDistance,
                                  target: scene.cameraTarget)
            ZStack {
                // Con il flusso attivo la scena si ridisegna ~30 volte al secondo; altrimenti resta ferma.
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !scene.showsFlow)) { timeline in
                    Canvas { context, _ in
                        draw(in: &context, camera: camera,
                             time: timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 100_000))
                    }
                }
                .contentShape(Rectangle())
                .gesture(dragGesture(camera: camera))

                PointerTracker(onRightMouse: { phase, point in
                    handleRightMouse(phase, at: point, camera: camera)
                }, onScroll: { point, delta in
                    zoom(by: delta, at: point, viewSize: geometry.size)
                }, onMultiTouch: { scene.multiTouchChanged($0) })
                .allowsHitTesting(false)

                // Cubo di orientamento in alto a sinistra: un clic su una faccia gira la camera su quella direzione.
                ViewCubeView(yaw: scene.cameraYaw, pitch: scene.cameraPitch, onSelect: { face in
                    showView(from: face)
                }, onDrag: { delta in
                    viewAnimation?.cancel()
                    scene.cameraYaw -= Double(delta.width) * orbitSpeed
                    scene.cameraPitch = min(max(scene.cameraPitch + Double(delta.height) * orbitSpeed, -1.45), 1.45)
                })
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(8)

                // Il pannello sta fisso in un angolo: in 3D appoggiato al punto coprirebbe la scena.
                if let probe = scene.probe {
                    ProbeReadout(point: probe,
                                 field: scene.field(at: probe),
                                 symbol: scene.model.fieldSymbol,
                                 unit: scene.model.fieldUnit,
                                 plane: nil,
                                 sides: scene.surfaceSides(at: probe),
                                 potential: scene.potential(at: probe),
                                 potentialUnit: scene.model.potentialUnit,
                     potentialSymbol: scene.model.potentialSymbol,
                                 potentialIsRelative: scene.hasInfiniteSources)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(12)
                }
            }
        }
        .background(Color(white: 0.5, opacity: 0.06))
        .clipped()
    }

    // MARK: - Vista da una direzione

    /// Porta la camera a guardare dalla direzione `face` verso il punto osservato, con una breve animazione
    /// (distanza e punto osservato restano quelli correnti).
    private func showView(from face: CubeFace) {
        viewAnimation?.cancel()
        let start = (yaw: scene.cameraYaw, pitch: scene.cameraPitch)
        let goal = face.cameraAngles
        // Si gira lungo l'arco più breve: l'angolo di arrivo è quello equivalente più vicino a quello attuale.
        let deltaYaw = atan2(sin(goal.yaw - start.yaw), cos(goal.yaw - start.yaw))
        let steps = 20
        viewAnimation = Task { @MainActor in
            for step in 1...steps {
                try? await Task.sleep(for: .milliseconds(16))
                if Task.isCancelled { return }
                let t = Double(step) / Double(steps)
                let eased = t * t * (3 - 2 * t)
                scene.cameraYaw = start.yaw + deltaYaw * eased
                scene.cameraPitch = start.pitch + (goal.pitch - start.pitch) * eased
            }
        }
    }

    // MARK: - Interazione

    private func dragGesture(camera: Camera3D) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if dragMode == nil { scene.beginSingleTouchDrag() }
                // Gesto a più dita (spostamento o zoom) in corso: il trascinamento a un dito viene annullato.
                if scene.multiTouchSeen {
                    scene.draft = nil
                    scene.draftSurface = nil
                    scene.draftVolume = nil
                    scene.launchPreview = nil
                    dragMode = .cancelled
                    return
                }
                if dragMode == nil {
                    viewAnimation?.cancel()
                    lastDragPoint = value.startLocation
                    if let id = nearestSource(to: value.startLocation, camera: camera) {
                        dragMode = .source(id, vertical: scene.isPressed(.shift))
                    } else {
                        if scene.tool == .probe, scene.isPressed(.shift), let probe = scene.probe {
                            dragMode = .probeVertical
                            probeGrabOffset = probeHit(at: value.startLocation, camera: camera, probe: probe)
                                .map { probe.z - $0.z } ?? 0
                        } else if scene.tool == .probe, let probe = scene.probe,
                                  let screen = camera.project(probe)?.point,
                                  hypot(screen.x - value.startLocation.x, screen.y - value.startLocation.y) <= probeGrabRadius,
                                  let hit = camera.intersect(through: value.startLocation, planePoint: probe,
                                                             normal: Vec3(x: 0, y: 0, z: 1)) {
                            // Trascinare il mirino: la sonda si sposta nel piano orizzontale alla sua quota.
                            dragMode = .probeHorizontal
                            probeGrabOffsetXY = Vec3(x: probe.x - hit.x, y: probe.y - hit.y, z: 0)
                        } else if scene.tool == .probe {
                            dragMode = .background(orbiting: false)
                        } else if scene.isPressed(.command) {
                            // Con un elemento da inserire attivo, ⌘ + trascina ruota comunque la camera
                            // (senza posizionare la sonda al rilascio).
                            dragMode = .background(orbiting: true)
                        } else {
                            dragMode = .create
                        }
                    }
                }
                switch dragMode {
                case .create:
                    if scene.tool == .positive || scene.tool == .negative {
                        // Mostra dove cadrà la carica (punto della griglia più vicino).
                        scene.snapMarker = snapStep(camera) == nil ? nil : groundPoint(value.startLocation, camera: camera)
                    } else if scene.tool.isLineTool {
                        scene.draft = draftShape(from: value.startLocation, to: value.location, camera: camera)
                    } else if scene.tool.isSurfaceTool {
                        scene.draftSurface = draftSurface(from: value.startLocation, to: value.location, camera: camera)
                    } else if scene.tool.isVolumeTool {
                        scene.draftVolume = draftVolume(from: value.startLocation, to: value.location, camera: camera)
                    } else if scene.tool == .testCharge, let a = exactGroundPoint(value.startLocation, camera: camera),
                              let b = exactGroundPoint(value.location, camera: camera) {
                        scene.launchPreview = (a, b)
                    }
                case .source(let id, let vertical):
                    moveSource(id, vertical: vertical, to: value.location, camera: camera)
                case .probeVertical:
                    moveProbeVertically(to: value.location, camera: camera)
                case .probeHorizontal:
                    if let current = scene.probe,
                       let hit = camera.intersect(through: value.location, planePoint: current, normal: Vec3(x: 0, y: 0, z: 1)) {
                        scene.probe = Vec3(x: hit.x + probeGrabOffsetXY.x, y: hit.y + probeGrabOffsetXY.y, z: current.z)
                    }
                case .background(let orbiting):
                    let moved = hypot(value.location.x - value.startLocation.x,
                                      value.location.y - value.startLocation.y)
                    if orbiting || moved > clickThreshold {
                        dragMode = .background(orbiting: true)
                        // Trascinare a destra/in basso porta la camera a sinistra/in alto: la scena sembra seguire il mouse.
                        scene.cameraYaw -= Double(value.location.x - lastDragPoint.x) * orbitSpeed
                        scene.cameraPitch = min(max(scene.cameraPitch
                                                    + Double(value.location.y - lastDragPoint.y) * orbitSpeed,
                                                    -1.45), 1.45)
                    }
                case .cancelled, nil:
                    break
                }
                lastDragPoint = value.location
            }
            .onEnded { value in
                if scene.multiTouchSeen || dragMode == .cancelled {
                    scene.snapMarker = nil
                    scene.draft = nil
                    scene.draftSurface = nil
                    scene.draftVolume = nil
                    scene.launchPreview = nil
                    dragMode = nil
                    return
                }
                // Un click senza trascinamento sullo sfondo posiziona la sonda.
                if case .background(let orbiting) = dragMode, !orbiting {
                    setProbe(at: value.location, camera: camera)
                }
                if dragMode == .create {
                    finishCreation(from: value.startLocation, to: value.location, camera: camera)
                }
                scene.snapMarker = nil
                scene.draft = nil
                scene.draftSurface = nil
                scene.draftVolume = nil
                scene.launchPreview = nil
                dragMode = nil
            }
    }

    /// Come `groundPoint`, ma senza aggancio alla griglia (per il lancio della carica di prova).
    private func exactGroundPoint(_ location: CGPoint, camera: Camera3D) -> Vec3? {
        camera.intersect(through: location, planePoint: Vec3(x: 0, y: 0, z: scene.probeHeight),
                         normal: Vec3(x: 0, y: 0, z: 1))
    }

    /// Passo di aggancio in metri (nil = disattivato); in automatico è quello della griglia a terra disegnata.
    private func snapStep(_ camera: Camera3D) -> Double? {
        scene.snapStep(automatic: niceStep(camera.distance / 30))
    }

    /// Punto del piano orizzontale alla quota della sonda sotto `location`, con x e y agganciati alla griglia.
    private func groundPoint(_ location: CGPoint, camera: Camera3D) -> Vec3? {
        let planePoint = Vec3(x: 0, y: 0, z: scene.probeHeight)
        guard let hit = camera.intersect(through: location, planePoint: planePoint, normal: Vec3(x: 0, y: 0, z: 1))
        else { return nil }
        return FieldScene.snap(hit, axes: [.x, .y], step: snapStep(camera))
    }

    /// Anteprima della distribuzione che lo strumento attivo crea trascinando da `start` a `end`.
    private func draftShape(from start: CGPoint, to end: CGPoint, camera: Camera3D) -> LineCharge? {
        guard let a = groundPoint(start, camera: camera), let b = groundPoint(end, camera: camera) else { return nil }
        return scene.lineCharge(for: scene.tool, from: a, to: b, ringNormal: Vec3(x: 0, y: 0, z: 1),
                                negative: scene.isPressed(.option), step: snapStep(camera))
    }

    /// Anteprima della superficie che lo strumento attivo crea trascinando da `start` a `end`
    /// (sul piano orizzontale alla quota della sonda, con normale z).
    private func draftSurface(from start: CGPoint, to end: CGPoint, camera: Camera3D) -> SurfaceCharge? {
        guard let a = groundPoint(start, camera: camera), let b = groundPoint(end, camera: camera) else { return nil }
        return scene.surfaceCharge(for: scene.tool, from: a, to: b, normal: Vec3(x: 0, y: 0, z: 1),
                                   negative: scene.isPressed(.option), step: snapStep(camera))
    }

    /// Anteprima del volume che lo strumento attivo crea trascinando da `start` a `end`
    /// (sul piano orizzontale alla quota della sonda, con normale z).
    private func draftVolume(from start: CGPoint, to end: CGPoint, camera: Camera3D) -> VolumeCharge? {
        guard let a = groundPoint(start, camera: camera), let b = groundPoint(end, camera: camera) else { return nil }
        return scene.volumeCharge(for: scene.tool, from: a, to: b, normal: Vec3(x: 0, y: 0, z: 1),
                                  negative: scene.isPressed(.option), step: snapStep(camera))
    }

    /// Fine del gesto con uno strumento di inserimento: aggiunge la carica o la distribuzione.
    private func finishCreation(from start: CGPoint, to end: CGPoint, camera: Camera3D) {
        switch scene.tool {
        case .probe:
            break
        case .positive, .negative:
            if let p = groundPoint(start, camera: camera) {
                scene.addSource(at: p, sign: scene.tool == .positive ? 1 : -1)
            }
        case .segment, .ring, .infiniteLine:
            if let line = draftShape(from: start, to: end, camera: camera) {
                scene.lineCharges.append(line)
            }
        case .rectangle, .disc, .sphere, .torus:
            if let surface = draftSurface(from: start, to: end, camera: camera) {
                scene.surfaceCharges.append(surface)
            }
        case .ball, .box, .torusVolume:
            if let volume = draftVolume(from: start, to: end, camera: camera) {
                scene.volumeCharges.append(volume)
            }
        case .testCharge:
            // Parte dal punto del click, con la velocità data dal trascinamento (nel piano orizzontale).
            if let a = exactGroundPoint(start, camera: camera), let b = exactGroundPoint(end, camera: camera) {
                scene.placeParticle(at: a, drag: b - a)
            }
        }
    }

    /// Sposta una carica: nel piano orizzontale alla sua quota, oppure (con ⇧) solo in z
    /// su un piano verticale perpendicolare alla direzione di vista.
    private func moveSource(_ id: FieldSource.ID, vertical: Bool, to point: CGPoint, camera: Camera3D) {
        guard let index = scene.sources.firstIndex(where: { $0.id == id }) else { return }
        let current = scene.sources[index].position
        // Anche lo spostamento si aggancia alla griglia (se l'aggancio è attivo), con qualunque strumento.
        let step = snapStep(camera)
        if vertical {
            var normal = Vec3(x: camera.forward.x, y: camera.forward.y, z: 0).normalized
            if normal.length == 0 { normal = Vec3(x: 0, y: 1, z: 0) } // vista dall'alto
            if let hit = camera.intersect(through: point, planePoint: current, normal: normal) {
                scene.sources[index].position.z = FieldScene.snap(hit, axes: [.z], step: step).z
            }
        } else if let hit = camera.intersect(through: point, planePoint: current, normal: Vec3(x: 0, y: 0, z: 1)) {
            let snapped = FieldScene.snap(hit, axes: [.x, .y], step: step)
            scene.sources[index].position.x = snapped.x
            scene.sources[index].position.y = snapped.y
        }
        scene.snapMarker = step == nil ? nil : scene.sources[index].position
    }

    private func setProbe(at point: CGPoint, camera: Camera3D) {
        // Il click non è mai preciso al pixel (a 30 m un pixel vale ~12 cm): vicino all'origine del piano
        // la sonda si aggancia ad essa, dove ad esempio il campo di una distribuzione simmetrica vale esattamente 0.
        let planeOrigin = Vec3(x: 0, y: 0, z: scene.probeHeight)
        if let origin = camera.project(planeOrigin)?.point,
           hypot(origin.x - point.x, origin.y - point.y) <= snapRadius {
            scene.probe = planeOrigin
        } else if let hit = camera.intersect(through: point, planePoint: planeOrigin, normal: Vec3(x: 0, y: 0, z: 1)) {
            // Aggancio alla figura più vicina sul piano della sonda (⌥ lo esclude).
            if scene.snapsProbeToFigures, !scene.isPressed(.option),
               let snapped = scene.snapToFigures(hit, axis: .z, height: scene.probeHeight,
                                                 tolerance: 10 * camera.metersPerPixel,
                                                 focus: scene.cameraTarget, extent: scene.cameraDistance * 3) {
                scene.probe = snapped
            } else {
                scene.probe = hit
            }
        }
    }

    /// Piano verticale per la sonda, perpendicolare alla direzione di vista (come per le cariche trascinate con ⇧).
    private func probeHit(at point: CGPoint, camera: Camera3D, probe: Vec3) -> Vec3? {
        var normal = Vec3(x: camera.forward.x, y: camera.forward.y, z: 0).normalized
        if normal.length == 0 { normal = Vec3(x: 0, y: 1, z: 0) } // vista dall'alto
        return camera.intersect(through: point, planePoint: probe, normal: normal)
    }

    /// ⇧ + trascinamento con la sonda attiva: sposta la sonda in verticale (quota z). La quota diventa anche
    /// quella dei click successivi.
    private func moveProbeVertically(to point: CGPoint, camera: Camera3D) {
        guard let current = scene.probe, let hit = probeHit(at: point, camera: camera, probe: current) else { return }
        let z = hit.z + probeGrabOffset
        scene.probe = Vec3(x: current.x, y: current.y, z: z)
        scene.probeHeight = z
    }

    /// Tasto destro + trascinamento: sposta il punto osservato nel piano dello schermo.
    private func handleRightMouse(_ phase: RightMousePhase, at point: CGPoint, camera: Camera3D) {
        switch phase {
        case .began:
            rightLastPoint = point
        case .moved:
            let k = camera.metersPerPixel
            let dx = Double(point.x - rightLastPoint.x) * k
            let dy = Double(point.y - rightLastPoint.y) * k
            // La scena segue il puntatore: il punto osservato si muove in senso opposto.
            scene.cameraTarget = scene.cameraTarget - camera.right * dx + camera.up * dy
            rightLastPoint = point
        case .ended:
            break
        }
    }

    /// Zoom (`delta` > 0 avvicina) che mantiene fermo il punto sotto il puntatore.
    /// Si considera il punto del piano "di messa a fuoco" (perpendicolare alla vista, passante per il punto
    /// osservato) che appare sotto il puntatore: avvicinando la camera di un fattore f, il punto osservato
    /// si sposta verso di esso di (1 − 1/f) della distanza, e così quel punto resta nello stesso pixel.
    private func zoom(by delta: CGFloat, at point: CGPoint, viewSize: CGSize) {
        let oldDistance = scene.cameraDistance
        let newDistance = min(max(oldDistance / exp(Double(delta) * 0.05), minDistance), maxDistance)
        // Camera costruita dallo stato corrente (più eventi di rotella possono arrivare prima del ridisegno).
        let camera = Camera3D(size: viewSize, yaw: scene.cameraYaw, pitch: scene.cameraPitch,
                              distance: oldDistance, target: scene.cameraTarget)
        if let anchor = camera.intersect(through: point, planePoint: scene.cameraTarget, normal: camera.forward) {
            let factor = oldDistance / newDistance
            scene.cameraTarget = scene.cameraTarget + (anchor - scene.cameraTarget) * (1 - 1 / factor)
        }
        scene.cameraDistance = newDistance
    }

    private func screenRadius(depth: Double, camera: Camera3D) -> CGFloat {
        // Il raggio fisico si riduce con lo zoom, così a forte ingrandimento la sfera non nasconde le linee attorno ad essa.
        let worldRadius = min(sourceWorldRadius, camera.distance * 0.02)
        return CGFloat(min(max(camera.focal * worldRadius / depth, 7), 40))
    }

    /// Carica sotto il puntatore (la più vicina alla camera in caso di sovrapposizione).
    private func nearestSource(to point: CGPoint, camera: Camera3D) -> FieldSource.ID? {
        scene.drawnSources
            .compactMap { source -> (id: FieldSource.ID, depth: Double)? in
                guard let projected = camera.project(source.position) else { return nil }
                let reach = max(screenRadius(depth: projected.depth, camera: camera) + 4, 16)
                let distance = hypot(projected.point.x - point.x, projected.point.y - point.y)
                return distance <= reach ? (source.id, projected.depth) : nil
            }
            .min { $0.depth < $1.depth }?
            .id
    }

    // MARK: - Disegno

    private func draw(in context: inout GraphicsContext, camera: Camera3D, time: Double = 0) {
        guard camera.focal > 0 else { return }
        drawGroundGrid(in: &context, camera: camera)

        let bounds = scene.spatialBounds
        let lengthScale = bounds.max.x - bounds.min.x
        // Solo le linee del piano della sonda: si usa il tracciamento piano (quello della vista 2D xy) a quota z della sonda.
        let planeOnly = scene.showsPlaneLinesOnly
        let planeHeight = scene.probeHeight
        var traceBounds = bounds
        if planeOnly {
            // La coordinata normale al piano non limita il tracciamento (come nella vista 2D).
            traceBounds.min.z = -1e9
            traceBounds.max.z = 1e9
        }
        let key = FieldLineCache.Key(sources: scene.activeSources,
                                     lineCharges: scene.activeLineCharges,
                                     surfaceCharges: scene.activeSurfaceCharges, volumeCharges: scene.activeVolumeCharges,
                                     sliceHeight: planeOnly ? planeHeight : 0,
                                     modelName: scene.model.name,
                                     linesForLargestSource: scene.linesForLargestSource,
                                     planeNormal: planeOnly ? .z : nil,
                                     lengthScale: lengthScale,
                                     bounds: traceBounds)
        let lines = cache.lines(for: key) {
            var tracer = FieldLineTracer(model: scene.model, sources: scene.activeSources,
                                         lineCharges: scene.activeLineCharges,
                                         surfaceCharges: scene.activeSurfaceCharges, volumeCharges: scene.activeVolumeCharges,
                                         bounds: traceBounds)
            tracer.lengthScale = lengthScale
            tracer.linesForLargestSource = scene.linesForLargestSource
            guard planeOnly else { return tracer.lines() }
            tracer.planeNormal = .z
            tracer.sliceHeight = planeHeight
            // Le linee piane nascono alla quota delle loro sorgenti: si portano tutte sul piano scelto.
            return tracer.lines().map { line in
                var flat = line
                flat.points = line.points.map { Vec3(x: $0.x, y: $0.y, z: planeHeight) }
                return flat
            }
        }
        drawSnapPoints(in: &context, camera: camera)
        if scene.showsFieldLines {
            for line in lines {
                drawLine(line, in: &context, camera: camera)
            }
        }
        let animation = AnimationDrawing(scene: scene, project: { camera.project($0)?.point },
                                         flowSpacing: camera.distance / 18)
        if scene.showsFlow {
            let flow = flowCache.render(lines: lines, fieldDependent: scene.flowFieldDependent,
                                        spacing: animation.flowSpacing) { scene.field(at: $0).length }
            animation.drawFlow(data: flow.0, timings: flow.1, time: time, in: &context)
        }
        animation.drawPath(in: &context)

        // Linea di campo che passa per il punto sondato, in evidenza (solo se la sonda è nella finestra).
        if let probe = scene.probe, let probeLine = probeLine(through: probe, bounds: bounds, camera: camera) {
            drawLine(probeLine, in: &context, camera: camera, color: .orange)
        }

        for line in scene.drawnLineCharges {
            drawLineCharge(line, in: &context, camera: camera)
        }
        // Dalla più lontana alla più vicina, così le superfici trasparenti si sovrappongono nell'ordine giusto.
        let orderedSurfaces = scene.drawnSurfaceCharges.sorted {
            camera.depth(of: $0.closestPoint(to: scene.cameraTarget)) > camera.depth(of: $1.closestPoint(to: scene.cameraTarget))
        }
        for surface in orderedSurfaces {
            drawSurface(surface, in: &context, camera: camera)
        }
        let orderedVolumes = scene.drawnVolumeCharges.sorted {
            camera.depth(of: $0.orderingPoint(focus: scene.cameraTarget)) > camera.depth(of: $1.orderingPoint(focus: scene.cameraTarget))
        }
        for volume in orderedVolumes {
            drawVolume(volume, in: &context, camera: camera)
        }
        if let draft = scene.draft {
            drawLineCharge(draft, in: &context, camera: camera, dashed: true)
        }
        if let draft = scene.draftSurface {
            drawSurface(draft, in: &context, camera: camera, dashed: true)
        }
        if let draft = scene.draftVolume {
            drawVolume(draft, in: &context, camera: camera, dashed: true)
        }

        if let display = scene.orbitalDisplay {
            if scene.orbitalStyle == .continuous {
                struct Key: Hashable {
                    var id: UUID; var width: Double; var height: Double
                    var yaw: Double; var pitch: Double; var distance: Double; var target: Vec3
                }
                let key = Key(id: display.id, width: Double(camera.size.width), height: Double(camera.size.height),
                              yaw: scene.cameraYaw, pitch: scene.cameraPitch, distance: camera.distance,
                              target: scene.cameraTarget)
                _ = orbitalRefreshTick   // si ridisegna quando l'immagine definitiva è pronta
                // Immagine definitiva se già pronta; altrimenti un'anteprima grossolana (veloce) mentre la
                // definitiva si calcola in background, con una breve attesa per non accumulare calcoli durante lo zoom.
                var image = orbitalFine.image(for: key)
                if image == nil {
                    image = orbitalCache.image(for: key) {
                        display.continuousImage(camera: camera, viewRadius: camera.position.length,
                                                cell: 20, pointStride: 8)
                    }
                    let viewRadius = camera.position.length
                    let snapshot = camera
                    orbitalFine.request(key: key) {
                        display.continuousImage(camera: snapshot, viewRadius: viewRadius)
                    } completion: {
                        orbitalRefreshTick += 1
                    }
                }
                if let image {
                    context.draw(Image(decorative: image, scale: 1),
                                 in: CGRect(origin: .zero, size: camera.size))
                }
            } else {
                display.drawCloud(in: &context, viewRadius: camera.position.length) { camera.project($0)?.point }
            }
        }

        // Dalla più lontana alla più vicina, così le sfere vicine coprono quelle lontane.
        let visible = scene.drawnSources
            .compactMap { source in camera.project(source.position).map { (source: source, projected: $0) } }
            .sorted { $0.projected.depth > $1.projected.depth }
        for item in visible {
            drawSource(item.source, projected: item.projected, in: &context, camera: camera)
        }

        if let probe = scene.probe {
            drawProbe(at: probe, in: &context, camera: camera)
        }
        animation.drawParticle(in: &context)
        animation.drawLaunchPreview(in: &context)
        animation.drawAtom(in: &context)
        if let marker = scene.snapMarker, let p = camera.project(marker)?.point {
            context.stroke(Path(ellipseIn: CGRect(x: p.x - 9, y: p.y - 9, width: 18, height: 18)),
                           with: .color(.accentColor), lineWidth: 2)
            let label = Text("x = \(String(format: "%.4g", marker.x))   y = \(String(format: "%.4g", marker.y))   z = \(String(format: "%.4g", marker.z)) m")
                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                .foregroundStyle(Color.accentColor)
            context.draw(label, at: CGPoint(x: p.x + 14, y: p.y - 14), anchor: .leading)
        }
    }

    /// Punti di aggancio sul piano alla quota della sonda, attorno al punto osservato: visibili con uno strumento
    /// di inserimento attivo e mentre si sposta una carica.
    private func drawSnapPoints(in context: inout GraphicsContext, camera: Camera3D) {
        guard scene.tool != .probe || { if case .source = dragMode { return true } else { return false } }(),
              let step = snapStep(camera) else { return }
        let reach = 15
        let cx = Int((scene.cameraTarget.x / step).rounded()), cy = Int((scene.cameraTarget.y / step).rounded())
        var path = Path()
        for i in (cx - reach)...(cx + reach) {
            for j in (cy - reach)...(cy + reach) {
                let p = Vec3(x: Double(i) * step, y: Double(j) * step, z: scene.probeHeight)
                if let screen = camera.project(p)?.point {
                    path.addEllipse(in: CGRect(x: screen.x - 1.5, y: screen.y - 1.5, width: 3, height: 3))
                }
            }
        }
        context.fill(path, with: .color(.secondary.opacity(0.6)))
    }

    /// Distribuzione lineare di carica: rossa se positiva, blu se negativa (tratti ritagliati sul piano vicino).
    private func drawLineCharge(_ line: LineCharge, in context: inout GraphicsContext, camera: Camera3D,
                                dashed: Bool = false) {
        let points = line.outline(focus: scene.cameraTarget, extent: scene.cameraDistance * 5)
        var path = Path()
        for (a, b) in zip(points, points.dropFirst()) {
            guard let (pa, pb) = camera.projectSegment(a, b) else { continue }
            path.move(to: pa)
            path.addLine(to: pb)
        }
        context.stroke(path, with: .color(chargeColor(line.density, enabled: line.isEnabled, gravitational: scene.fieldKind == .gravitational).opacity(0.85)),
                       style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round,
                                          dash: dashed ? [8, 6] : []))
    }

    /// Poligono ritagliato sul piano vicino della camera (Sutherland-Hodgman), così le superfici che
    /// passano dietro l'osservatore non si deformano.
    private func clippedToNearPlane(_ polygon: [Vec3], camera: Camera3D) -> [Vec3] {
        var result: [Vec3] = []
        for index in polygon.indices {
            let a = polygon[index], b = polygon[(index + 1) % polygon.count]
            let da = camera.depth(of: a) - camera.nearPlane
            let db = camera.depth(of: b) - camera.nearPlane
            if da >= 0 { result.append(a) }
            if (da >= 0) != (db >= 0) { result.append(a + (b - a) * (da / (da - db))) }
        }
        return result
    }

    /// Riempimento trasparente della superficie: poligono per piano, rettangolo e disco; per il guscio sferico
    /// un cerchio con gradiente radiale (più trasparente al centro) che dà l'idea del volume.
    private func fillSurface(_ surface: SurfaceCharge, in context: inout GraphicsContext, camera: Camera3D) {
        let color: Color = chargeColor(surface.density, enabled: surface.isEnabled, gravitational: scene.fieldKind == .gravitational)
        if surface.shape == .sphere {
            guard let projected = camera.project(surface.center) else { return }
            let radius = abs(surface.radius)
            // Dentro il guscio la camera non ne vede il contorno: nessun riempimento.
            guard projected.depth > radius * 1.001 else { return }
            let screenRadius = camera.focal * radius / (projected.depth * projected.depth - radius * radius).squareRoot()
            guard screenRadius.isFinite, screenRadius < 20000 else { return }
            let rect = CGRect(x: projected.point.x - screenRadius, y: projected.point.y - screenRadius,
                              width: screenRadius * 2, height: screenRadius * 2)
            let gradient = Gradient(colors: [color.opacity(0.06), color.opacity(0.28)])
            context.fill(Path(ellipseIn: rect),
                         with: .radialGradient(gradient,
                                               center: CGPoint(x: projected.point.x - screenRadius * 0.25,
                                                               y: projected.point.y - screenRadius * 0.25),
                                               startRadius: 0, endRadius: screenRadius * 1.3))
            return
        }
        if surface.shape == .torus {
            // Maglia di quadrilateri molto trasparenti: dove se ne sovrappongono di più il colore si addensa.
            for quad in surface.meshQuads() {
                let points = clippedToNearPlane(quad, camera: camera).compactMap { camera.project($0)?.point }
                guard points.count >= 3 else { continue }
                var path = Path()
                path.move(to: points[0])
                for point in points.dropFirst() { path.addLine(to: point) }
                path.closeSubpath()
                context.fill(path, with: .color(color.opacity(0.07)))
            }
            return
        }
        guard let polygon = surface.fillPolygon(focus: scene.cameraTarget, extent: scene.cameraDistance * 3) else { return }
        let clipped = clippedToNearPlane(polygon, camera: camera)
        let points = clipped.compactMap { camera.project($0)?.point }
        guard points.count >= 3 else { return }
        var path = Path()
        path.move(to: points[0])
        for point in points.dropFirst() { path.addLine(to: point) }
        path.closeSubpath()
        context.fill(path, with: .color(color.opacity(0.2)))
    }

    /// Distribuzione superficiale: riempimento trasparente e reticolo di linee sottili,
    /// rosso se positiva e blu se negativa.
    private func drawSurface(_ surface: SurfaceCharge, in context: inout GraphicsContext, camera: Camera3D,
                             dashed: Bool = false) {
        fillSurface(surface, in: &context, camera: camera)
        var path = Path()
        for outline in surface.outlines(focus: scene.cameraTarget, extent: scene.cameraDistance * 3) {
            for (a, b) in zip(outline, outline.dropFirst()) {
                guard let (pa, pb) = camera.projectSegment(a, b) else { continue }
                path.move(to: pa)
                path.addLine(to: pb)
            }
        }
        context.stroke(path, with: .color(chargeColor(surface.density, enabled: surface.isEnabled, gravitational: scene.fieldKind == .gravitational).opacity(0.75)),
                       style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round,
                                          dash: dashed ? [8, 6] : []))
    }

    /// Distribuzione volumica: facce trasparenti (la sfera come cerchio con gradiente, più pieno di quello del guscio)
    /// e spigoli, rossi se la densità è positiva e blu se negativa.
    private func drawVolume(_ volume: VolumeCharge, in context: inout GraphicsContext, camera: Camera3D,
                            dashed: Bool = false) {
        let color: Color = chargeColor(volume.density, enabled: volume.isEnabled, gravitational: scene.fieldKind == .gravitational)
        let extent = scene.cameraDistance * 3
        if volume.shape == .ball {
            let radius = abs(volume.radius)
            // Con la camera dentro la sfera il contorno non si vede: nessun riempimento.
            if let projected = camera.project(volume.center), projected.depth > radius * 1.001 {
                let screenRadius = camera.focal * radius / (projected.depth * projected.depth - radius * radius).squareRoot()
                if screenRadius.isFinite, screenRadius < 20000 {
                    let rect = CGRect(x: projected.point.x - screenRadius, y: projected.point.y - screenRadius,
                                      width: screenRadius * 2, height: screenRadius * 2)
                    let gradient = Gradient(colors: [color.opacity(0.18), color.opacity(0.38)])
                    context.fill(Path(ellipseIn: rect),
                                 with: .radialGradient(gradient,
                                                       center: CGPoint(x: projected.point.x - screenRadius * 0.25,
                                                                       y: projected.point.y - screenRadius * 0.25),
                                                       startRadius: 0, endRadius: screenRadius * 1.3))
                }
            }
        }
        for face in volume.facePolygons(focus: scene.cameraTarget, extent: extent) {
            let points = clippedToNearPlane(face, camera: camera).compactMap { camera.project($0)?.point }
            guard points.count >= 3 else { continue }
            var path = Path()
            path.move(to: points[0])
            for point in points.dropFirst() { path.addLine(to: point) }
            path.closeSubpath()
            context.fill(path, with: .color(color.opacity(0.1)))
        }
        var path = Path()
        for outline in volume.outlines(focus: scene.cameraTarget, extent: extent) {
            for (a, b) in zip(outline, outline.dropFirst()) {
                guard let (pa, pb) = camera.projectSegment(a, b) else { continue }
                path.move(to: pa)
                path.addLine(to: pb)
            }
        }
        context.stroke(path, with: .color(color.opacity(0.75)),
                       style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round,
                                          dash: dashed ? [8, 6] : []))
    }

    private func isOnScreen(_ point: CGPoint, camera: Camera3D) -> Bool {
        point.x >= 0 && point.x <= camera.size.width && point.y >= 0 && point.y <= camera.size.height
    }

    /// Linea di campo per il punto sondato, limitata alla finestra: nil se la sonda è fuori dalla finestra
    /// o dietro la camera (allora non si traccia nulla); altrimenti si traccia solo il tratto fino al bordo
    /// dello schermo, con passo proporzionale alla larghezza visibile alla profondità della sonda,
    /// quindi a costo contenuto a qualunque zoom.
    private func probeLine(through probe: Vec3, bounds: WorldBox, camera: Camera3D) -> FieldLine? {
        guard let projected = camera.project(probe), isOnScreen(projected.point, camera: camera) else { return nil }
        var tracer = FieldLineTracer(model: scene.model, sources: scene.activeSources,
                                     lineCharges: scene.activeLineCharges,
                                     surfaceCharges: scene.activeSurfaceCharges, volumeCharges: scene.activeVolumeCharges, bounds: bounds)
        tracer.lengthScale = projected.depth * Double(camera.size.width) / camera.focal
        tracer.stopWhen = { point in
            // Fuori dallo schermo o dietro la camera: la linea finisce qui.
            guard let screen = camera.project(point)?.point else { return true }
            return !isOnScreen(screen, camera: camera)
        }
        return tracer.line(through: probe)
    }

    /// Griglia sul piano z = 0 con gli assi x (rosso), y (verde) e z (blu).
    /// Il passo si adatta alla distanza della camera (da cm a centinaia di metri) e la griglia
    /// è centrata sul punto osservato, così resta visibile a qualunque ingrandimento.
    private func drawGroundGrid(in context: inout GraphicsContext, camera: Camera3D) {
        let step = niceStep(camera.distance / 30)
        let extent = step * 10
        let cx = (scene.cameraTarget.x / step).rounded() * step
        let cy = (scene.cameraTarget.y / step).rounded() * step
        var grid = Path()
        for i in -10...10 {
            let t = Double(i) * step
            if let (a, b) = camera.projectSegment(Vec3(x: cx - extent, y: cy + t, z: 0),
                                                  Vec3(x: cx + extent, y: cy + t, z: 0)) {
                grid.move(to: a); grid.addLine(to: b)
            }
            if let (a, b) = camera.projectSegment(Vec3(x: cx + t, y: cy - extent, z: 0),
                                                  Vec3(x: cx + t, y: cy + extent, z: 0)) {
                grid.move(to: a); grid.addLine(to: b)
            }
        }
        context.stroke(grid, with: .color(.secondary.opacity(0.25)), lineWidth: 0.5)

        drawAxes(in: &context, camera: camera, gridStep: step, extent: extent)
    }

    /// Assi cartesiani: la metà positiva è piena e termina con una freccia e l'etichetta «+x», «+y», «+z»;
    /// la metà negativa è tratteggiata. Gli assi sono lunghi abbastanza da restare visibili anche lontano dall'origine.
    /// Con `showAxisValues` si scrivono sulle tacche le distanze dall'origine, in metri.
    private func drawAxes(in context: inout GraphicsContext, camera: Camera3D, gridStep: Double, extent: Double) {
        let target = scene.cameraTarget
        let reach = extent + max(abs(target.x), abs(target.y), abs(target.z))

        for axis in Axis.allCases {
            let color = axisColor(axis)
            let unit = Vec3.unit(axis)

            if let (a, b) = camera.projectSegment(.zero, unit * reach) {
                var positive = Path()
                positive.move(to: a); positive.addLine(to: b)
                context.stroke(positive, with: .color(color.opacity(0.85)), lineWidth: 1.5)
            }
            if let (a, b) = camera.projectSegment(.zero, unit * -reach) {
                var negative = Path()
                negative.move(to: a); negative.addLine(to: b)
                context.stroke(negative, with: .color(color.opacity(0.45)),
                               style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }

            // Freccia ed etichetta sul verso positivo (l'asse z è più corto: è verticale e prospettivamente lungo).
            let arrowAt = axis == .z ? extent / 2 : extent
            if let tip = camera.project(unit * arrowAt), let base = camera.project(unit * (arrowAt * 0.9)) {
                drawArrowHead(at: tip.point, from: base.point, to: tip.point, size: 10, color: color, in: &context)
                // Etichetta oltre la punta, lungo la direzione dell'asse sullo schermo.
                var dx = tip.point.x - base.point.x, dy = tip.point.y - base.point.y
                let length = hypot(dx, dy)
                if length > 0.5 { dx /= length; dy /= length } else { dx = 0; dy = -1 }
                context.draw(Text("+\(axis.name)").font(.system(size: 13, weight: .bold)).foregroundStyle(color),
                             at: CGPoint(x: tip.point.x + dx * 14, y: tip.point.y + dy * 14))
            }
        }

        guard scene.showAxisValues else { return }
        // Tacche ogni 2 passi di griglia, attorno alla posizione del punto osservato lungo ciascun asse.
        let tickStep = gridStep * 2
        for axis in Axis.allCases {
            let color = axisColor(axis)
            let unit = Vec3.unit(axis)
            let middle = Int((target[axis] / tickStep).rounded())
            for i in (middle - 6)...(middle + 6) {
                // Lo 0 è comune ai tre assi: lo si scrive una volta sola.
                if i == 0 && axis != .x { continue }
                let value = Double(i) * tickStep
                guard let p = camera.project(unit * value)?.point,
                      p.x > -20, p.x < camera.size.width + 20, p.y > -20, p.y < camera.size.height + 20
                else { continue }
                context.fill(Path(ellipseIn: CGRect(x: p.x - 2.5, y: p.y - 2.5, width: 5, height: 5)),
                             with: .color(color))
                context.draw(Text(compactNumber(value)).font(.system(size: 10).monospacedDigit())
                                .foregroundStyle(color),
                             at: CGPoint(x: p.x + 5, y: p.y + 4), anchor: .topLeading)
            }
        }
    }

    private func drawLine(_ line: FieldLine, in context: inout GraphicsContext, camera: Camera3D,
                          color: Color = .primary.opacity(0.7), width: CGFloat = 1) {
        guard line.points.count >= 2 else { return }
        // Ogni segmento è ritagliato sul piano vicino: a forte ingrandimento la linea arriva fino
        // al bordo dello schermo invece di interrompersi all'ultimo punto davanti alla camera.
        var path = Path()
        var needsMove = true
        for i in 1..<line.points.count {
            guard let (a, b) = camera.projectSegment(line.points[i - 1], line.points[i]) else {
                needsMove = true
                continue
            }
            // Segmento interamente fuori dallo stesso lato dello schermo: inutile (e a forte zoom può
            // avere coordinate enormi) → lo si salta.
            let w = camera.size.width + 50, h = camera.size.height + 50
            if (a.x < -50 && b.x < -50) || (a.x > w && b.x > w) || (a.y < -50 && b.y < -50) || (a.y > h && b.y > h) {
                needsMove = true
                continue
            }
            if needsMove { path.move(to: a) }
            path.addLine(to: b)
            // Se la fine è stata ritagliata, il segmento successivo deve ripartire con un nuovo `move`.
            needsMove = camera.depth(of: line.points[i]) <= camera.nearPlane
        }
        context.stroke(path, with: .color(color), lineWidth: width)

        // Freccia a metà linea, nel verso del campo.
        guard line.points.count >= 6 else { return }
        let mid = line.points.count / 2
        guard let a = camera.project(line.points[mid - 1]),
              let tip = camera.project(line.points[mid]),
              let b = camera.project(line.points[mid + 1])
        else { return }
        drawArrowHead(at: tip.point, from: a.point, to: b.point, size: 7, color: color, in: &context)
    }

    /// Punta di freccia in `tip`, orientata secondo il segmento `from` → `to` (coordinate schermo).
    private func drawArrowHead(at tip: CGPoint, from: CGPoint, to: CGPoint, size: CGFloat,
                               color: Color, in context: inout GraphicsContext) {
        let angle = atan2(to.y - from.y, to.x - from.x)
        var head = Path()
        head.move(to: tip)
        head.addLine(to: CGPoint(x: tip.x - size * cos(angle - 0.4), y: tip.y - size * sin(angle - 0.4)))
        head.addLine(to: CGPoint(x: tip.x - size * cos(angle + 0.4), y: tip.y - size * sin(angle + 0.4)))
        head.closeSubpath()
        context.fill(head, with: .color(color))
    }

    private func drawSource(_ source: FieldSource, projected: (point: CGPoint, depth: Double),
                            in context: inout GraphicsContext, camera: Camera3D) {
        let p = source.position
        // Linea tratteggiata verso il piano z = 0 e punto "ombra" a terra, per leggere la quota.
        if abs(p.z) > 0.01 {
            let ground = Vec3(x: p.x, y: p.y, z: 0)
            if let (a, b) = camera.projectSegment(p, ground) {
                var drop = Path()
                drop.move(to: a); drop.addLine(to: b)
                context.stroke(drop, with: .color(.secondary.opacity(0.6)),
                               style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }
            if let g = camera.project(ground) {
                let dot = CGRect(x: g.point.x - 3, y: g.point.y - 3, width: 6, height: 6)
                context.fill(Path(ellipseIn: dot), with: .color(.secondary.opacity(0.6)))
            }
        }

        let radius = screenRadius(depth: projected.depth, camera: camera)
        let center = projected.point
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        let base: Color = chargeColor(source.strength, enabled: source.isEnabled, gravitational: scene.fieldKind == .gravitational)
        // Sfera: gradiente radiale con riflesso in alto a sinistra.
        let shading = GraphicsContext.Shading.radialGradient(
            Gradient(colors: [.white.opacity(0.95), base, base.opacity(0.75)]),
            center: CGPoint(x: center.x - radius * 0.35, y: center.y - radius * 0.35),
            startRadius: 0,
            endRadius: radius * 1.6)
        context.fill(Path(ellipseIn: rect), with: shading)
        context.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.8)), lineWidth: 1)
        let symbol = Text(scene.fieldKind == .gravitational ? "m" : source.strength >= 0 ? "+" : "−")
            .font(.system(size: max(10, radius * 1.1), weight: .bold))
            .foregroundStyle(.white)
        context.draw(symbol, at: center)
    }

    /// Mirino nel punto sondato, con una freccia nella direzione del campo (anche verticale).
    private func drawProbe(at p: Vec3, in context: inout GraphicsContext, camera: Camera3D) {
        guard let center = camera.project(p)?.point else { return }
        let field = scene.field(at: p)
        if field.length.isFinite, field.length > 0 {
            // Lunghezza proporzionale allo zoom: corrisponde a una lunghezza reale fissa (un decimo della
            // larghezza della vista iniziale) alla profondità della sonda, quindi cresce avvicinandosi.
            // La direzione è quella del campo proiettata sullo schermo, così la prospettiva non la accorcia.
            let depth = max(camera.depth(of: p), 0.01)
            let step = depth / camera.focal * 10
            if let a = camera.project(p)?.point,
               let tip = camera.project(p + field.normalized * step)?.point,
               hypot(tip.x - a.x, tip.y - a.y) > 0.01 {
                let pixels = min(max(FieldScene.defaultViewWidth / 15 * camera.focal / depth, 20), 300)
                let k = pixels / hypot(tip.x - a.x, tip.y - a.y)
                let b = CGPoint(x: a.x + (tip.x - a.x) * k, y: a.y + (tip.y - a.y) * k)
                var arrow = Path()
                arrow.move(to: a); arrow.addLine(to: b)
                context.stroke(arrow, with: .color(.blue),
                               style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                drawArrowHead(at: b, from: a, to: b, size: 9, color: .blue, in: &context)
            }
        }
        let marker = CGRect(x: center.x - 4, y: center.y - 4, width: 8, height: 8)
        context.fill(Path(ellipseIn: marker), with: .color(.orange))
        context.stroke(Path(ellipseIn: marker), with: .color(.white), lineWidth: 1.5)
    }
}


#Preview("3D – orbitali dell'azoto") {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.setUpOrbitals(z: 7, selection: .atom, synchronous: true)
    return FieldCanvas3DView(scene: scene).frame(width: 640, height: 480)
}

#Preview("3D – orbitale 3d (z²), colorazione continua") {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.showsFieldLines = false
    scene.setUpOrbitals(z: 1, selection: .single(Orbital(n: 3, angular: .dz2)), synchronous: true)
    return FieldCanvas3DView(scene: scene).frame(width: 640, height: 480)
}

#Preview("3D – dentro l'atomo di azoto (zoom)") {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.showsFieldLines = false
    scene.setUpOrbitals(z: 7, selection: .atom, synchronous: true)
    scene.cameraDistance = 2 * OrbitalDisplay.bohrRadius
    return FieldCanvas3DView(scene: scene).frame(width: 640, height: 480)
}

private func manganesePreview(distance fraction: Double?) -> some View {
    let scene = FieldScene()
    scene.viewMode = .spatial
    scene.showsFieldLines = false
    scene.setUpOrbitals(z: 25, selection: .atom, synchronous: true)
    if let fraction, let display = scene.orbitalDisplay {
        scene.cameraDistance = fraction * display.extent * OrbitalDisplay.bohrRadius
    }
    return FieldCanvas3DView(scene: scene).frame(width: 640, height: 480)
}

#Preview("3D – manganese, vista iniziale") { manganesePreview(distance: nil) }
#Preview("3D – manganese, zoom 0,3 E") { manganesePreview(distance: 0.3) }
#Preview("3D – manganese, zoom 0,08 E") { manganesePreview(distance: 0.08) }
#Preview("3D – manganese, zoom 0,02 E") { manganesePreview(distance: 0.02) }
