//
//  FieldCanvasView.swift
//  FieldDesigner
//

import SwiftUI

#Preview("2D – piano xz con cariche su piani diversi") {
    let scene = FieldScene()
    scene.projectionPlane = .xz
    scene.sources = [FieldSource(position: Vec3(x: -3, y: 0, z: 2), strength: 1e-6),
                     FieldSource(position: Vec3(x: 3, y: 4, z: -2), strength: -1e-6)]
    scene.probe = .zero
    return FieldCanvasView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("2D – Terra e Luna da tabella (campo gravitazionale)") {
    let scene = FieldScene()
    scene.switchField(to: .gravitational)
    let bodies = ReferenceTables.gravitationalGroups
    scene.addReferenceBall(bodies[0].objects[3])      // Terra
    scene.viewWidth = 1e9
    scene.viewCenter = Vec3(x: 1.5e8, y: 0, z: 0)
    scene.sources = [FieldSource(position: Vec3(x: 3.844e8, y: 0, z: 0), strength: bodies[1].objects[0].mass)]
    scene.probe = Vec3(x: 1.5e8, y: 1e8, z: 0)
    return FieldCanvasView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("2D – orbita circolare preparata dal calcolo") {
    let scene = FieldScene()
    scene.switchField(to: .gravitational)
    scene.setUpOrbit(OrbitCalculation.standard(for: .gravitational), run: false)
    return FieldCanvasView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("2D – orbita elettrone-protone preparata dal calcolo") {
    let scene = FieldScene()
    scene.setUpOrbit(OrbitCalculation.standard(for: .electric), run: false)
    return FieldCanvasView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("2D – protone ed elettrone da tabella, vista predefinita") {
    let scene = FieldScene()
    scene.addReferencePoint(ReferenceTables.electricGroups[0].objects[3])
    scene.addReferencePoint(ReferenceTables.electricGroups[0].objects[0])
    return FieldCanvasView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("2D – atomo di litio (3 elettroni)") {
    let scene = FieldScene()
    scene.setUpAtom(z: 3, electrons: 3, run: false)
    if var atom = scene.atom {
        for _ in 0..<60 { AtomModel.advance(&atom, by: 0.5) }
        scene.atom = atom
    }
    return FieldCanvasView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("2D – Terra da tabella, vista adattata") {
    let scene = FieldScene()
    scene.switchField(to: .gravitational)
    scene.addReferenceBall(ReferenceTables.gravitationalGroups[0].objects[3])      // Terra
    return FieldCanvasView(scene: scene)
        .frame(width: 640, height: 480)
}

#Preview("2D – sorgenti disattivate") {
    let scene = FieldScene()
    scene.sources = [FieldSource(position: Vec3(x: -3, y: 0, z: 0), strength: 1e-6),
                     FieldSource(position: Vec3(x: 3, y: 0, z: 0), strength: -1e-6)]
    scene.sources[1].isEnabled = false
    scene.surfaceCharges = [SurfaceCharge(shape: .sphere, center: Vec3(x: 0, y: 4, z: 0), radius: 1.5, density: 1e-6)]
    scene.surfaceCharges[0].isEnabled = false
    scene.lineCharges = [LineCharge(shape: .segment, start: Vec3(x: -2, y: -3, z: 0), end: Vec3(x: 2, y: -3, z: 0), density: 1e-6)]
    scene.lineCharges[0].isEnabled = false
    return FieldCanvasView(scene: scene).frame(width: 640, height: 480)
}

#Preview("2D – toro con asse z, piano xz") {
    let scene = FieldScene()
    scene.projectionPlane = .xz
    scene.surfaceCharges = [SurfaceCharge(shape: .torus, center: .zero, height: 0.8, radius: 3, density: 1e-6)]
    return FieldCanvasView(scene: scene).frame(width: 640, height: 480)
}

#Preview("2D – toro con asse z, piano xy") {
    let scene = FieldScene()
    scene.probeHeight = 0.148
    scene.surfaceCharges = [SurfaceCharge(shape: .torus, center: Vec3(x: -1, y: 4, z: 0), height: 2.0 / 3, radius: 2, density: 1e-6)]
    return FieldCanvasView(scene: scene).frame(width: 640, height: 480)
}

#Preview("2D – sezioni di volumi carichi (piano xy, z = 0,5)") {
    let scene = FieldScene()
    scene.probeHeight = 0.5
    scene.volumeCharges = [
        VolumeCharge(shape: .ball, center: Vec3(x: -4, y: 0, z: 0), radius: 1.5, density: 1e-6),
        VolumeCharge(shape: .slab, center: Vec3(x: 4, y: 0, z: 0), normal: Vec3(x: 1, y: 0, z: 0), depth: 0.4, density: -1e-6)
    ]
    return FieldCanvasView(scene: scene).frame(width: 640, height: 480)
}

#Preview("2D – animazioni: flusso, carica di prova, percorso") {
    let scene = FieldScene()
    scene.sources = [FieldSource(position: Vec3(x: -3, y: 0, z: 0), strength: 1e-6),
                     FieldSource(position: Vec3(x: 3, y: 0, z: 0), strength: -1e-6)]
    scene.showsFlow = true
    scene.flowFieldDependent = true
    scene.probePath.kind = .segment
    scene.probePath.start = Vec3(x: -8, y: 3, z: 0)
    scene.probePath.end = Vec3(x: 8, y: 3, z: 0)
    // Carica di prova ferma (in pausa) con una traccia già percorsa, solo per l'anteprima.
    var particle = TestParticle(position: Vec3(x: 0.5, y: 2, z: 0), velocity: .zero, charge: 1e-6, mass: 1e-3, damping: 0,
                                followsLines: true, trail: [], timeScale: 1, scale: 5, constrainedAxis: .z, home: .zero)
    particle.trail = (0...40).map { Vec3(x: -2 + Double($0) * 0.06, y: 0.6 + 0.04 * Double($0), z: 0) }
    particle.position = particle.trail.last ?? .zero
    particle.field = scene.field(at: particle.position)
    particle.status = .paused
    scene.particle = particle
    return FieldCanvasView(scene: scene).frame(width: 640, height: 480)
}

#Preview("2D – toro pieno con asse z, piano xz") {
    let scene = FieldScene()
    scene.projectionPlane = .xz
    scene.volumeCharges = [VolumeCharge(shape: .torus, center: Vec3(x: 0, y: 0, z: 0), height: 1, radius: 3, density: 1e-6)]
    return FieldCanvasView(scene: scene).frame(width: 640, height: 480)
}

/// Sei cariche a ±3 m sugli assi (come in "Configurazione cariche.json"): vista da +z.
#Preview("2D – 6 cariche, xy da +z (al centro: − a z=+3)") {
    let scene = FieldScene()
    scene.sources = sixChargesOnAxes()
    scene.observerOnPositiveSide = true
    return FieldCanvasView(scene: scene).frame(width: 520, height: 400)
}

#Preview("2D – 6 cariche, xy da −z (al centro: + a z=−3)") {
    let scene = FieldScene()
    scene.sources = sixChargesOnAxes()
    scene.observerOnPositiveSide = false
    return FieldCanvasView(scene: scene).frame(width: 520, height: 400)
}

private func sixChargesOnAxes() -> [FieldSource] {
    [(Vec3(x: -3, y: 0, z: 0), 1e-6), (Vec3(x: 3, y: 0, z: 0), -1e-6),
     (Vec3(x: 0, y: -3, z: 0), 1e-6), (Vec3(x: 0, y: 3, z: 0), -1e-6),
     (Vec3(x: 0, y: 0, z: -3), 1e-6), (Vec3(x: 0, y: 0, z: 3), -1e-6)]
        .map { FieldSource(position: $0.0, strength: $0.1) }
}

#Preview("2D – piano xy visto da −z (speculare)") {
    let scene = FieldScene()
    scene.observerOnPositiveSide = false
    scene.probe = Vec3(x: 1, y: 2, z: 0)
    return FieldCanvasView(scene: scene)
        .frame(width: 640, height: 480)
}

/// Colore convenzionale di un asse (lo stesso in 2D e in 3D): x rosso, y verde, z blu.
func axisColor(_ axis: Axis) -> Color {
    switch axis {
    case .x: .red
    case .y: .green
    case .z: .blue
    }
}

/// Conversione tra coordinate schermo e coordinate mondo nel piano di proiezione.
/// Asse orizzontale dello schermo = `plane.horizontal`, verticale (verso l'alto) = `plane.vertical`.
private struct ViewTransform {
    let size: CGSize
    /// Larghezza del mondo visibile, in unità mondo (metri).
    let worldWidth: Double
    /// Punto del mondo che si trova al centro della vista; contano solo le componenti del piano.
    let center: Vec3
    let plane: ProjectionPlane
    /// Vista speculare: guardando il piano dal lato opposto l'asse orizzontale cresce verso sinistra.
    let mirrored: Bool

    var scale: Double { size.width / worldWidth }

    /// +1 se l'asse orizzontale cresce verso destra, −1 se verso sinistra.
    var horizontalSign: Double { mirrored ? -1 : 1 }

    /// Porzione visibile: X = asse orizzontale del piano, Y = asse verticale.
    var worldBounds: WorldRect {
        let halfWidth = worldWidth / 2
        let halfHeight = size.height / (2 * scale)
        let u = center[plane.horizontal], v = center[plane.vertical]
        return WorldRect(minX: u - halfWidth, maxX: u + halfWidth,
                         minY: v - halfHeight, maxY: v + halfHeight)
    }

    func screenX(_ u: Double) -> CGFloat {
        size.width / 2 + horizontalSign * (u - center[plane.horizontal]) * scale
    }

    func screenY(_ v: Double) -> CGFloat {
        size.height / 2 - (v - center[plane.vertical]) * scale
    }

    func toScreen(_ p: Vec3) -> CGPoint {
        CGPoint(x: screenX(p[plane.horizontal]), y: screenY(p[plane.vertical]))
    }

    /// Punto del mondo corrispondente al punto della vista, con la coordinata normale al piano = `normalValue`.
    func toWorld(_ point: CGPoint, normalValue: Double) -> Vec3 {
        var p = Vec3.zero
        p[plane.horizontal] = center[plane.horizontal] + horizontalSign * (point.x - size.width / 2) / scale
        p[plane.vertical] = center[plane.vertical] + (size.height / 2 - point.y) / scale
        p[plane.normal] = normalValue
        return p
    }
}

/// Vista 2D: proiezione sul piano xy, xz o yz. Disegna le sorgenti e le linee di campo
/// (nel piano di ciascuna sorgente); le sorgenti si trascinano con il mouse/dito.
struct FieldCanvasView: View {
    @Bindable var scene: FieldScene
    @State private var draggedID: FieldSource.ID?
    /// True da quando inizia un trascinamento a quando finisce (la carica sotto il puntatore si decide all'inizio).
    @State private var gestureActive = false
    /// Ultima posizione del puntatore durante lo spostamento con il tasto destro.
    @State private var rightLastPoint = CGPoint.zero
    /// Linee di campo calcolate, riusate finché nulla di rilevante cambia.
    @State private var cache = FieldLineCache()
    /// Dati del flusso lungo le linee, riusati finché le linee non cambiano.
    @State private var flowCache = FlowCache()
    /// Immagine della sezione degli orbitali, riusata finché la vista non cambia.
    @State private var orbitalCache = OrbitalImageCache()

    private let minWorldWidth = 1e-12
    private let maxWorldWidth = 1e12
    private let hitRadius: CGFloat = 16
    private let sourceRadius: CGFloat = 11
    /// Distanza (in punti) entro cui la sonda si aggancia all'origine.
    private let snapRadius: CGFloat = 8

    var body: some View {
        GeometryReader { geometry in
            let transform = ViewTransform(size: geometry.size,
                                          worldWidth: scene.viewWidth,
                                          center: scene.viewCenter,
                                          plane: scene.projectionPlane,
                                          mirrored: scene.isViewMirrored)
            ZStack {
                // Con il flusso attivo la scena si ridisegna ~30 volte al secondo; altrimenti resta ferma.
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !scene.showsFlow)) { timeline in
                    Canvas { context, _ in
                        draw(in: &context, transform: transform,
                             time: timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 100_000))
                    }
                }
                .contentShape(Rectangle())
                .gesture(dragGesture(transform: transform))

                PointerTracker(onRightMouse: { phase, point in
                    handleRightMouse(phase, at: point, transform: transform)
                }, onScroll: { point, delta in
                    zoom(by: delta, at: point, transform: transform)
                }, onMultiTouch: { scene.multiTouchChanged($0) })
                .allowsHitTesting(false)

                if let probe = scene.probe {
                    probeLabel(at: probe, transform: transform)
                }
            }
        }
        .background(Color(white: 0.5, opacity: 0.06))
        .clipped()
    }

    // MARK: - Tasto destro: spostamento

    /// Tenendo premuto il tasto destro e trascinando, la vista si sposta seguendo il puntatore.
    private func handleRightMouse(_ phase: RightMousePhase, at point: CGPoint, transform: ViewTransform) {
        switch phase {
        case .began:
            rightLastPoint = point
        case .moved:
            // Si parte dal centro corrente della scena (non da quello catturato nella closure).
            let scale = transform.scale
            let plane = transform.plane
            scene.viewCenter[plane.horizontal] -= transform.horizontalSign * (point.x - rightLastPoint.x) / scale
            scene.viewCenter[plane.vertical] += (point.y - rightLastPoint.y) / scale
            rightLastPoint = point
        case .ended:
            break
        }
    }

    // MARK: - Zoom

    /// Ingrandisce (`delta` > 0) o riduce, mantenendo fermo il punto del piano sotto il puntatore.
    private func zoom(by delta: CGFloat, at point: CGPoint, transform: ViewTransform) {
        let plane = transform.plane
        let anchor = transform.toWorld(point, normalValue: 0)
        let newWidth = min(max(scene.viewWidth / exp(Double(delta) * 0.05), minWorldWidth), maxWorldWidth)
        let newScale = transform.size.width / newWidth
        scene.viewWidth = newWidth
        scene.viewCenter[plane.horizontal] = anchor[plane.horizontal]
            - transform.horizontalSign * (point.x - transform.size.width / 2) / newScale
        scene.viewCenter[plane.vertical] = anchor[plane.vertical] - (transform.size.height / 2 - point.y) / newScale
    }

    // MARK: - Sonda del campo

    /// Punto del mondo da sondare per un click in `location`: coordinata normale = quella scelta
    /// per la sonda, e aggancio all'origine del piano se il click ci passa vicino.
    private func probePoint(at location: CGPoint, transform: ViewTransform) -> Vec3 {
        var p = transform.toWorld(location, normalValue: scene.probeHeight)
        let origin = transform.toScreen(.zero)
        if hypot(origin.x - location.x, origin.y - location.y) <= snapRadius {
            p[transform.plane.horizontal] = 0
            p[transform.plane.vertical] = 0
        } else if scene.snapsProbeToFigures, !scene.isPressed(.option),
                  let snapped = scene.snapToFigures(p, axis: transform.plane.normal, height: scene.probeHeight,
                                                    tolerance: 10 * transform.worldWidth / Double(transform.size.width),
                                                    focus: scene.viewCenter, extent: transform.worldWidth * 1.5) {
            // Aggancio alla figura (⌥ lo esclude): la sonda si porta sul bordo della figura più vicina.
            return snapped
        }
        return p
    }

    /// Pannello con il valore del campo nel punto `p`, fisso in alto a destra.
    private func probeLabel(at p: Vec3, transform: ViewTransform) -> some View {
        ProbeReadout(point: p,
                     field: scene.field(at: p),
                     symbol: scene.model.fieldSymbol,
                     unit: scene.model.fieldUnit,
                     plane: transform.plane,
                     sides: scene.surfaceSides(at: p),
                     potential: scene.potential(at: p),
                     potentialUnit: scene.model.potentialUnit,
                     potentialSymbol: scene.model.potentialSymbol,
                     potentialIsRelative: scene.hasInfiniteSources)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .padding(12)
    }

    // MARK: - Disegno

    /// Sezione della densità degli orbitali sul piano di proiezione (coordinata normale = 0), sotto le linee.
    private func drawOrbitalSlice(in context: inout GraphicsContext, transform: ViewTransform) {
        guard let display = scene.orbitalDisplay else { return }
        let cell: CGFloat = 4
        let width = Int(transform.size.width / cell), height = Int(transform.size.height / cell)
        let sx = transform.size.width / CGFloat(max(width, 1)), sy = transform.size.height / CGFloat(max(height, 1))
        struct Key: Hashable {
            var id: UUID; var width: Int; var height: Int; var worldWidth: Double
            var u: Double; var v: Double; var plane: ProjectionPlane; var mirrored: Bool
        }
        let key = Key(id: display.id, width: width, height: height, worldWidth: transform.worldWidth,
                      u: transform.center[transform.plane.horizontal], v: transform.center[transform.plane.vertical],
                      plane: transform.plane, mirrored: transform.mirrored)
        let image = orbitalCache.image(for: key) {
            display.sliceImage(width: width, height: height) { i, j in
                transform.toWorld(CGPoint(x: i * Double(sx), y: j * Double(sy)), normalValue: 0)
            }
        }
        if let image {
            context.draw(Image(decorative: image, scale: 1), in: CGRect(origin: .zero, size: transform.size))
        }
    }

    private func draw(in context: inout GraphicsContext, transform: ViewTransform, time: Double = 0) {
        let plane = transform.plane
        // Le linee si tracciano anche fuori dalla vista (fino alle sorgenti e oltre),
        // altrimenti con lo zoom si perderebbero quelle che partono da cariche non visibili.
        let view = transform.worldBounds
        let margin = transform.worldWidth * 0.25
        let us = scene.anchorPoints.map { $0[plane.horizontal] }
        let vs = scene.anchorPoints.map { $0[plane.vertical] }
        var low = Vec3.zero, high = Vec3.zero
        low[plane.horizontal] = min(view.minX, us.min() ?? view.minX) - margin
        high[plane.horizontal] = max(view.maxX, us.max() ?? view.maxX) + margin
        low[plane.vertical] = min(view.minY, vs.min() ?? view.minY) - margin
        high[plane.vertical] = max(view.maxY, vs.max() ?? view.maxY) + margin
        // La coordinata normale non limita il tracciamento (le linee restano nel piano della sorgente).
        low[plane.normal] = -1e9
        high[plane.normal] = 1e9
        let bounds = WorldBox(min: low, max: high)

        // Passo e raggi proporzionali alla porzione visibile.
        let key = FieldLineCache.Key(sources: scene.activeSources,
                                     lineCharges: scene.activeLineCharges,
                                     surfaceCharges: scene.activeSurfaceCharges, volumeCharges: scene.activeVolumeCharges,
                                     sliceHeight: scene.probeHeight,
                                     modelName: scene.model.name,
                                     linesForLargestSource: scene.linesForLargestSource,
                                     planeNormal: plane.normal,
                                     lengthScale: transform.worldWidth,
                                     bounds: bounds)
        let lines = cache.lines(for: key) {
            var tracer = FieldLineTracer(model: scene.model, sources: scene.activeSources,
                                         lineCharges: scene.activeLineCharges,
                                         surfaceCharges: scene.activeSurfaceCharges, volumeCharges: scene.activeVolumeCharges, bounds: bounds)
            tracer.sliceHeight = scene.probeHeight
            tracer.planeNormal = plane.normal
            tracer.lengthScale = transform.worldWidth
            tracer.linesForLargestSource = scene.linesForLargestSource
            return tracer.lines()
        }

        // I punti di aggancio si vedono con uno strumento di inserimento attivo e mentre si sposta una carica.
        if scene.tool != .probe || draggedID != nil, let step = snapStep(transform) {
            drawSnapGrid(step: step, in: &context, transform: transform)
        }
        drawOrbitalSlice(in: &context, transform: transform)
        drawAxes(in: &context, transform: transform)
        if scene.showsFieldLines {
            for line in lines {
                drawLine(line, in: &context, transform: transform)
            }
        }
        let animation = AnimationDrawing(scene: scene, project: { transform.toScreen($0) },
                                         flowSpacing: transform.worldWidth / 22)
        if scene.showsFlow {
            let flow = flowCache.render(lines: lines, fieldDependent: scene.flowFieldDependent,
                                        spacing: animation.flowSpacing) { scene.field(at: $0).length }
            animation.drawFlow(data: flow.0, timings: flow.1, time: time, in: &context)
        }
        animation.drawPath(in: &context)
        if let probe = scene.probe, let probeLine = probeLine(through: probe, transform: transform) {
            drawLine(probeLine, in: &context, transform: transform, color: .orange)
        }
        for line in scene.drawnLineCharges {
            drawLineCharge(line, in: &context, transform: transform)
        }
        for volume in scene.drawnVolumeCharges {
            drawVolume(volume, in: &context, transform: transform)
        }
        for surface in scene.drawnSurfaceCharges {
            drawSurface(surface, in: &context, transform: transform)
        }
        if let draft = scene.draft {
            drawLineCharge(draft, in: &context, transform: transform, dashed: true)
        }
        if let draft = scene.draftSurface {
            drawSurface(draft, in: &context, transform: transform, dashed: true)
        }
        if let draft = scene.draftVolume {
            drawVolume(draft, in: &context, transform: transform, dashed: true)
        }
        // Cariche sovrapposte nella proiezione: si disegna prima la più lontana dall'osservatore,
        // così in primo piano resta quella dal suo lato (con z = ±3 sovrapposte: +z vede la carica a +3).
        for source in sourcesBackToFront() {
            drawSource(source, in: &context, transform: transform)
        }
        if let probe = scene.probe {
            drawProbe(at: probe, in: &context, transform: transform)
        }
        animation.drawParticle(in: &context)
        animation.drawLaunchPreview(in: &context)
        animation.drawAtom(in: &context)
        if let marker = scene.snapMarker { drawSnapMarker(marker, in: &context, transform: transform) }
    }

    /// Distribuzione lineare di carica: rossa se positiva, blu se negativa.
    private func drawLineCharge(_ line: LineCharge, in context: inout GraphicsContext, transform: ViewTransform,
                                dashed: Bool = false) {
        let points = line.outline(focus: scene.viewCenter, extent: transform.worldWidth * 3)
        guard let first = points.first else { return }
        var path = Path()
        path.move(to: transform.toScreen(first))
        for p in points.dropFirst() {
            path.addLine(to: transform.toScreen(p))
        }
        context.stroke(path, with: .color(chargeColor(line.density, enabled: line.isEnabled, gravitational: scene.fieldKind == .gravitational).opacity(0.85)),
                       style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round,
                                          dash: dashed ? [8, 6] : []))
    }

    /// Distribuzione superficiale nella vista 2D: si disegna la sua sezione con il piano di proiezione
    /// (all'altezza della sonda); se la superficie è parallela al piano, se ne mostra il contorno proiettato.
    private func drawSurface(_ surface: SurfaceCharge, in context: inout GraphicsContext, transform: ViewTransform,
                             dashed: Bool = false) {
        let color: Color = chargeColor(surface.density, enabled: surface.isEnabled, gravitational: scene.fieldKind == .gravitational)
        if surface.shape == .torus {
            // Sezione del toro con il piano di proiezione: curve (anelli, cerchi o curve più complesse).
            var path = Path()
            for line in surface.slicePolylines(axis: transform.plane.normal, height: scene.probeHeight) {
                for (index, point) in line.enumerated() {
                    index == 0 ? path.move(to: transform.toScreen(point)) : path.addLine(to: transform.toScreen(point))
                }
            }
            context.stroke(path, with: .color(color.opacity(0.85)),
                           style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round, dash: dashed ? [8, 6] : []))
            return
        }
        if var slice = surface.slice(axis: transform.plane.normal, height: scene.probeHeight) {
            // La sezione è una nuova distribuzione lineare: eredita lo stato di attivazione (e quindi il colore).
            slice.isEnabled = surface.isEnabled
            // La sezione di un guscio sferico è un cerchio: lo si riempie leggermente.
            if slice.shape == .ring, let outline = slice.outline(focus: .zero, extent: 0).first {
                var fill = Path()
                fill.move(to: transform.toScreen(outline))
                for p in slice.outline(focus: .zero, extent: 0).dropFirst() { fill.addLine(to: transform.toScreen(p)) }
                fill.closeSubpath()
                context.fill(fill, with: .color(color.opacity(0.1)))
            }
            drawLineCharge(slice, in: &context, transform: transform, dashed: dashed)
            return
        }
        guard surface.shape == .rectangle || surface.shape == .disc,
              let outline = surface.outlines(focus: scene.viewCenter, extent: transform.worldWidth).first
        else { return }
        var path = Path()
        for (index, point) in outline.enumerated() {
            index == 0 ? path.move(to: transform.toScreen(point)) : path.addLine(to: transform.toScreen(point))
        }
        path.closeSubpath()
        // Superficie di fronte all'osservatore: riempimento trasparente e contorno.
        context.fill(path, with: .color(color.opacity(0.2)))
        context.stroke(path, with: .color(color.opacity(0.6)),
                       style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round, dash: dashed ? [6, 5] : []))
    }

    /// Distribuzione volumica nella vista 2D: la sua sezione con il piano di proiezione (all'altezza della sonda),
    /// con riempimento trasparente.
    private func drawVolume(_ volume: VolumeCharge, in context: inout GraphicsContext, transform: ViewTransform,
                            dashed: Bool = false) {
        let color: Color = chargeColor(volume.density, enabled: volume.isEnabled, gravitational: scene.fieldKind == .gravitational)
        let loops = volume.crossSectionLoops(axis: transform.plane.normal, height: scene.probeHeight,
                                             focus: scene.viewCenter, extent: transform.worldWidth * 1.5)
        guard !loops.isEmpty else { return }
        // Più contorni (toro: anello o due cerchi): riempimento pari-dispari, così i buchi restano vuoti.
        var path = Path()
        for polygon in loops {
            for (index, point) in polygon.enumerated() {
                index == 0 ? path.move(to: transform.toScreen(point)) : path.addLine(to: transform.toScreen(point))
            }
            path.closeSubpath()
        }
        context.fill(path, with: .color(color.opacity(0.15)), style: FillStyle(eoFill: true))
        context.stroke(path, with: .color(color.opacity(0.6)),
                       style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round, dash: dashed ? [6, 5] : []))
    }

    /// Punti della griglia di aggancio, visibili solo con uno strumento di inserimento attivo.
    private func drawSnapGrid(step: Double, in context: inout GraphicsContext, transform: ViewTransform) {
        let view = transform.worldBounds
        let columns = Int((view.maxX - view.minX) / step) + 2
        let rows = Int((view.maxY - view.minY) / step) + 2
        // Con passi molto piccoli rispetto alla vista la griglia sarebbe un velo di punti: non si disegna.
        guard columns * rows <= 6000 else { return }
        var path = Path()
        var u = (view.minX / step).rounded(.down) * step
        while u <= view.maxX {
            var v = (view.minY / step).rounded(.down) * step
            while v <= view.maxY {
                let x = transform.screenX(u), y = transform.screenY(v)
                path.addEllipse(in: CGRect(x: x - 1, y: y - 1, width: 2, height: 2))
                v += step
            }
            u += step
        }
        context.fill(path, with: .color(.secondary.opacity(0.7)))
    }

    /// Punto agganciato: cerchio e coordinate accanto alla carica che si sta posizionando o spostando.
    private func drawSnapMarker(_ p: Vec3, in context: inout GraphicsContext, transform: ViewTransform) {
        let c = transform.toScreen(p)
        let ring = CGRect(x: c.x - 9, y: c.y - 9, width: 18, height: 18)
        context.stroke(Path(ellipseIn: ring), with: .color(.accentColor), lineWidth: 2)
        let h = transform.plane.horizontal, v = transform.plane.vertical
        let label = Text("\(h.name) = \(String(format: "%.4g", p[h]))   \(v.name) = \(String(format: "%.4g", p[v])) m")
            .font(.system(size: 11, weight: .semibold).monospacedDigit())
            .foregroundStyle(Color.accentColor)
        context.draw(label, at: CGPoint(x: c.x + 14, y: c.y - 14), anchor: .leading)
    }

    /// Linea di campo per il punto sondato, limitata alla finestra: nil se la sonda è fuori dalla finestra
    /// (allora non si traccia nulla); altrimenti si traccia solo il tratto fino al bordo, con passo
    /// proporzionale alla larghezza visibile, quindi a costo costante a qualunque zoom.
    private func probeLine(through probe: Vec3, transform: ViewTransform) -> FieldLine? {
        let screen = transform.toScreen(probe)
        guard screen.x >= 0, screen.x <= transform.size.width,
              screen.y >= 0, screen.y <= transform.size.height else { return nil }
        let plane = transform.plane
        let view = transform.worldBounds
        var low = Vec3.zero, high = Vec3.zero
        low[plane.horizontal] = view.minX
        high[plane.horizontal] = view.maxX
        low[plane.vertical] = view.minY
        high[plane.vertical] = view.maxY
        low[plane.normal] = -1e9
        high[plane.normal] = 1e9
        var tracer = FieldLineTracer(model: scene.model, sources: scene.activeSources, lineCharges: scene.activeLineCharges,
                                     surfaceCharges: scene.activeSurfaceCharges, volumeCharges: scene.activeVolumeCharges,
                                     bounds: WorldBox(min: low, max: high))
        tracer.planeNormal = plane.normal
        tracer.lengthScale = transform.worldWidth
        return tracer.line(through: probe)
    }

    /// Vicinanza all'osservatore di una sorgente: più è alta, più è in primo piano.
    /// L'osservatore sta sul lato positivo o negativo dell'asse normale al piano di proiezione.
    private func nearness(of source: FieldSource) -> Double {
        let side = scene.observerOnPositiveSide ? 1.0 : -1.0
        return side * source.position[scene.projectionPlane.normal]
    }

    /// Sorgenti ordinate dalla più lontana alla più vicina all'osservatore (ordine di disegno).
    private func sourcesBackToFront() -> [FieldSource] {
        scene.drawnSources.sorted { nearness(of: $0) < nearness(of: $1) }
    }

    /// Assi del piano (colori x rosso, y verde, z blu) con graduazione in metri e griglia tenue.
    /// Il passo si adatta allo zoom. Se un asse esce dalla vista, le tacche e i numeri restano
    /// agganciati al bordo più vicino, così la scala si legge sempre.
    private func drawAxes(in context: inout GraphicsContext, transform: ViewTransform) {
        let view = transform.worldBounds
        let size = transform.size
        let horizontal = transform.plane.horizontal
        let vertical = transform.plane.vertical
        let hColor = axisColor(horizontal), vColor = axisColor(vertical)
        let origin = transform.toScreen(.zero)
        let step = niceStep(transform.worldWidth / 8)

        // Posizione (in pixel) a cui si disegnano gli assi; agganciata al bordo se l'origine è fuori vista.
        let axisY = min(max(origin.y, 14), size.height - 22)
        let axisX = min(max(origin.x, 34), size.width - 10)
        let isHorizontalAxisVisible = origin.y >= 0 && origin.y <= size.height
        let isVerticalAxisVisible = origin.x >= 0 && origin.x <= size.width

        let firstU = Int((view.minX / step).rounded(.up)), lastU = Int((view.maxX / step).rounded(.down))
        let firstV = Int((view.minY / step).rounded(.up)), lastV = Int((view.maxY / step).rounded(.down))

        // Griglia tenue.
        var grid = Path()
        if firstU <= lastU {
            for i in firstU...lastU {
                let x = transform.screenX(Double(i) * step)
                grid.move(to: CGPoint(x: x, y: 0)); grid.addLine(to: CGPoint(x: x, y: size.height))
            }
        }
        if firstV <= lastV {
            for j in firstV...lastV {
                let y = transform.screenY(Double(j) * step)
                grid.move(to: CGPoint(x: 0, y: y)); grid.addLine(to: CGPoint(x: size.width, y: y))
            }
        }
        context.stroke(grid, with: .color(.secondary.opacity(0.12)), lineWidth: 0.5)

        // Assi veri e propri (solo se l'origine è nella vista).
        var hAxis = Path(), vAxis = Path()
        hAxis.move(to: CGPoint(x: 0, y: axisY)); hAxis.addLine(to: CGPoint(x: size.width, y: axisY))
        vAxis.move(to: CGPoint(x: axisX, y: 0)); vAxis.addLine(to: CGPoint(x: axisX, y: size.height))
        if isHorizontalAxisVisible { context.stroke(hAxis, with: .color(hColor.opacity(0.7)), lineWidth: 1.5) }
        if isVerticalAxisVisible { context.stroke(vAxis, with: .color(vColor.opacity(0.7)), lineWidth: 1.5) }

        // Tacche e numeri.
        func label(_ value: Double) -> Text {
            // Arrotondamento per evitare scritture tipo 0.30000000000000004.
            Text(String(format: "%.6g", value))
                .font(.system(size: 10).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        if firstU <= lastU {
            for i in firstU...lastU {
                let value = Double(i) * step
                let x = transform.screenX(value)
                var tick = Path()
                tick.move(to: CGPoint(x: x, y: axisY - 3)); tick.addLine(to: CGPoint(x: x, y: axisY + 3))
                context.stroke(tick, with: .color(hColor.opacity(0.7)), lineWidth: 1)
                // Niente numero se verrebbe tagliato dal bordo della vista.
                if x > 16 && x < size.width - 16 {
                    context.draw(label(value), at: CGPoint(x: x, y: axisY + 5), anchor: .top)
                }
            }
        }
        if firstV <= lastV {
            for j in firstV...lastV where j != 0 { // lo 0 è già scritto sull'asse orizzontale
                let value = Double(j) * step
                let y = transform.screenY(value)
                var tick = Path()
                tick.move(to: CGPoint(x: axisX - 3, y: y)); tick.addLine(to: CGPoint(x: axisX + 3, y: y))
                context.stroke(tick, with: .color(vColor.opacity(0.7)), lineWidth: 1)
                if y > 24 && y < size.height - 12 {
                    context.draw(label(value), at: CGPoint(x: axisX - 5, y: y), anchor: .trailing)
                }
            }
        }

        // Nomi degli assi, dalla parte verso cui crescono (freccia = verso positivo).
        let font = Font.system(size: 11, weight: .semibold)
        if transform.mirrored {
            context.draw(Text("← \(horizontal.name) (m)").font(font).foregroundStyle(hColor),
                         at: CGPoint(x: 8, y: axisY - 10), anchor: .leading)
        } else {
            context.draw(Text("\(horizontal.name) (m) →").font(font).foregroundStyle(hColor),
                         at: CGPoint(x: size.width - 8, y: axisY - 10), anchor: .trailing)
        }
        context.draw(Text("\(vertical.name) (m) ↑").font(font).foregroundStyle(vColor),
                     at: CGPoint(x: axisX + 8, y: 10), anchor: .leading)
    }

    /// Mirino nel punto sondato, con una freccia nella direzione del campo proiettata nel piano.
    private func drawProbe(at p: Vec3, in context: inout GraphicsContext, transform: ViewTransform) {
        let center = transform.toScreen(p)
        let marker = CGRect(x: center.x - 4, y: center.y - 4, width: 8, height: 8)
        let field = scene.field(at: p)
        let fu = field[transform.plane.horizontal], fv = field[transform.plane.vertical]
        let inPlane = hypot(fu, fv)
        if inPlane.isFinite, inPlane > 1e-12 {
            // Schermo: y verso il basso, quindi si inverte la componente verticale.
            // Lunghezza proporzionale allo zoom: corrisponde a una lunghezza reale fissa (un decimo della
            // larghezza della vista iniziale), quindi cresce ingrandendo e si riduce rimpicciolendo.
            let length = min(max(FieldScene.defaultViewWidth / 15 / transform.worldWidth * transform.size.width, 20), 300)
            let dx = transform.horizontalSign * fu / inPlane * length
            let dy = -fv / inPlane * length
            var arrow = Path()
            arrow.move(to: center)
            arrow.addLine(to: CGPoint(x: center.x + dx, y: center.y + dy))
            context.stroke(arrow, with: .color(.blue), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            let angle = atan2(dy, dx)
            let tip = CGPoint(x: center.x + dx, y: center.y + dy)
            var head = Path()
            head.move(to: tip)
            head.addLine(to: CGPoint(x: tip.x - 9 * cos(angle - 0.45), y: tip.y - 9 * sin(angle - 0.45)))
            head.addLine(to: CGPoint(x: tip.x - 9 * cos(angle + 0.45), y: tip.y - 9 * sin(angle + 0.45)))
            head.closeSubpath()
            context.fill(head, with: .color(.blue))
        }
        context.fill(Path(ellipseIn: marker), with: .color(.orange))
        context.stroke(Path(ellipseIn: marker), with: .color(.white), lineWidth: 1.5)
    }

    private func drawLine(_ line: FieldLine, in context: inout GraphicsContext, transform: ViewTransform,
                          color: Color = .primary.opacity(0.75), width: CGFloat = 1.2) {
        guard line.points.count >= 2 else { return }
        var path = Path()
        path.move(to: transform.toScreen(line.points[0]))
        for p in line.points.dropFirst() {
            path.addLine(to: transform.toScreen(p))
        }
        context.stroke(path, with: .color(color), lineWidth: width)

        // Freccia a metà linea, nel verso del campo.
        guard line.points.count >= 6 else { return }
        let mid = line.points.count / 2
        let a = transform.toScreen(line.points[mid - 1])
        let b = transform.toScreen(line.points[mid + 1])
        let angle = atan2(b.y - a.y, b.x - a.x)
        let tip = transform.toScreen(line.points[mid])
        let size: CGFloat = 8
        var arrow = Path()
        arrow.move(to: tip)
        arrow.addLine(to: CGPoint(x: tip.x - size * cos(angle - 0.4), y: tip.y - size * sin(angle - 0.4)))
        arrow.addLine(to: CGPoint(x: tip.x - size * cos(angle + 0.4), y: tip.y - size * sin(angle + 0.4)))
        arrow.closeSubpath()
        context.fill(arrow, with: .color(color))
    }

    private func drawSource(_ source: FieldSource, in context: inout GraphicsContext, transform: ViewTransform) {
        let center = transform.toScreen(source.position)
        let rect = CGRect(x: center.x - sourceRadius, y: center.y - sourceRadius,
                          width: sourceRadius * 2, height: sourceRadius * 2)
        let color: Color = chargeColor(source.strength, enabled: source.isEnabled, gravitational: scene.fieldKind == .gravitational)
        context.fill(Path(ellipseIn: rect), with: .color(color))
        context.stroke(Path(ellipseIn: rect), with: .color(.white), lineWidth: 1.5)
        let symbol = Text(scene.fieldKind == .gravitational ? "m" : source.strength >= 0 ? "+" : "−")
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(.white)
        context.draw(symbol, at: center)
    }

    // MARK: - Interazione

    /// Passo di aggancio in metri (nil = disattivato); in automatico è quello dei punti della griglia disegnata.
    private func snapStep(_ transform: ViewTransform) -> Double? {
        scene.snapStep(automatic: niceStep(transform.worldWidth / 20))
    }

    /// Punto del mondo sotto `location`, agganciato alla griglia nel piano; la coordinata normale è quella della sonda.
    private func gridPoint(_ location: CGPoint, transform: ViewTransform) -> Vec3 {
        FieldScene.snap(transform.toWorld(location, normalValue: scene.probeHeight),
                        axes: [transform.plane.horizontal, transform.plane.vertical],
                        step: snapStep(transform))
    }

    /// Anteprima della distribuzione che lo strumento attivo crea trascinando da `start` a `end`.
    private func draftShape(from start: CGPoint, to end: CGPoint, transform: ViewTransform) -> LineCharge? {
        scene.lineCharge(for: scene.tool,
                         from: gridPoint(start, transform: transform),
                         to: gridPoint(end, transform: transform),
                         ringNormal: Vec3.unit(transform.plane.normal),
                         negative: scene.isPressed(.option),
                         step: snapStep(transform))
    }

    /// Anteprima della superficie che lo strumento attivo crea trascinando da `start` a `end`.
    private func draftSurface(from start: CGPoint, to end: CGPoint, transform: ViewTransform) -> SurfaceCharge? {
        scene.surfaceCharge(for: scene.tool,
                            from: gridPoint(start, transform: transform),
                            to: gridPoint(end, transform: transform),
                            normal: Vec3.unit(transform.plane.normal),
                            negative: scene.isPressed(.option),
                            step: snapStep(transform))
    }

    /// Anteprima del volume che lo strumento attivo crea trascinando da `start` a `end`.
    private func draftVolume(from start: CGPoint, to end: CGPoint, transform: ViewTransform) -> VolumeCharge? {
        scene.volumeCharge(for: scene.tool,
                           from: gridPoint(start, transform: transform),
                           to: gridPoint(end, transform: transform),
                           normal: Vec3.unit(transform.plane.normal),
                           negative: scene.isPressed(.option),
                           step: snapStep(transform))
    }

    private func dragGesture(transform: ViewTransform) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if !gestureActive { scene.beginSingleTouchDrag() }
                // Gesto a più dita (spostamento o zoom) in corso: il trascinamento a un dito viene annullato.
                if scene.multiTouchSeen {
                    scene.draft = nil
                    scene.draftSurface = nil
                    scene.draftVolume = nil
                    scene.launchPreview = nil
                    gestureActive = true
                    draggedID = nil
                    return
                }
                if !gestureActive {
                    gestureActive = true
                    draggedID = nearestSource(to: value.startLocation, transform: transform)
                }
                if let id = draggedID,
                   let index = scene.sources.firstIndex(where: { $0.id == id }) {
                    // Click sinistro su una carica: la si trascina nel piano, mantenendo la sua coordinata normale.
                    // Anche lo spostamento si aggancia alla griglia (se l'aggancio è attivo), con qualunque strumento.
                    var p = gridPoint(value.location, transform: transform)
                    p[transform.plane.normal] = scene.sources[index].position[transform.plane.normal]
                    scene.sources[index].position[transform.plane.horizontal] = p[transform.plane.horizontal]
                    scene.sources[index].position[transform.plane.vertical] = p[transform.plane.vertical]
                    scene.snapMarker = snapStep(transform) == nil ? nil : p
                } else {
                    switch scene.tool {
                    case .probe:
                        // Click sinistro sullo sfondo (anche trascinando): sonda del campo.
                        scene.probe = probePoint(at: value.location, transform: transform)
                    case .positive, .negative:
                        // Mostra dove cadrà la carica (punto della griglia più vicino).
                        scene.snapMarker = snapStep(transform) == nil ? nil : gridPoint(value.startLocation, transform: transform)
                    case .segment, .ring, .infiniteLine:
                        scene.draft = draftShape(from: value.startLocation, to: value.location, transform: transform)
                    case .rectangle, .disc, .sphere, .torus:
                        scene.draftSurface = draftSurface(from: value.startLocation, to: value.location,
                                                          transform: transform)
                    case .ball, .box, .torusVolume:
                        scene.draftVolume = draftVolume(from: value.startLocation, to: value.location,
                                                        transform: transform)
                    case .testCharge:
                        scene.launchPreview = (transform.toWorld(value.startLocation, normalValue: scene.probeHeight),
                                               transform.toWorld(value.location, normalValue: scene.probeHeight))
                    }
                }
            }
            .onEnded { value in
                defer {
                    draggedID = nil
                    gestureActive = false
                    scene.snapMarker = nil
                    scene.draft = nil
                    scene.draftSurface = nil
                    scene.draftVolume = nil
                    scene.launchPreview = nil
                }
                if scene.multiTouchSeen { return }
                guard draggedID == nil else { return }
                switch scene.tool {
                case .probe:
                    break
                case .positive, .negative:
                    scene.addSource(at: gridPoint(value.startLocation, transform: transform),
                                    sign: scene.tool == .positive ? 1 : -1)
                case .segment, .ring, .infiniteLine:
                    if let line = draftShape(from: value.startLocation, to: value.location, transform: transform) {
                        scene.lineCharges.append(line)
                    }
                case .rectangle, .disc, .sphere, .torus:
                    if let surface = draftSurface(from: value.startLocation, to: value.location, transform: transform) {
                        scene.surfaceCharges.append(surface)
                    }
                case .ball, .box, .torusVolume:
                    if let volume = draftVolume(from: value.startLocation, to: value.location, transform: transform) {
                        scene.volumeCharges.append(volume)
                    }
                case .testCharge:
                    // La carica parte dal punto del click, con la velocità data dal trascinamento.
                    let start = transform.toWorld(value.startLocation, normalValue: scene.probeHeight)
                    let end = transform.toWorld(value.location, normalValue: scene.probeHeight)
                    scene.placeParticle(at: start, drag: end - start)
                }
            }
    }

    /// Carica sotto il puntatore; se più cariche si sovrappongono nella proiezione, quella in primo piano.
    private func nearestSource(to point: CGPoint, transform: ViewTransform) -> FieldSource.ID? {
        scene.drawnSources
            .map { (source: $0, distance: hypot(transform.toScreen($0.position).x - point.x,
                                                transform.toScreen($0.position).y - point.y)) }
            .filter { $0.distance <= hitRadius }
            .min { a, b in
                // Distanze praticamente uguali (cariche sovrapposte): vince quella più vicina all'osservatore.
                abs(a.distance - b.distance) > 1 ? a.distance < b.distance
                                                 : nearness(of: a.source) > nearness(of: b.source)
            }?
            .source.id
    }
}


#Preview("2D – orbitali dell'azoto") {
    let scene = FieldScene()
    scene.setUpOrbitals(z: 7, selection: .atom, synchronous: true)
    return FieldCanvasView(scene: scene).frame(width: 520, height: 400)
}

#Preview("2D – orbitale 3d (xy)") {
    let scene = FieldScene()
    scene.setUpOrbitals(z: 1, selection: .single(Orbital(n: 3, angular: .dxy)), synchronous: true)
    return FieldCanvasView(scene: scene).frame(width: 520, height: 400)
}
