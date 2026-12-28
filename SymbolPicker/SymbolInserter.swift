//
//  SymbolInserter.swift
//  SymbolPicker
//

import AppKit
import ApplicationServices

/// Puts a symbol into the active app by pasting it, then restores the clipboard.
final class SymbolInserter {
    static let sizeKey = "fallbackFontSize"
    static let defaultSize = 12.0

    /// Called before pasting so the panel can hand keyboard focus back to the active app.
    var releaseFocus: () async -> Void = {}

    private var queue: [SavedSymbol] = []
    private var isRunning = false

    var isTrusted: Bool { AXIsProcessTrusted() }

    func requestPermission() {
        // Literal value of kAXTrustedCheckOptionPrompt, which is not concurrency-safe to reference.
        // This adds the app to the Accessibility list, but macOS may show its prompt only once,
        // so open the settings page as well.
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func copy(_ symbol: SavedSymbol) {
        write(symbol, size: fallbackSize, transient: false)
    }

    func insert(_ symbol: SavedSymbol) {
        queue.append(symbol)
        guard !isRunning else { return }
        isRunning = true
        Task {
            await drainQueue()
            isRunning = false
        }
    }

    private func drainQueue() async {
        let pasteboard = NSPasteboard.general
        let original = snapshot(pasteboard)
        var ourChange = pasteboard.changeCount

        // Symbols clicked in quick succession are pasted one at a time.
        while !queue.isEmpty {
            while !queue.isEmpty {
                let symbol = queue.removeFirst()
                await releaseFocus()
                write(symbol, size: fontSizeAtCursor() ?? fallbackSize, transient: true)
                ourChange = pasteboard.changeCount
                sendPaste()
                try? await Task.sleep(for: .milliseconds(150))
            }
            // Slow apps read the clipboard late, so leave the symbol there a little longer.
            try? await Task.sleep(for: .milliseconds(500))
        }

        // Something else was copied in the meantime: keep that instead.
        guard pasteboard.changeCount == ourChange else { return }
        pasteboard.clearContents()
        pasteboard.writeObjects(original)
    }

    private var fallbackSize: CGFloat {
        let size = UserDefaults.standard.double(forKey: Self.sizeKey)
        return size > 0 ? size : Self.defaultSize
    }

    private func write(_ symbol: SavedSymbol, size: CGFloat, transient: Bool) {
        let string = FontCatalog.string(for: symbol.code)
        let text = NSAttributedString(
            string: string,
            attributes: [.font: FontCatalog.font(family: symbol.family, size: size)])
        let item = NSPasteboardItem()
        if let rtf = text.rtf(from: NSRange(location: 0, length: text.length), documentAttributes: [:]) {
            item.setData(rtf, forType: .rtf)
        }
        item.setString(string, forType: .string)
        if transient {
            // Convention that asks clipboard managers not to record this.
            item.setData(Data(), forType: .init("org.nspasteboard.TransientType"))
        }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects([item])
    }

    private func snapshot(_ pasteboard: NSPasteboard) -> [NSPasteboardItem] {
        (pasteboard.pasteboardItems ?? []).map { item in
            let copy = NSPasteboardItem()
            for type in item.types {
                if let data = item.data(forType: type) { copy.setData(data, forType: type) }
            }
            return copy
        }
    }

    private func sendPaste() {
        let source = CGEventSource(stateID: .privateState)
        let vKey: CGKeyCode = 9
        for keyDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: keyDown)
            event?.flags = .maskCommand
            event?.post(tap: .cghidEventTap)
        }
    }

    /// The font size just before the cursor, for apps that expose it to accessibility.
    private func fontSizeAtCursor() -> CGFloat? {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, 0.2)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(system, kAXFocusedUIElementAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        let element = value as! AXUIElement
        AXUIElementSetMessagingTimeout(element, 0.2)

        var rangeValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &rangeValue) == .success,
              let rangeValue, CFGetTypeID(rangeValue) == AXValueGetTypeID() else { return nil }
        var selection = CFRange()
        guard AXValueGetValue(rangeValue as! AXValue, .cfRange, &selection) else { return nil }

        var probe = CFRange(location: selection.length > 0 ? selection.location : max(0, selection.location - 1), length: 1)
        guard let probeValue = AXValueCreate(.cfRange, &probe) else { return nil }
        var text: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(
            element, kAXAttributedStringForRangeParameterizedAttribute as CFString, probeValue, &text) == .success,
            let attributed = text as? NSAttributedString, attributed.length > 0,
            let font = attributed.attribute(.init("AXFont"), at: 0, effectiveRange: nil) as? [String: Any],
            let size = font["AXFontSize"] as? Double, size > 0 else { return nil }
        return size
    }
}
