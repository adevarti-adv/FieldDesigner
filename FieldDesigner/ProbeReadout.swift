//
//  ProbeReadout.swift
//  FieldDesigner
//

import SwiftUI

/// Pannello con il valore del campo nel punto sondato (usato dalle viste 2D e 3D).
struct ProbeReadout: View {
    let point: Vec3
    let field: Vec3
    let symbol: String
    let unit: String
    /// Piano di proiezione nella vista 2D (aggiunge la direzione del campo nel piano); nil in 3D.
    let plane: ProjectionPlane?
    /// Campo sui due lati, se il punto sta su una superficie carica (dove il campo non è continuo).
    var sides: FieldScene.SurfaceSides?
    /// Potenziale nel punto (V); nil se non disponibile.
    var potential: Double?
    var potentialUnit: String = "V"
    var potentialSymbol: String = "V"
    /// Il potenziale è definito a meno di una costante (sorgenti infinite).
    var potentialIsRelative = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("(x, y, z) = (\(f(point.x)), \(f(point.y)), \(f(point.z))) m")
            if let sides {
                Text("Su una distribuzione superficiale (\(sides.title)): il campo ha un salto")
                    .foregroundStyle(.secondary)
                sideLines(sides.positiveLabel, sides.positive)
                sideLines(sides.negativeLabel, sides.negative)
            } else {
                Text("|\(symbol)| = \(f(field.length)) \(unit)")
                    .fontWeight(.semibold)
                Text("\(symbol)x = \(f(field.x))   \(symbol)y = \(f(field.y))   \(symbol)z = \(f(field.z)) \(unit)")
            }
            if sides == nil, let plane {
                // Angolo del campo proiettato nel piano, dall'asse orizzontale verso il verticale.
                let angle = atan2(field[plane.vertical], field[plane.horizontal]) * 180 / .pi
                Text("Direzione nel piano \(plane.title): \(f(angle))°")
            }
            if let potential {
                Text("\(potentialSymbol) = \(f(potential)) \(potentialUnit)\(potentialIsRelative ? "  (relativo)" : "")")
                    .fontWeight(.semibold)
            }
        }
        .font(.system(size: 11).monospacedDigit())
        .padding(8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .fixedSize()
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func sideLines(_ label: String, _ value: Vec3) -> some View {
        Text("\(label): |\(symbol)| = \(f(value.length)) \(unit)")
            .fontWeight(.semibold)
        Text("   \(symbol)x = \(f(value.x))   \(symbol)y = \(f(value.y))   \(symbol)z = \(f(value.z))")
    }

    private func f(_ value: Double) -> String {
        String(format: "%.4g", value)
    }
}
