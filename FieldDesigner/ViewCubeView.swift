//
//  ViewCubeView.swift
//  FieldDesigner
//

import SwiftUI

/// Direzione da cui si osserva la scena: lungo uno dei sei semiassi, guardando verso l'origine.
enum CubeFace: CaseIterable, Identifiable {
    case positiveX, negativeX, positiveY, negativeY, positiveZ, negativeZ

    var id: Self { self }

    var title: String {
        switch self {
        case .positiveX: "+x"
        case .negativeX: "−x"
        case .positiveY: "+y"
        case .negativeY: "−y"
        case .positiveZ: "+z"
        case .negativeZ: "−z"
        }
    }

    /// Normale uscente della faccia, cioè posizione della camera rispetto al punto osservato.
    var normal: Vec3 {
        switch self {
        case .positiveX: Vec3(x: 1, y: 0, z: 0)
        case .negativeX: Vec3(x: -1, y: 0, z: 0)
        case .positiveY: Vec3(x: 0, y: 1, z: 0)
        case .negativeY: Vec3(x: 0, y: -1, z: 0)
        case .positiveZ: Vec3(x: 0, y: 0, z: 1)
        case .negativeZ: Vec3(x: 0, y: 0, z: -1)
        }
    }

    var color: Color {
        switch self {
        case .positiveX, .negativeX: .red
        case .positiveY, .negativeY: .green
        case .positiveZ, .negativeZ: .blue
        }
    }

    /// Angoli della camera (rotazione attorno a z ed elevazione) per guardare la scena da questa direzione.
    /// Dall'alto e dal basso l'elevazione è appena sotto 90° (a 90° esatti la camera non avrebbe un "su"),
    /// e l'asse x resta verso destra come nella vista 2D.
    var cameraAngles: (yaw: Double, pitch: Double) {
        let almostVertical = Double.pi / 2 - 0.001
        switch self {
        case .positiveX: return (0, 0)
        case .negativeX: return (Double.pi, 0)
        case .positiveY: return (Double.pi / 2, 0)
        case .negativeY: return (-Double.pi / 2, 0)
        case .positiveZ: return (-Double.pi / 2, almostVertical)
        case .negativeZ: return (-Double.pi / 2, -almostVertical)
        }
    }

    /// Quattro vertici della faccia del cubo [−1, 1]³, in ordine ciclico.
    var corners: [Vec3] {
        let n = normal
        // Due direzioni perpendicolari alla normale.
        let (a, b): (Vec3, Vec3) = {
            switch self {
            case .positiveX, .negativeX: (Vec3(x: 0, y: 1, z: 0), Vec3(x: 0, y: 0, z: 1))
            case .positiveY, .negativeY: (Vec3(x: 1, y: 0, z: 0), Vec3(x: 0, y: 0, z: 1))
            case .positiveZ, .negativeZ: (Vec3(x: 1, y: 0, z: 0), Vec3(x: 0, y: 1, z: 0))
            }
        }()
        return [n + a + b, n - a + b, n - a - b, n + a - b]
    }
}

/// Cubo di orientamento: mostra come è girata la scena e, cliccando su una faccia, porta la camera a guardarla da lì.
struct ViewCubeView: View {
    let yaw: Double
    let pitch: Double
    let onSelect: (CubeFace) -> Void
    /// Trascinando il cubo: spostamento incrementale del puntatore (punti), per ruotare la camera.
    var onDrag: (CGSize) -> Void = { _ in }

    static let side: CGFloat = 92
    @State private var hovered: CubeFace?
    @State private var lastTranslation = CGSize.zero

    /// Orientazione corrente, con la stessa convenzione della camera della scena.
    private var camera: Camera3D {
        Camera3D(size: CGSize(width: 1, height: 1), yaw: yaw, pitch: pitch, distance: 1, target: .zero)
    }

    /// Facce rivolte verso l'osservatore, dalla più lontana alla più vicina, con i vertici proiettati.
    private func visibleFaces(in size: CGSize) -> [(face: CubeFace, points: [CGPoint], facing: Double)] {
        let camera = camera
        let scale = Double(min(size.width, size.height)) * 0.27
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let toViewer = camera.forward * -1
        return CubeFace.allCases.compactMap { face in
            let facing = face.normal.dot(toViewer)
            guard facing > 1e-6 else { return nil }
            let points = face.corners.map { v in
                CGPoint(x: center.x + scale * v.dot(camera.right), y: center.y - scale * v.dot(camera.up))
            }
            return (face, points, facing)
        }
        .sorted { $0.facing < $1.facing }
    }

    private func path(_ points: [CGPoint]) -> Path {
        var path = Path()
        path.move(to: points[0])
        for point in points.dropFirst() { path.addLine(to: point) }
        path.closeSubpath()
        return path
    }

    private func face(at location: CGPoint, in size: CGSize) -> CubeFace? {
        // Le facce visibili di un cubo non si sovrappongono: la più frontale che contiene il punto.
        visibleFaces(in: size).last { path($0.points).contains(location) }?.face
    }

    var body: some View {
        Canvas { context, size in
            for item in visibleFaces(in: size) {
                let isHovered = item.face == hovered
                // Le facce più di taglio sono più scure, come per un'illuminazione frontale.
                let shade = 0.25 + 0.55 * item.facing
                context.fill(path(item.points),
                             with: .color(item.face.color.opacity(isHovered ? 0.85 : shade * 0.55)))
                context.stroke(path(item.points), with: .color(.primary.opacity(0.55)), lineWidth: 1)
                let center = CGPoint(x: item.points.map(\.x).reduce(0, +) / 4, y: item.points.map(\.y).reduce(0, +) / 4)
                context.opacity = min(1, 0.35 + item.facing)
                context.draw(Text(item.face.title).font(.system(size: 12, weight: .semibold)), at: center)
                context.opacity = 1
            }
        }
        .frame(width: Self.side, height: Self.side)
        .contentShape(Rectangle())
        .onContinuousHover { phase in
            switch phase {
            case .active(let location): hovered = face(at: location, in: CGSize(width: Self.side, height: Self.side))
            case .ended: hovered = nil
            }
        }
        // Trascinare il cubo ruota la camera, come trascinare lo sfondo; un semplice click sceglie la faccia.
        .gesture(DragGesture(minimumDistance: 4)
            .onChanged { value in
                onDrag(CGSize(width: value.translation.width - lastTranslation.width,
                              height: value.translation.height - lastTranslation.height))
                lastTranslation = value.translation
            }
            .onEnded { _ in lastTranslation = .zero })
        .onTapGesture(coordinateSpace: .local) { location in
            if let face = face(at: location, in: CGSize(width: Self.side, height: Self.side)) { onSelect(face) }
        }
        .help("Clic su una faccia: guarda la scena da quella direzione · Trascina: ruota la camera")
    }
}

#Preview("Cubo di orientamento") {
    HStack(spacing: 24) {
        ViewCubeView(yaw: -2.2, pitch: 0.5) { _ in }
        ViewCubeView(yaw: -Double.pi / 2, pitch: 0) { _ in }
    }
    .padding(30)
}
