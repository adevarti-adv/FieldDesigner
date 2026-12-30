//
//  FieldConfigurationDocument.swift
//  FieldDesigner
//

import SwiftUI
import UniformTypeIdentifiers

/// Documento JSON che contiene la configurazione delle sorgenti.
struct FieldConfigurationDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    var content: FieldConfiguration

    init(content: FieldConfiguration) {
        self.content = content
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        content = try JSONDecoder().decode(FieldConfiguration.self, from: data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return FileWrapper(regularFileWithContents: try encoder.encode(content))
    }
}
