//
//  LineCharge.swift
//  FieldDesigner
//

import Foundation

/// Distribuzione lineare di carica con densità uniforme λ (in C/m).
///
/// Il campo si calcola con formule esatte (segmento, filo infinito, anello sull'asse);
/// per l'anello fuori asse, dove non esiste una formula elementare, si somma il contributo
/// di tanti elementi dq = λ·R·dφ (regola dei trapezi, che per funzioni periodiche converge in modo esponenziale).
nonisolated struct LineCharge: Identifiable, Hashable, Codable {
    enum Shape: String, Codable, CaseIterable, Identifiable {
        case segment, ring, infiniteLine

        var id: Self { self }

        var title: String {
            switch self {
            case .segment: "Segmento"
            case .ring: "Anello"
            case .infiniteLine: "Filo infinito"
            }
        }
    }

    var id = UUID()
    var shape: Shape
    /// Segmento: primo estremo. Anello: centro. Filo infinito: un punto del filo.
    var start: Vec3
    /// Segmento: secondo estremo (non usato dalle altre forme).
    var end: Vec3
    /// Anello: normale al piano dell'anello. Filo infinito: direzione del filo (non usato dal segmento).
    var direction: Vec3
    /// Raggio dell'anello in metri (non usato dalle altre forme).
    var radius: Double
    /// Densità lineare di carica in C/m, con segno.
    var density: Double
    /// Distribuzione disattivata: resta nello scenario ma non genera campo.
    @Activation var isEnabled = true

    init(shape: Shape, start: Vec3 = .zero, end: Vec3 = Vec3(x: 1, y: 0, z: 0),
         direction: Vec3 = Vec3(x: 0, y: 0, z: 1), radius: Double = 1, density: Double) {
        self.shape = shape
        self.start = start
        self.end = end
        self.direction = direction
        self.radius = radius
        self.density = density
    }

    // MARK: - Geometria

    /// Versore lungo il segmento o il filo, oppure normale all'anello.
    var unitDirection: Vec3 {
        let v = shape == .segment ? end - start : direction
        let length = v.length
        return length > 1e-12 ? v / length : (shape == .segment ? Vec3(x: 1, y: 0, z: 0) : Vec3(x: 0, y: 0, z: 1))
    }

    /// Lunghezza in metri (infinita per il filo).
    var length: Double {
        switch shape {
        case .segment: (end - start).length
        case .ring: 2 * Double.pi * abs(radius)
        case .infiniteLine: .infinity
        }
    }

    /// Carica totale in coulomb; per il filo infinito si usa `infiniteLength` come lunghezza di riferimento.
    func totalCharge(infiniteLength: Double) -> Double {
        density * (shape == .infiniteLine ? infiniteLength : length)
    }

    /// Due versori ortogonali fra loro e a `n`.
    static func perpendicularBasis(to n: Vec3) -> (Vec3, Vec3) {
        let helper = abs(n.z) < 0.9 ? Vec3(x: 0, y: 0, z: 1) : Vec3(x: 1, y: 0, z: 0)
        let e1 = n.cross(helper).normalized
        let e2 = n.cross(e1).normalized
        return (e1, e2)
    }

    /// Punto della distribuzione più vicino a `p`.
    func closestPoint(to p: Vec3) -> Vec3 {
        switch shape {
        case .segment:
            let d = end - start
            let l2 = d.lengthSquared
            guard l2 > 1e-24 else { return start }
            let t = min(max((p - start).dot(d) / l2, 0), 1)
            return start + d * t
        case .infiniteLine:
            let t = unitDirection
            return start + t * (p - start).dot(t)
        case .ring:
            let n = unitDirection
            let q = p - start
            let inPlane = q - n * q.dot(n)
            let rho = inPlane.length
            let radial = rho > 1e-12 ? inPlane / rho : Self.perpendicularBasis(to: n).0
            return start + radial * abs(radius)
        }
    }

    func distance(to p: Vec3) -> Double {
        (p - closestPoint(to: p)).length
    }

    /// Punti equidistribuiti sulla distribuzione, con la tangente in ciascuno. Il filo infinito si
    /// campiona per `extent` metri da una parte e dall'altra del punto più vicino a `focus`.
    func samplePoints(count: Int, focus: Vec3, extent: Double) -> [(point: Vec3, tangent: Vec3)] {
        let n = max(count, 1)
        switch shape {
        case .segment:
            let t = unitDirection
            return (0..<n).map { i in (start + (end - start) * ((Double(i) + 0.5) / Double(n)), t) }
        case .infiniteLine:
            let t = unitDirection
            let origin = closestPoint(to: focus)
            return (0..<n).map { i in (origin + t * (extent * (2 * (Double(i) + 0.5) / Double(n) - 1)), t) }
        case .ring:
            let (e1, e2) = Self.perpendicularBasis(to: unitDirection)
            return (0..<n).map { i in
                let phi = 2 * Double.pi * (Double(i) + 0.5) / Double(n)
                let radial = e1 * cos(phi) + e2 * sin(phi)
                return (start + radial * abs(radius), e2 * cos(phi) - e1 * sin(phi))
            }
        }
    }

    /// Poligonale per disegnare la distribuzione.
    func outline(focus: Vec3, extent: Double) -> [Vec3] {
        switch shape {
        case .segment:
            return [start, end]
        case .infiniteLine:
            let origin = closestPoint(to: focus)
            let t = unitDirection
            return [origin - t * extent, origin + t * extent]
        case .ring:
            let (e1, e2) = Self.perpendicularBasis(to: unitDirection)
            return (0...96).map { i in
                let phi = 2 * Double.pi * Double(i) / 96
                return start + (e1 * cos(phi) + e2 * sin(phi)) * abs(radius)
            }
        }
    }

    /// Punti che delimitano la distribuzione, per dimensionare l'area in cui si tracciano le linee
    /// (vuoto per il filo infinito).
    var anchorPoints: [Vec3] {
        switch shape {
        case .segment:
            return [start, end]
        case .ring:
            let r = abs(radius)
            return [start + Vec3(x: r, y: r, z: r), start - Vec3(x: r, y: r, z: r)]
        case .infiniteLine:
            return []
        }
    }
}
