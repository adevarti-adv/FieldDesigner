//
//  Vec3.swift
//  FieldDesigner
//

import Foundation

/// Vettore 3D in coordinate "mondo" in metri (x a destra, y in avanti, z verso l'alto).
/// Nella vista 2D si usa il piano xy, cioè z = 0.
nonisolated struct Vec3: Hashable, Codable {
    var x: Double
    var y: Double
    var z: Double = 0

    static let zero = Vec3(x: 0, y: 0, z: 0)

    enum CodingKeys: String, CodingKey { case x, y, z }

    var lengthSquared: Double { x * x + y * y + z * z }
    var length: Double { lengthSquared.squareRoot() }

    /// Vettore di lunghezza 1 (o il vettore nullo se la lunghezza è zero).
    var normalized: Vec3 {
        let l = length
        return l > 0 ? self / l : .zero
    }

    func dot(_ o: Vec3) -> Double { x * o.x + y * o.y + z * o.z }

    func cross(_ o: Vec3) -> Vec3 {
        Vec3(x: y * o.z - z * o.y, y: z * o.x - x * o.z, z: x * o.y - y * o.x)
    }

    static func + (a: Vec3, b: Vec3) -> Vec3 { Vec3(x: a.x + b.x, y: a.y + b.y, z: a.z + b.z) }
    static func - (a: Vec3, b: Vec3) -> Vec3 { Vec3(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z) }
    static func * (a: Vec3, k: Double) -> Vec3 { Vec3(x: a.x * k, y: a.y * k, z: a.z * k) }
    static func / (a: Vec3, k: Double) -> Vec3 { Vec3(x: a.x / k, y: a.y / k, z: a.z / k) }
}

nonisolated extension Vec3 {
    /// Decodifica tollerante: i file salvati in 2D non hanno la coordinata z.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        x = try c.decode(Double.self, forKey: .x)
        y = try c.decode(Double.self, forKey: .y)
        z = try c.decodeIfPresent(Double.self, forKey: .z) ?? 0
    }
}

/// Uno dei tre assi cartesiani.
nonisolated enum Axis: Int, CaseIterable, Hashable {
    case x, y, z

    var name: String {
        switch self {
        case .x: "x"
        case .y: "y"
        case .z: "z"
        }
    }
}

/// Numero in forma compatta per etichette (senza code tipo 0.30000000000000004).
func compactNumber(_ value: Double) -> String {
    String(format: "%g", (value * 1e9).rounded() / 1e9)
}

nonisolated extension Vec3 {
    /// Versore dell'asse indicato.
    static func unit(_ axis: Axis) -> Vec3 {
        var v = Vec3.zero
        v[axis] = 1
        return v
    }

    /// Componente lungo l'asse indicato.
    subscript(_ axis: Axis) -> Double {
        get {
            switch axis {
            case .x: x
            case .y: y
            case .z: z
            }
        }
        set {
            switch axis {
            case .x: x = newValue
            case .y: y = newValue
            case .z: z = newValue
            }
        }
    }
}

/// Conversioni di coordinate. Gli angoli sono in gradi.
nonisolated extension Vec3 {
    /// Coordinate polari nel piano `plane`: raggio e angolo θ dall'asse orizzontale del piano
    /// (antiorario verso l'asse verticale). La coordinata normale al piano non entra.
    func polar(in plane: ProjectionPlane) -> (r: Double, theta: Double) {
        let u = self[plane.horizontal], v = self[plane.vertical]
        return (hypot(u, v), atan2(v, u) * 180 / .pi)
    }

    /// Copia con le componenti nel piano `plane` impostate da raggio e angolo (gradi); la normale resta invariata.
    func settingPolar(radius r: Double, theta: Double, in plane: ProjectionPlane) -> Vec3 {
        var p = self
        let t = theta * .pi / 180
        p[plane.horizontal] = r * cos(t)
        p[plane.vertical] = r * sin(t)
        return p
    }

    /// Coordinate sferiche (convenzione fisica): raggio, θ = angolo da +z (0°…180°), φ = angolo nel piano xy da +x.
    var spherical: (r: Double, theta: Double, phi: Double) {
        let r = length
        let theta = r > 0 ? acos(min(max(z / r, -1), 1)) * 180 / .pi : 0
        return (r, theta, atan2(y, x) * 180 / .pi)
    }

    init(sphericalRadius r: Double, theta: Double, phi: Double) {
        let t = theta * .pi / 180
        let p = phi * .pi / 180
        self.init(x: r * sin(t) * cos(p), y: r * sin(t) * sin(p), z: r * cos(t))
    }
}

/// Passo "tondo" (1, 2, 5 × 10ⁿ) più vicino a `raw`, per graduare assi e griglie.
nonisolated func niceStep(_ raw: Double) -> Double {
    guard raw.isFinite, raw > 0 else { return 1 }
    let magnitude = pow(10, floor(log10(raw)))
    let mantissa = raw / magnitude
    let nice: Double = mantissa < 1.5 ? 1 : mantissa < 3.5 ? 2 : mantissa < 7.5 ? 5 : 10
    return nice * magnitude
}

/// Rettangolo 2D nel piano xy, usato dalla vista 2D per la porzione visibile.
struct WorldRect {
    var minX: Double
    var maxX: Double
    var minY: Double
    var maxY: Double
}

/// Parallelepipedo 3D entro cui si tracciano le linee di campo.
nonisolated struct WorldBox: Hashable {
    var min: Vec3
    var max: Vec3

    func contains(_ p: Vec3) -> Bool {
        p.x >= min.x && p.x <= max.x &&
        p.y >= min.y && p.y <= max.y &&
        p.z >= min.z && p.z <= max.z
    }
}
