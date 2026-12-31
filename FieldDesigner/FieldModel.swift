//
//  FieldModel.swift
//  FieldDesigner
//

import Foundation

/// Sorgente puntiforme di un campo (carica, massa, filo percorso da corrente, ...).
/// `strength` è l'intensità con segno: il suo significato dipende dal `FieldModel`.
nonisolated struct FieldSource: Identifiable, Hashable, Codable {
    var id = UUID()
    var position: Vec3
    var strength: Double
    /// Sorgente disattivata: resta nello scenario ma non genera campo.
    @Activation var isEnabled = true
}

/// Un tipo di campo vettoriale generato da una distribuzione di sorgenti.
///
/// Per aggiungere un nuovo campo (magnetico, gravitazionale, ...) basta
/// implementare questo protocollo: il tracciamento delle linee e la vista
/// non dipendono dal tipo di campo.
nonisolated protocol FieldModel: Sendable {
    /// Nome del campo, es. "Campo elettrico".
    var name: String { get }
    /// Nome della grandezza sorgente, es. "Carica".
    var sourceName: String { get }
    /// Unità di misura (normalizzata) della sorgente, es. "q".
    var sourceUnit: String { get }
    /// Simbolo del vettore campo, es. "E".
    var fieldSymbol: String { get }
    /// Unità di misura del campo, es. "N/C".
    var fieldUnit: String { get }

    /// Vettore campo nel punto `point` dovuto a tutte le `sources`.
    func field(at point: Vec3, sources: [FieldSource]) -> Vec3

    /// Vettore campo nel punto `point` dovuto a distribuzioni lineari di sorgente (densità in unità/m).
    func field(at point: Vec3, lineCharges: [LineCharge]) -> Vec3

    /// Vettore campo nel punto `point` dovuto a distribuzioni superficiali di sorgente (densità in unità/m²).
    func field(at point: Vec3, surfaceCharges: [SurfaceCharge]) -> Vec3

    /// Vettore campo nel punto `point` dovuto a distribuzioni volumiche di sorgente (densità in unità/m³).
    func field(at point: Vec3, volumeCharges: [VolumeCharge]) -> Vec3

    /// Unità di misura del potenziale (vuota se il campo non ne ha uno).
    var potentialUnit: String { get }

    /// Simbolo del potenziale, es. "V".
    var potentialSymbol: String { get }

    /// +1 se le linee di campo escono dalle sorgenti positive, −1 se vi entrano (campo gravitazionale).
    var sourceSign: Double { get }

    /// Potenziale nel punto `point` dovuto a tutte le sorgenti; nil se il campo non ha un potenziale scalare.
    func potential(at point: Vec3, sources: [FieldSource], lineCharges: [LineCharge], surfaceCharges: [SurfaceCharge],
                   volumeCharges: [VolumeCharge]) -> Double?
}

nonisolated extension FieldModel {
    var potentialUnit: String { "" }
    var potentialSymbol: String { "V" }
    var sourceSign: Double { 1 }

    func potential(at point: Vec3, sources: [FieldSource], lineCharges: [LineCharge], surfaceCharges: [SurfaceCharge],
                   volumeCharges: [VolumeCharge]) -> Double? { nil }

    /// Per i campi che non prevedono distribuzioni lineari il contributo è nullo.
    func field(at point: Vec3, lineCharges: [LineCharge]) -> Vec3 { .zero }

    /// Per i campi che non prevedono distribuzioni superficiali il contributo è nullo.
    func field(at point: Vec3, surfaceCharges: [SurfaceCharge]) -> Vec3 { .zero }

    /// Per i campi che non prevedono distribuzioni volumiche il contributo è nullo.
    func field(at point: Vec3, volumeCharges: [VolumeCharge]) -> Vec3 { .zero }
}
