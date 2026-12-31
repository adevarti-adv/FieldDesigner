//
//  ChargeActivation.swift
//  FieldDesigner
//

import SwiftUI

/// Indicatore "attiva" di una sorgente. Vale true se nel file non c'è (file salvati prima dell'introduzione),
/// così le configurazioni vecchie si aprono con tutte le sorgenti attive.
@propertyWrapper
nonisolated struct Activation: Codable, Hashable {
    var wrappedValue: Bool

    init(wrappedValue: Bool = true) {
        self.wrappedValue = wrappedValue
    }

    init(from decoder: Decoder) throws {
        wrappedValue = try decoder.singleValueContainer().decode(Bool.self)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(wrappedValue)
    }
}

nonisolated extension KeyedDecodingContainer {
    /// Chiave assente: la sorgente è attiva.
    func decode(_ type: Activation.Type, forKey key: Key) throws -> Activation {
        try decodeIfPresent(type, forKey: key) ?? Activation()
    }
}

/// Colore di una sorgente: rosso se positiva, blu se negativa, grigio se disattivata.
/// Le masse del campo gravitazionale sono arancioni.
func chargeColor(_ value: Double, enabled: Bool, gravitational: Bool = false) -> Color {
    guard enabled else { return Color.gray.opacity(0.45) }
    return gravitational ? .orange : (value >= 0 ? .red : .blue)
}
