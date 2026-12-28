//
//  FontCatalog.swift
//  SymbolPicker
//

import AppKit
import CoreText

nonisolated struct SymbolSection: Identifiable, Sendable {
    let name: String
    let codes: [UInt32]
    var id: String { name }
}

/// Reads which characters a font contains, and what they are called.
nonisolated enum FontCatalog {
    static func families() -> [String] {
        NSFontManager.shared.availableFontFamilies
            .filter { !$0.hasPrefix(".") }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    static func font(family: String, size: CGFloat) -> NSFont {
        NSFontManager.shared.font(withFamily: family, traits: [], weight: 5, size: size)
            ?? NSFont(descriptor: NSFontDescriptor(fontAttributes: [.family: family]), size: size)
            ?? .systemFont(ofSize: size)
    }

    static func string(for code: UInt32) -> String {
        Unicode.Scalar(code).map { String(Character($0)) } ?? ""
    }

    static func codeLabel(_ code: UInt32) -> String {
        String(format: "U+%04X", code)
    }

    /// The font's visible characters, grouped by Unicode block.
    static func sections(for font: NSFont) -> [SymbolSection] {
        let characters = CTFontCopyCharacterSet(font) as CharacterSet
        var result: [SymbolSection] = []
        var claimed: UInt32 = 0
        var unlisted: [UInt32] = []

        func collect(_ range: Range<UInt32>) -> [UInt32] {
            // Skip planes the font does not touch, so large private use areas stay cheap.
            guard !range.isEmpty, characters.hasMember(inPlane: UInt8(range.lowerBound >> 16)) else { return [] }
            return range.filter { code in
                guard let scalar = Unicode.Scalar(code) else { return false }
                return characters.contains(scalar) && isVisible(scalar)
            }
        }

        for block in UnicodeBlock.all {
            unlisted += collect(claimed..<max(claimed, block.range.lowerBound))
            let codes = collect(block.range.lowerBound..<(block.range.upperBound + 1))
            if !codes.isEmpty { result.append(SymbolSection(name: block.name, codes: codes)) }
            claimed = block.range.upperBound + 1
        }
        if !unlisted.isEmpty { result.append(SymbolSection(name: "Other", codes: unlisted)) }
        return result
    }

    /// A few characters that show what the font looks like.
    static func sample(family: String) -> String {
        let font = font(family: family, size: 16)
        let text = "AaBbCc"
        let characters = CTFontCopyCharacterSet(font) as CharacterSet
        if text.unicodeScalars.allSatisfy(characters.contains) { return text }

        // Other fonts: use their largest category, skipping accents and the space at U+F020.
        let codes = sections(for: font).max { $0.codes.count < $1.codes.count }?.codes ?? []
        return codes.filter { code in
            code != 0xF020 && Unicode.Scalar(code)?.properties.generalCategory != .nonspacingMark
        }.prefix(5).map(string(for:)).joined()
    }

    private static func isVisible(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.properties.generalCategory {
        case .control, .format, .surrogate, .spaceSeparator, .lineSeparator, .paragraphSeparator: false
        default: true
        }
    }

    /// The Unicode name or, for icon fonts, the font's own name for the glyph.
    static func name(of code: UInt32, in font: NSFont) -> String? {
        guard let scalar = Unicode.Scalar(code) else { return nil }
        if let name = scalar.properties.name { return name.capitalized }

        var units = Array(String(Character(scalar)).utf16)
        var glyphs = [CGGlyph](repeating: 0, count: units.count)
        guard CTFontGetGlyphsForCharacters(font, &units, &glyphs, units.count), glyphs[0] != 0 else { return nil }
        return CTFontCopyNameForGlyph(font, glyphs[0]) as String?
    }

    /// Matches a pasted character, a hex code, or every word of a name.
    static func search(_ query: String, in sections: [SymbolSection], font: NSFont) -> [SymbolSection] {
        let query = query.trimmingCharacters(in: .whitespaces)
        let literal = query.unicodeScalars.count == 1 ? query.unicodeScalars.first?.value : nil
        var hex = query.uppercased()
        for prefix in ["U+", "0X"] where hex.hasPrefix(prefix) { hex.removeFirst(2) }
        let code = hex.count >= 2 ? UInt32(hex, radix: 16) : nil
        let words = query.lowercased().split(separator: " ")

        return sections.compactMap { section in
            if Task.isCancelled { return nil }
            let codes = section.codes.filter { candidate in
                if candidate == literal || candidate == code { return true }
                guard query.count > 1, let name = name(of: candidate, in: font)?.lowercased() else { return false }
                return words.allSatisfy { name.contains($0) }
            }
            return codes.isEmpty ? nil : SymbolSection(name: section.name, codes: codes)
        }
    }
}
