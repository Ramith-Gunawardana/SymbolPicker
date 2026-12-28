//
//  SymbolGlyph.swift
//  SymbolPicker
//

import AppKit
import CoreText
import SwiftUI

/// Draws one symbol centred in its frame, shrinking it only if it would not fit.
///
/// SwiftUI's Text applies macOS font smoothing, which makes regular fonts look bold
/// at small sizes on dark backgrounds, so the glyph is drawn directly without it.
struct SymbolGlyph: View {
    let code: UInt32
    let font: NSFont

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let color: CGColor = colorScheme == .dark ? .white : .black
        Canvas { context, size in
            let line = CTLineCreateWithAttributedString(NSAttributedString(
                string: FontCatalog.string(for: code),
                attributes: [.font: font, .init(kCTForegroundColorAttributeName as String): color]))
            context.withCGContext { cg in
                cg.setShouldSmoothFonts(false)
                cg.translateBy(x: size.width / 2, y: size.height / 2)
                cg.scaleBy(x: 1, y: -1)
                cg.textPosition = .zero
                let bounds = CTLineGetImageBounds(line, cg)
                guard !bounds.isNull, bounds.width > 0, bounds.height > 0 else { return }

                // Share a baseline between neighbours, unless that would push the symbol outside.
                var y = -(font.ascender + font.descender) / 2
                let limit = CGSize(width: size.width - 4, height: size.height - 4)
                let scale = min(1, limit.width / bounds.width, limit.height / bounds.height)
                if scale < 1 || y + bounds.minY < -limit.height / 2 || y + bounds.maxY > limit.height / 2 {
                    y = -bounds.midY
                }
                cg.scaleBy(x: scale, y: scale)
                cg.textPosition = CGPoint(x: -bounds.midX, y: y)
                CTLineDraw(line, cg)
            }
        }
    }
}
