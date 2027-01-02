//
//  ReferenceValues.swift
//  FieldDesigner
//
//  Tabelle di valori noti (particelle, corpi celesti, velocità e distanze tipiche) da cui scegliere
//  le grandezze degli elementi inseriti nelle simulazioni. Tutti i valori sono in unità SI.
//

import Foundation

/// Oggetto fisico noto: una particella, un nucleo, uno ione oppure un corpo celeste.
nonisolated struct ReferenceObject: Identifiable, Hashable {
    let name: String
    /// Carica elettrica in coulomb (0 per gli oggetti di cui interessa solo la massa).
    let charge: Double
    /// Massa in chilogrammi.
    let mass: Double
    /// Raggio medio in metri, se l'oggetto ha dimensioni note.
    let radius: Double?

    var id: String { name }

    init(_ name: String, charge: Double = 0, mass: Double, radius: Double? = nil) {
        self.name = name
        self.charge = charge
        self.mass = mass
        self.radius = radius
    }

    /// Grandezza che genera il campo: la carica per il campo elettrico, la massa per quello gravitazionale.
    func strength(for kind: FieldKind) -> Double {
        kind == .electric ? charge : mass
    }

    /// Densità media (C/m³ o kg/m³) di una sfera piena con il raggio e la grandezza dell'oggetto.
    func meanDensity(for kind: FieldKind) -> Double? {
        guard let radius, radius > 0 else { return nil }
        return strength(for: kind) / (4.0 / 3.0 * Double.pi * radius * radius * radius)
    }
}

/// Gruppo di oggetti con un titolo, per le sezioni dei menu.
nonisolated struct ReferenceGroup: Identifiable {
    let title: String
    let objects: [ReferenceObject]

    var id: String { title }
}

/// Grandezza tipica con un nome: una velocità o una distanza.
nonisolated struct ReferenceQuantity: Identifiable, Hashable {
    let name: String
    let value: Double

    var id: String { name }

    init(_ name: String, _ value: Double) {
        self.name = name
        self.value = value
    }
}

nonisolated enum ReferenceTables {
    /// Carica elementare (valore esatto, SI 2019).
    static let e = 1.602176634e-19

    // MARK: - Particelle e corpi

    static func groups(for kind: FieldKind) -> [ReferenceGroup] {
        kind == .electric ? electricGroups : gravitationalGroups
    }

    /// Oggetti dei gruppi che hanno un raggio noto (si possono inserire come sfere).
    static func objectsWithRadius(for kind: FieldKind) -> [ReferenceGroup] {
        groups(for: kind).compactMap { group in
            let objects = group.objects.filter { $0.radius != nil }
            return objects.isEmpty ? nil : ReferenceGroup(title: group.title, objects: objects)
        }
    }

    static let electricGroups: [ReferenceGroup] = [
        ReferenceGroup(title: "Particelle elementari", objects: [
            ReferenceObject("Elettrone", charge: -e, mass: 9.1093837015e-31),
            ReferenceObject("Positrone", charge: e, mass: 9.1093837015e-31),
            ReferenceObject("Muone", charge: -e, mass: 1.883531627e-28),
            ReferenceObject("Protone", charge: e, mass: 1.67262192369e-27, radius: 8.414e-16),
        ]),
        ReferenceGroup(title: "Nuclei", objects: [
            ReferenceObject("Deuterone", charge: e, mass: 3.3435837724e-27, radius: 2.1278e-15),
            ReferenceObject("Particella alfa (nucleo di elio)", charge: 2 * e, mass: 6.6446573357e-27, radius: 1.6785e-15),
            ReferenceObject("Nucleo di uranio 238", charge: 92 * e, mass: 3.9522e-25, radius: 7.44e-15),
        ]),
        ReferenceGroup(title: "Ioni", objects: [
            ReferenceObject("Ione sodio (Na+)", charge: e, mass: 3.8175e-26, radius: 1.02e-10),
            ReferenceObject("Ione cloro (Cl-)", charge: -e, mass: 5.887e-26, radius: 1.81e-10),
        ]),
    ]

    static let gravitationalGroups: [ReferenceGroup] = [
        ReferenceGroup(title: "Sole e pianeti", objects: [
            ReferenceObject("Sole", mass: 1.98847e30, radius: 6.957e8),
            ReferenceObject("Mercurio", mass: 3.3011e23, radius: 2.4397e6),
            ReferenceObject("Venere", mass: 4.8675e24, radius: 6.0518e6),
            ReferenceObject("Terra", mass: 5.9722e24, radius: 6.371e6),
            ReferenceObject("Marte", mass: 6.4171e23, radius: 3.3895e6),
            ReferenceObject("Giove", mass: 1.8982e27, radius: 6.9911e7),
            ReferenceObject("Saturno", mass: 5.6834e26, radius: 5.8232e7),
            ReferenceObject("Urano", mass: 8.6810e25, radius: 2.5362e7),
            ReferenceObject("Nettuno", mass: 1.02413e26, radius: 2.4622e7),
            ReferenceObject("Plutone (pianeta nano)", mass: 1.303e22, radius: 1.1883e6),
        ]),
        ReferenceGroup(title: "Satelliti naturali", objects: [
            ReferenceObject("Luna", mass: 7.342e22, radius: 1.7374e6),
            ReferenceObject("Io", mass: 8.9319e22, radius: 1.8216e6),
            ReferenceObject("Europa", mass: 4.7998e22, radius: 1.5608e6),
            ReferenceObject("Ganimede", mass: 1.4819e23, radius: 2.6341e6),
            ReferenceObject("Callisto", mass: 1.0759e23, radius: 2.4103e6),
            ReferenceObject("Titano", mass: 1.3452e23, radius: 2.5747e6),
        ]),
        ReferenceGroup(title: "Oggetti comuni", objects: [
            ReferenceObject("Persona (70 kg)", mass: 70),
            ReferenceObject("Automobile (1500 kg)", mass: 1500),
            ReferenceObject("Stazione spaziale internazionale", mass: 4.2e5),
        ]),
    ]

    // MARK: - Velocità e distanze

    static func velocities(for kind: FieldKind) -> [ReferenceQuantity] {
        kind == .electric ? [
            ReferenceQuantity("Elettrone nell'atomo di idrogeno (1ª orbita di Bohr)", 2.18769126e6),
            ReferenceQuantity("Elettrone accelerato da 100 V", 5.931e6),
            ReferenceQuantity("Protone accelerato da 1 kV", 4.377e5),
        ] : [
            ReferenceQuantity("Luna attorno alla Terra", 1.022e3),
            ReferenceQuantity("Velocità di fuga dalla Luna", 2.38e3),
            ReferenceQuantity("Prima velocità cosmica (orbita radente alla Terra)", 7.905e3),
            ReferenceQuantity("Velocità di fuga dalla Terra", 1.1186e4),
            ReferenceQuantity("Terra attorno al Sole", 2.978e4),
            ReferenceQuantity("Velocità di fuga dal Sole a 1 UA", 4.21e4),
        ]
    }

    static func distances(for kind: FieldKind) -> [ReferenceQuantity] {
        kind == .electric ? [
            ReferenceQuantity("Raggio di Bohr (protone-elettrone nell'idrogeno)", 5.29177210903e-11),
            ReferenceQuantity("Distanza Na+ - Cl- nel sale da cucina", 2.82e-10),
        ] : [
            ReferenceQuantity("Raggio dell'orbita della ISS", 6.778e6),
            ReferenceQuantity("Raggio dell'orbita geostazionaria", 4.2164e7),
            ReferenceQuantity("Terra - Luna", 3.844e8),
            ReferenceQuantity("Giove - Io", 4.217e8),
            ReferenceQuantity("Giove - Europa", 6.711e8),
            ReferenceQuantity("Giove - Ganimede", 1.0704e9),
            ReferenceQuantity("Giove - Callisto", 1.8827e9),
            ReferenceQuantity("Saturno - Titano", 1.22187e9),
            ReferenceQuantity("Sole - Mercurio", 5.791e10),
            ReferenceQuantity("Sole - Venere", 1.082e11),
            ReferenceQuantity("Sole - Terra (1 UA)", 1.495978707e11),
            ReferenceQuantity("Sole - Marte", 2.279e11),
            ReferenceQuantity("Sole - Giove", 7.786e11),
            ReferenceQuantity("Sole - Saturno", 1.4335e12),
            ReferenceQuantity("Sole - Urano", 2.8725e12),
            ReferenceQuantity("Sole - Nettuno", 4.4951e12),
            ReferenceQuantity("Sole - Plutone", 5.906e12),
        ]
    }
}

// MARK: - Formato dei campi numerici

/// Formato dei campi numerici: fino a 6 cifre significative, in notazione scientifica ("1,6022e-19") fuori
/// dall'intervallo 1e-4 ... 1e7, in modo che cariche e masse atomiche o astronomiche siano leggibili e si possano
/// digitare. Accetta anche la notazione scientifica in ingresso ("e" o "E").
nonisolated struct SmartNumberFormat: ParseableFormatStyle {
    var parseStrategy: Strategy { Strategy() }

    func format(_ value: Double) -> String {
        let magnitude = abs(value)
        let plain = FloatingPointFormatStyle<Double>.number.precision(.significantDigits(1...6))
        guard magnitude.isFinite, magnitude != 0, magnitude < 1e-4 || magnitude >= 1e7 else {
            return value.formatted(plain)
        }
        var exponent = Int(floor(log10(magnitude)))
        var mantissa = value / pow(10, Double(exponent))
        if abs(mantissa) >= 9.9999995 {
            mantissa /= 10
            exponent += 1
        }
        return mantissa.formatted(plain.grouping(.never)) + "e\(exponent)"
    }

    nonisolated struct Strategy: ParseStrategy {
        func parse(_ value: String) throws -> Double {
            let text = value.trimmingCharacters(in: .whitespaces)
            let parts = text.lowercased().split(separator: "e", maxSplits: 1, omittingEmptySubsequences: false)
            let style = FloatingPointFormatStyle<Double>.number
            guard parts.count == 2 else { return try Double(text, format: style) }
            let mantissa = try Double(String(parts[0]), format: style)
            guard let exponent = Int(parts[1].trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "+", with: "")) else {
                throw CocoaError(.formatting)
            }
            return mantissa * pow(10, Double(exponent))
        }
    }
}

extension FormatStyle where Self == SmartNumberFormat {
    static var smart: SmartNumberFormat { SmartNumberFormat() }
}

// MARK: - Inserimento nella scena

extension FieldScene {
    /// Aggiunge una sorgente puntiforme con la carica o la massa dell'oggetto, in un punto libero dell'asse x
    /// (l'origine se la scena è vuota).
    func addReferencePoint(_ object: ReferenceObject) {
        let x = sources.isEmpty ? 0 : viewWidth / 4 * Double(sources.count)
        sources.append(FieldSource(position: Vec3(x: x, y: 0, z: 0), strength: object.strength(for: fieldKind)))
    }

    /// Aggiunge una sfera piena con il raggio e la carica (o la massa) dell'oggetto, a densità uniforme, e inquadra la
    /// vista sulla sfera. Se ci sono già sfere, la nuova è appoggiata a destra dell'ultima, a distanza pari al suo raggio.
    func addReferenceBall(_ object: ReferenceObject) {
        guard let radius = object.radius, let density = object.meanDensity(for: fieldKind) else { return }
        let occupied = volumeCharges.filter { $0.shape == .ball }.map { $0.center.x + $0.radius }.max()
        let x = occupied.map { $0 + 2 * radius } ?? 0
        let center = Vec3(x: x, y: 0, z: 0)
        volumeCharges.append(VolumeCharge(shape: .ball, center: center, radius: radius, density: density))
        frameView(on: center, radius: radius)
    }

    /// Adatta la vista 2D o 3D a un oggetto sferico di dato centro e raggio (zoom e posizione).
    func frameView(on center: Vec3, radius: Double) {
        viewCenter = center
        viewWidth = max(radius * 5, 1e-12)
        cameraTarget = center
        cameraDistance = max(radius * 10, 1e-12)
    }

    /// Sostituisce una sfera esistente con i valori dell'oggetto: raggio e densità media.
    func applyReference(_ object: ReferenceObject, toBall id: UUID) {
        guard let radius = object.radius, let density = object.meanDensity(for: fieldKind),
              let index = volumeCharges.firstIndex(where: { $0.id == id }) else { return }
        volumeCharges[index].radius = radius
        volumeCharges[index].density = density
        frameView(on: volumeCharges[index].center, radius: radius)
    }
}
