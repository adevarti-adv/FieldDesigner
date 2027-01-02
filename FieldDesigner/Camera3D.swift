//
//  Camera3D.swift
//  FieldDesigner
//

import Foundation
import CoreGraphics

/// Camera prospettica che orbita attorno a un punto osservato (asse z verso l'alto).
/// Fornisce la proiezione dei punti sullo schermo e il percorso inverso (raggi per il picking).
struct Camera3D {
    static let verticalFOV = 45.0 * Double.pi / 180

    let size: CGSize
    let distance: Double
    let position: Vec3
    let forward: Vec3
    let right: Vec3
    let up: Vec3
    /// Distanza focale in pixel.
    let focal: Double

    /// - Parameters:
    ///   - yaw: rotazione attorno a z (radianti); -90° guarda verso +y dall'asse -y, con x a destra.
    ///   - pitch: elevazione sopra il piano orizzontale (radianti).
    init(size: CGSize, yaw: Double, pitch: Double, distance: Double, target: Vec3) {
        self.size = size
        self.distance = distance
        let offset = Vec3(x: cos(pitch) * cos(yaw), y: cos(pitch) * sin(yaw), z: sin(pitch))
        position = target + offset * distance
        forward = offset * -1
        right = forward.cross(Vec3(x: 0, y: 0, z: 1)).normalized
        up = right.cross(forward)
        focal = Double(size.height) / (2 * tan(Self.verticalFOV / 2))
    }

    /// Piano vicino, in proporzione alla distanza dal punto osservato (che così non viene mai ritagliato, a qualunque
    /// scala: da un atomo a un pianeta).
    var nearPlane: Double { distance * 1e-3 }

    /// Dimensione in metri di un pixel a distanza `distance` dalla camera.
    var metersPerPixel: Double {
        focal > 0 ? distance / focal : 0
    }

    /// Profondità del punto lungo la direzione di vista (negativa se dietro la camera).
    func depth(of p: Vec3) -> Double {
        (p - position).dot(forward)
    }

    /// Proietta un punto del mondo sullo schermo; nil se è dietro (o troppo vicino alla) camera.
    func project(_ p: Vec3) -> (point: CGPoint, depth: Double)? {
        let v = p - position
        let depth = v.dot(forward)
        guard depth > nearPlane else { return nil }
        return (CGPoint(x: Double(size.width) / 2 + focal * v.dot(right) / depth,
                        y: Double(size.height) / 2 - focal * v.dot(up) / depth),
                depth)
    }

    /// Proietta un segmento ritagliandolo sul piano vicino; nil se è interamente dietro la camera.
    func projectSegment(_ a: Vec3, _ b: Vec3) -> (CGPoint, CGPoint)? {
        let da = (a - position).dot(forward)
        let db = (b - position).dot(forward)
        var start = a
        var end = b
        if da <= nearPlane && db <= nearPlane { return nil }
        if da <= nearPlane {
            start = a + (b - a) * ((nearPlane - da) / (db - da))
        } else if db <= nearPlane {
            end = b + (a - b) * ((nearPlane - db) / (da - db))
        }
        guard let ps = project(start), let pe = project(end) else { return nil }
        return (ps.point, pe.point)
    }

    /// Raggio uscente dalla camera attraverso il punto dello schermo.
    func ray(through point: CGPoint) -> (origin: Vec3, direction: Vec3) {
        let dx = (Double(point.x) - Double(size.width) / 2) / focal
        let dy = (Double(size.height) / 2 - Double(point.y)) / focal
        return (position, (forward + right * dx + up * dy).normalized)
    }

    /// Intersezione del raggio con il piano per `planePoint` di normale `normal`; nil se parallelo o dietro la camera.
    func intersect(through point: CGPoint, planePoint: Vec3, normal: Vec3) -> Vec3? {
        let r = ray(through: point)
        let denominator = r.direction.dot(normal)
        guard abs(denominator) > 1e-9 else { return nil }
        let t = (planePoint - r.origin).dot(normal) / denominator
        guard t > 0 else { return nil }
        return r.origin + r.direction * t
    }
}
