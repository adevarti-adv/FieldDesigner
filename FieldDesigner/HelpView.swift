//
//  HelpView.swift
//  FieldDesigner
//

import SwiftUI

/// Guida in linea: elenco degli argomenti a sinistra, testo a destra, con ricerca. Il contenuto è in `HelpContent`.
struct HelpView: View {
    @State private var selection: HelpTopic.ID? = HelpContent.topics.first?.id
    @State private var searchText = ""

    /// Argomenti che contengono il testo cercato (nel titolo o in un paragrafo).
    private var visibleTopics: [HelpTopic] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return HelpContent.topics }
        return HelpContent.topics.filter { topic in
            topic.title.localizedStandardContains(query)
                || topic.blocks.contains { $0.plainText.localizedStandardContains(query) }
        }
    }

    var body: some View {
        NavigationSplitView {
            List(visibleTopics, selection: $selection) { topic in
                Label(topic.title, systemImage: topic.symbol)
                    .tag(topic.id)
            }
            .navigationSplitViewColumnWidth(min: 230, ideal: 260)
            .overlay {
                if visibleTopics.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
        } detail: {
            if let topic = HelpContent.topics.first(where: { $0.id == selection }) {
                ScrollView {
                    HelpTopicView(topic: topic, highlight: searchText)
                        .frame(maxWidth: 720, alignment: .leading)
                        .padding(24)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .id(topic.id)
            } else {
                ContentUnavailableView("Scegli un argomento", systemImage: "book")
            }
        }
        .searchable(text: $searchText, placement: .sidebar, prompt: "Cerca nella guida")
        .navigationTitle("Guida di \(HelpContent.appName)")
        .onChange(of: searchText) {
            // Se l'argomento scelto non contiene il testo cercato si passa al primo che lo contiene.
            if let first = visibleTopics.first, !visibleTopics.contains(where: { $0.id == selection }) {
                selection = first.id
            }
        }
        .frame(minWidth: 760, minHeight: 480)
    }
}

/// Un argomento: titolo e blocchi.
private struct HelpTopicView: View {
    let topic: HelpTopic
    let highlight: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(topic.title)
                .font(.largeTitle.bold())
            ForEach(Array(topic.blocks.enumerated()), id: \.offset) { _, block in
                blockView(block)
            }
        }
        .textSelection(.enabled)
    }

    @ViewBuilder
    private func blockView(_ block: HelpBlock) -> some View {
        switch block {
        case .heading(let text):
            Text(text)
                .font(.title3.bold())
                .padding(.top, 8)
        case .paragraph(let text):
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        case .bullets(let items):
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("•")
                        Text(item).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        case .steps(let items):
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(index + 1).")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                        Text(item).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        case .note(let text):
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "lightbulb")
                    .foregroundStyle(.orange)
                Text(text).fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
        case .formula(let text):
            Text(text)
                .font(.system(.body, design: .serif).italic())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
        case .table(let header, let rows):
            tableView(header: header, rows: rows)
        }
    }

    private func tableView(header: [String], rows: [[String]]) -> some View {
        Grid(alignment: .topLeading, horizontalSpacing: 16, verticalSpacing: 8) {
            GridRow {
                ForEach(Array(header.enumerated()), id: \.offset) { _, title in
                    Text(title).bold()
                }
            }
            Divider()
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                GridRow {
                    ForEach(Array(row.enumerated()), id: \.offset) { column, cell in
                        Text(cell)
                            .fontWeight(column == 0 ? .medium : .regular)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
    }
}

extension HelpBlock {
    /// Testo del blocco, per la ricerca.
    nonisolated var plainText: String {
        switch self {
        case .heading(let text), .paragraph(let text), .note(let text), .formula(let text): text
        case .bullets(let items), .steps(let items): items.joined(separator: " ")
        case .table(let header, let rows): (header + rows.flatMap { $0 }).joined(separator: " ")
        }
    }
}

#Preview("Guida") {
    HelpView()
        .frame(width: 900, height: 600)
}
