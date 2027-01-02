//
//  PlatformText.swift
//  FieldDesigner
//

import Foundation

/// Adatta a iPad i testi scritti per il Mac (mouse e tastiera): gesti al posto di tasto destro, rotella e modificatori.
/// Sul Mac il testo resta invariato.
func platformText(_ text: String) -> String {
    #if os(macOS)
    return text
    #else
    let replacements: [(String, String)] = [
        ("Destro + trascina: sposta · Rotella: zoom", "Due dita: sposta · Pizzico: zoom"),
        ("Destro + trascina: sposta", "Due dita: sposta"),
        ("Click sinistro: valore del campo", "Tocca: valore del campo"),
        ("⌘ + trascina: ruota", "interruttore Ruota"),
        ("⇧ + trascina: quota di", "interruttore Quota: trascina la quota di"),
        ("⇧ + trascinare", "con l'interruttore Quota, trascinare"),
        ("⌥ per densità negativa", "interruttore Negativa per densità negativa"),
        ("Click: ", "Tocca: "),
        ("click", "tocco"),
        ("Click", "Tocco"),
    ]
    var result = text
    for (from, to) in replacements { result = result.replacingOccurrences(of: from, with: to) }
    return result
    #endif
}
