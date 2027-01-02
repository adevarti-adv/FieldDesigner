//
//  FieldDesignerApp.swift
//  FieldDesigner
//
//  Created by Antonio De Varti on 30/12/2026.
//

import SwiftUI
import Observation

@main
struct FieldDesignerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        // Voce Guida del menu Aiuto (⌘?).
        .commands { HelpCommands() }
        // Guida in linea: si apre dal menu Aiuto o dal pulsante della barra degli strumenti.
        // Sull'iPad non esistono finestre secondarie: la guida è un foglio presentato da ContentView.
        #if os(macOS)
        Window("Guida di \(HelpContent.appName)", id: HelpWindow.id) {
            HelpView()
        }
        #endif
    }
}

enum HelpWindow {
    static let id = "guida"
}

/// Sostituisce la voce predefinita del menu Aiuto con la guida dell'applicazione.
struct HelpCommands: Commands {
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #endif

    var body: some Commands {
        CommandGroup(replacing: .help) {
            Button("Guida di \(HelpContent.appName)") {
                #if os(macOS)
                openWindow(id: HelpWindow.id)
                #else
                HelpPresenter.shared.isShown = true
                #endif
            }
            .keyboardShortcut("?", modifiers: .command)
        }
    }
}

#if !os(macOS)
/// Stato della guida sull'iPad, dove si presenta come foglio.
@Observable
final class HelpPresenter {
    static let shared = HelpPresenter()
    var isShown = false
}
#endif
