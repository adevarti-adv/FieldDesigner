//
//  GeneraManuale.swift
//
//  Genera il manuale dell'utente in PDF (carattere Arial) a partire da `HelpContent.swift`, lo stesso
//  contenuto della guida in linea. Si lancia con `Manuale/genera.sh`.
//

import Foundation
import CoreGraphics
import CoreText

// MARK: - Parametri di pagina

let pageWidth: CGFloat = 595.28, pageHeight: CGFloat = 841.89
let marginLeft: CGFloat = 64, marginRight: CGFloat = 64, marginTop: CGFloat = 70, marginBottom: CGFloat = 72
let textWidth = pageWidth - marginLeft - marginRight

// MARK: - Caratteri (Arial)

func arial(_ name: String, _ size: CGFloat) -> CTFont {
    let font = CTFontCreateWithName(name as CFString, size, nil)
    let actual = CTFontCopyPostScriptName(font) as String
    guard actual == name else {
        FileHandle.standardError.write(Data("Carattere \(name) non disponibile (ottenuto \(actual))\n".utf8))
        exit(1)
    }
    return font
}

let regular = { (s: CGFloat) in arial("ArialMT", s) }
let bold = { (s: CGFloat) in arial("Arial-BoldMT", s) }
let italic = { (s: CGFloat) in arial("Arial-ItalicMT", s) }

// MARK: - Testo: i simboli dei tasti non esistono in Arial e si scrivono a parole

func pdfText(_ text: String) -> String {
    var t = text
    let replacements: [(String, String)] = [
        ("⌥ (Opzione)", "Opzione"), ("⇧⌘", "Maiusc+Cmd+"), ("⌘ +", "Cmd +"), ("⇧ +", "Maiusc +"),
        ("⌘?", "Cmd+?"), ("⌘", "Cmd+"), ("⇧", "Maiusc"), ("⌥", "Opzione"), ("⁹", "^9")
    ]
    for (a, b) in replacements { t = t.replacingOccurrences(of: a, with: b) }
    // «Cmd+» seguito da uno spazio o da una chiusura non ha il tasto: si toglie il «+».
    t = t.replacingOccurrences(of: "Cmd+ ", with: "Cmd ").replacingOccurrences(of: "Cmd+)", with: "Cmd)")
    return t
}

// MARK: - Impaginazione

struct Colors {
    static let text = CGColor(gray: 0.08, alpha: 1)
    static let secondary = CGColor(gray: 0.4, alpha: 1)
    static let accent = CGColor(red: 0.10, green: 0.28, blue: 0.62, alpha: 1)
    static let header = CGColor(gray: 0.90, alpha: 1)
    static let note = CGColor(red: 1.0, green: 0.95, blue: 0.82, alpha: 1)
    static let noteBar = CGColor(red: 0.93, green: 0.60, blue: 0.10, alpha: 1)
    static let rule = CGColor(gray: 0.75, alpha: 1)
}

func attributed(_ text: String, font: CTFont, color: CGColor = Colors.text) -> NSAttributedString {
    NSAttributedString(string: pdfText(text), attributes: [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): color
    ])
}

/// Righe di testo spezzate alla larghezza data.
func breakLines(_ text: NSAttributedString, width: CGFloat) -> [CTLine] {
    let typesetter = CTTypesetterCreateWithAttributedString(text as CFAttributedString)
    var lines: [CTLine] = []
    var start = 0
    let length = text.length
    while start < length {
        let count = CTTypesetterSuggestLineBreak(typesetter, start, Double(width))
        guard count > 0 else { break }
        lines.append(CTTypesetterCreateLine(typesetter, CFRange(location: start, length: count)))
        start += count
    }
    return lines
}

func naturalWidth(_ text: NSAttributedString) -> CGFloat {
    let line = CTLineCreateWithAttributedString(text as CFAttributedString)
    return CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
}

final class Layout {
    let context: CGContext
    var pageNumber = 0
    /// Distanza dal bordo superiore della pagina del punto in cui si scrive.
    var y: CGFloat = marginTop
    var topicPages: [String: Int] = [:]
    var tocEntries: [(title: String, page: Int)] = []
    let pageForTopic: [String: Int]

    init(context: CGContext, pageForTopic: [String: Int]) {
        self.context = context
        self.pageForTopic = pageForTopic
    }

    var bottomLimit: CGFloat { pageHeight - marginBottom }
    func remaining() -> CGFloat { bottomLimit - y }

    func newPage(footer: Bool = true) {
        if pageNumber > 0 { finishPage() }
        pageNumber += 1
        context.beginPDFPage(nil)
        y = marginTop
        showsFooter = footer
    }

    private var showsFooter = true

    func finishPage() {
        if showsFooter {
            let rule = CGMutablePath()
            rule.move(to: CGPoint(x: marginLeft, y: marginBottom - 14))
            rule.addLine(to: CGPoint(x: pageWidth - marginRight, y: marginBottom - 14))
            context.setStrokeColor(Colors.rule)
            context.setLineWidth(0.5)
            context.addPath(rule)
            context.strokePath()
            let left = attributed("\(HelpContent.appName) – \(HelpContent.manualTitle)", font: regular(8.5),
                                  color: Colors.secondary)
            drawLine(CTLineCreateWithAttributedString(left as CFAttributedString), x: marginLeft,
                     baselineFromBottom: marginBottom - 30)
            let number = attributed("\(pageNumber)", font: regular(8.5), color: Colors.secondary)
            let line = CTLineCreateWithAttributedString(number as CFAttributedString)
            drawLine(line, x: pageWidth - marginRight - CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil)),
                     baselineFromBottom: marginBottom - 30)
        }
        context.endPDFPage()
    }

    func drawLine(_ line: CTLine, x: CGFloat, baselineFromBottom: CGFloat) {
        context.textPosition = CGPoint(x: x, y: baselineFromBottom)
        CTLineDraw(line, context)
    }

    /// Scrive righe di testo a partire da `y`, andando a nuova pagina quando servono.
    func draw(lines: [CTLine], x: CGFloat, size: CGFloat, spacing: CGFloat = 1.38) {
        let height = size * spacing
        for line in lines {
            if y + height > bottomLimit { newPage() }
            drawLine(line, x: x, baselineFromBottom: pageHeight - y - size * 1.0 - (height - size) / 2 + 1)
            y += height
        }
    }

    // MARK: Blocchi

    func paragraph(_ text: String, size: CGFloat = 10.5, font: CTFont? = nil, color: CGColor = Colors.text,
                   x: CGFloat = marginLeft, width: CGFloat = textWidth, after: CGFloat = 8) {
        let lines = breakLines(attributed(text, font: font ?? regular(size), color: color), width: width)
        draw(lines: lines, x: x, size: size)
        y += after
    }

    func heading(_ text: String, size: CGFloat, color: CGColor = Colors.text, before: CGFloat, after: CGFloat) {
        // Un titolo non resta mai solo in fondo alla pagina.
        if remaining() < before + size * 1.4 + after + 60 { newPage() } else { y += before }
        let lines = breakLines(attributed(text, font: bold(size), color: color), width: textWidth)
        draw(lines: lines, x: marginLeft, size: size, spacing: 1.25)
        y += after
    }

    func bullets(_ items: [String], numbered: Bool) {
        let size: CGFloat = 10.5
        let indent: CGFloat = 20
        for (index, item) in items.enumerated() {
            let lines = breakLines(attributed(item, font: regular(size)), width: textWidth - indent)
            if y + size * 1.38 * CGFloat(min(lines.count, 2)) > bottomLimit { newPage() }
            let marker = numbered ? "\(index + 1)." : "•"
            let markerLine = CTLineCreateWithAttributedString(
                attributed(marker, font: numbered ? bold(size) : regular(size), color: Colors.accent) as CFAttributedString)
            let markerY = y
            let markerPage = pageNumber
            drawLine(markerLine, x: marginLeft + 4, baselineFromBottom: pageHeight - markerY - size - (size * 0.38) / 2 + 1)
            _ = markerPage
            draw(lines: lines, x: marginLeft + indent, size: size)
            y += 3
        }
        y += 5
    }

    func note(_ text: String) {
        let size: CGFloat = 10
        let inner: CGFloat = 12
        let lines = breakLines(attributed(text, font: regular(size)), width: textWidth - 2 * inner - 6)
        let height = CGFloat(lines.count) * size * 1.38 + 2 * inner - 4
        if y + height > bottomLimit { newPage() }
        let rect = CGRect(x: marginLeft, y: pageHeight - y - height, width: textWidth, height: height)
        context.setFillColor(Colors.note)
        context.fill(rect)
        context.setFillColor(Colors.noteBar)
        context.fill(CGRect(x: rect.minX, y: rect.minY, width: 3.5, height: rect.height))
        y += inner - 2
        draw(lines: lines, x: marginLeft + inner + 6, size: size)
        y += inner - 2 + 10
    }

    func formula(_ text: String) {
        let size: CGFloat = 11.5
        let attr = attributed(text, font: italic(size))
        let line = CTLineCreateWithAttributedString(attr as CFAttributedString)
        let width = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
        if y + size * 2.2 > bottomLimit { newPage() }
        y += 4
        drawLine(line, x: marginLeft + (textWidth - width) / 2, baselineFromBottom: pageHeight - y - size)
        y += size * 1.6 + 8
    }

    func table(header: [String], rows: [[String]]) {
        let size: CGFloat = 9.5
        let padding: CGFloat = 6
        let columns = header.count
        let gap: CGFloat = 10
        let available = textWidth - 2 * padding - gap * CGFloat(columns - 1)
        // Larghezza naturale (testo su una riga) di ciascuna colonna.
        var natural = [CGFloat](repeating: 0, count: columns)
        for row in [header] + rows {
            for (column, cell) in row.enumerated() where column < columns {
                let font = column == 0 || row == header ? bold(size) : regular(size)
                natural[column] = max(natural[column], naturalWidth(attributed(cell, font: font)))
            }
        }
        var widths = natural
        let totalNatural = natural.reduce(0, +)
        if totalNatural > available {
            // La prima colonna (nomi) non supera un terzo; le altre dividono il resto in proporzione.
            let first = min(natural[0], available * 0.30)
            let restNatural = max(totalNatural - natural[0], 1)
            widths[0] = first
            for column in 1..<columns { widths[column] = (available - first) * natural[column] / restNatural }
        } else {
            widths[columns - 1] += available - totalNatural
        }

        func rowHeight(_ cells: [[CTLine]]) -> CGFloat {
            CGFloat(cells.map(\.count).max() ?? 1) * size * 1.35 + 2 * padding - 2
        }
        func layoutRow(_ row: [String], isHeader: Bool) -> [[CTLine]] {
            row.enumerated().map { column, cell in
                let font = (column == 0 || isHeader) ? bold(size) : regular(size)
                return breakLines(attributed(cell, font: font), width: widths[column])
            }
        }
        func drawRow(_ cells: [[CTLine]], isHeader: Bool) {
            let height = rowHeight(cells)
            if y + height > bottomLimit {
                newPage()
                // L'intestazione si ripete sulla nuova pagina.
                if !isHeader { drawRow(layoutRow(header, isHeader: true), isHeader: true) }
            }
            if isHeader {
                context.setFillColor(Colors.header)
                context.fill(CGRect(x: marginLeft, y: pageHeight - y - height, width: textWidth, height: height))
            }
            var x = marginLeft + padding
            for (column, lines) in cells.enumerated() {
                var lineY = y + padding - 2
                for line in lines {
                    drawLine(line, x: x, baselineFromBottom: pageHeight - lineY - size - 1)
                    lineY += size * 1.35
                }
                x += widths[column] + gap
            }
            y += height
            context.setStrokeColor(Colors.rule)
            context.setLineWidth(0.5)
            context.move(to: CGPoint(x: marginLeft, y: pageHeight - y))
            context.addLine(to: CGPoint(x: pageWidth - marginRight, y: pageHeight - y))
            context.strokePath()
        }

        let headerCells = layoutRow(header, isHeader: true)
        if y + rowHeight(headerCells) + rowHeight(layoutRow(rows[0], isHeader: false)) > bottomLimit { newPage() }
        drawRow(headerCells, isHeader: true)
        for row in rows { drawRow(layoutRow(row, isHeader: false), isHeader: false) }
        y += 12
    }
}

// MARK: - Documento

/// Disegna l'intero manuale; `pageForTopic` contiene i numeri di pagina trovati in una prima passata (per l'indice).
func render(into context: CGContext, pageForTopic: [String: Int]) -> Layout {
    let layout = Layout(context: context, pageForTopic: pageForTopic)

    // Copertina.
    layout.newPage(footer: false)
    layout.y = 250
    layout.heading(HelpContent.appName, size: 40, color: Colors.accent, before: 0, after: 6)
    layout.heading(HelpContent.manualTitle, size: 24, before: 0, after: 18)
    layout.paragraph(HelpContent.subtitle, size: 13, color: Colors.secondary, width: textWidth * 0.8, after: 0)
    layout.y = pageHeight - 150
    layout.paragraph("Dicembre 2026", size: 10.5, color: Colors.secondary)

    // Indice.
    layout.newPage()
    layout.heading("Indice", size: 22, before: 0, after: 14)
    for (number, topic) in HelpContent.topics.enumerated() {
        let page = pageForTopic[topic.id] ?? 0
        let size: CGFloat = 11
        let title = attributed("\(number + 1).  \(topic.title)", font: regular(size))
        let pageText = attributed(page > 0 ? "\(page)" : "", font: regular(size))
        let titleLine = CTLineCreateWithAttributedString(title as CFAttributedString)
        let pageLine = CTLineCreateWithAttributedString(pageText as CFAttributedString)
        let pageWidthText = CGFloat(CTLineGetTypographicBounds(pageLine, nil, nil, nil))
        let titleWidth = CGFloat(CTLineGetTypographicBounds(titleLine, nil, nil, nil))
        let baseline = pageHeight - layout.y - size
        layout.drawLine(titleLine, x: marginLeft, baselineFromBottom: baseline)
        layout.drawLine(pageLine, x: pageWidth - marginRight - pageWidthText, baselineFromBottom: baseline)
        // Puntini di guida fra il titolo e il numero.
        let dots = attributed(". ", font: regular(size), color: Colors.secondary)
        let dotWidth = naturalWidth(dots)
        var x = marginLeft + titleWidth + 8
        let dotLine = CTLineCreateWithAttributedString(dots as CFAttributedString)
        while x < pageWidth - marginRight - pageWidthText - 8 {
            layout.drawLine(dotLine, x: x, baselineFromBottom: baseline)
            x += dotWidth
        }
        layout.y += size * 1.9
    }

    // Argomenti.
    layout.newPage()
    for (number, topic) in HelpContent.topics.enumerated() {
        // Ogni argomento comincia su una nuova pagina se resta meno di un terzo di pagina.
        if number > 0, layout.remaining() < (pageHeight - marginTop - marginBottom) / 3 { layout.newPage() }
        layout.topicPages[topic.id] = layout.pageNumber
        layout.heading("\(number + 1).  \(topic.title)", size: 19, color: Colors.accent,
                       before: number == 0 ? 0 : 22, after: 10)
        for block in topic.blocks {
            switch block {
            case .heading(let text): layout.heading(text, size: 12.5, before: 10, after: 5)
            case .paragraph(let text): layout.paragraph(text)
            case .bullets(let items): layout.bullets(items, numbered: false)
            case .steps(let items): layout.bullets(items, numbered: true)
            case .note(let text): layout.note(text)
            case .formula(let text): layout.formula(text)
            case .table(let header, let rows): layout.table(header: header, rows: rows)
            }
        }
    }
    layout.finishPage()
    return layout
}

func makeContext(url: URL) -> CGContext {
    var box = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
    let info: [CFString: Any] = [
        kCGPDFContextTitle: "\(HelpContent.appName) – \(HelpContent.manualTitle)",
        kCGPDFContextAuthor: "FieldDesigner",
        kCGPDFContextSubject: HelpContent.subtitle
    ]
    guard let context = CGContext(url as CFURL, mediaBox: &box, info as CFDictionary) else {
        FileHandle.standardError.write(Data("Impossibile creare il PDF\n".utf8))
        exit(1)
    }
    return context
}

// MARK: - Controllo dei glifi

/// Segnala i caratteri del testo che Arial non ha (verrebbero disegnati con un altro carattere).
func checkGlyphs() {
    var all = Set<Character>()
    for topic in HelpContent.topics {
        for text in [topic.title] + topic.blocks.flatMap({ block -> [String] in
            switch block {
            case .heading(let t), .paragraph(let t), .note(let t), .formula(let t): return [t]
            case .bullets(let items), .steps(let items): return items
            case .table(let header, let rows): return header + rows.flatMap { $0 }
            }
        }) {
            all.formUnion(pdfText(text))
        }
    }
    all.formUnion(pdfText(HelpContent.subtitle))
    let font = regular(12)
    var missing: [Character] = []
    for character in all where character != "\n" {
        for scalar in character.unicodeScalars {
            var units = Array(String(scalar).utf16)
            var glyphs = [CGGlyph](repeating: 0, count: units.count)
            if !CTFontGetGlyphsForCharacters(font, &units, &glyphs, units.count) { missing.append(character) }
        }
    }
    if missing.isEmpty {
        print("Tutti i caratteri sono in Arial.")
    } else {
        print("ATTENZIONE: caratteri non presenti in Arial: \(missing.map { String($0) }.joined(separator: " "))")
    }
}

// MARK: - Programma

let output = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Manuale FieldDesigner.pdf")
checkGlyphs()

// Prima passata (su un file temporaneo) per conoscere le pagine di ogni argomento, seconda con l'indice completo.
let scratch = FileManager.default.temporaryDirectory.appendingPathComponent("manuale-prova.pdf")
let scratchContext = makeContext(url: scratch)
let first = render(into: scratchContext, pageForTopic: [:])
scratchContext.closePDF()
let pages = first.topicPages
let context = makeContext(url: output)
let final = render(into: context, pageForTopic: pages)
context.closePDF()
print("Creato \(output.path): \(final.pageNumber) pagine")
