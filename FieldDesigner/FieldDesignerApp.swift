//
//  FieldDesignerApp.swift
//  FieldDesigner
//
//  Created by Antonio De Varti on 30/12/2026.
//

import SwiftUI

@main
struct FieldDesignerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        // Guida in linea: si apre dal menu Aiuto (⌘?) o dal pulsante della barra degli strumenti.
        Window("Guida di \(HelpContent.appName)", id: HelpWindow.id) {
            HelpView()
        }
        .commands { HelpCommands() }
    }
}

enum HelpWindow {
    static let id = "guida"
}

/// Sostituisce la voce predefinita del menu Aiuto con la guida dell'applicazione.
struct HelpCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .help) {
            Button("Guida di \(HelpContent.appName)") {
                openWindow(id: HelpWindow.id)
            }
            .keyboardShortcut("?", modifiers: .command)
        }
    }
}
