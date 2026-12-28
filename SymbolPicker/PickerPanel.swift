//
//  PickerPanel.swift
//  SymbolPicker
//

import AppKit
import SwiftUI

/// A floating panel that leaves the active app, and its text cursor, alone.
final class PickerPanel: NSPanel {
    init(content: some View) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 540),
            styleMask: [.titled, .closable, .resizable, .nonactivatingPanel],
            backing: .buffered, defer: false)
        title = "Symbols"
        level = .floating
        isFloatingPanel = true
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let host = PanelHostingView(rootView: AnyView(content))
        host.sizingOptions = []
        contentView = host
        contentMinSize = NSSize(width: 360, height: 360)
        center()
        setFrameAutosaveName("PickerPanel")
        applyTheme()
    }

    /// Set on the panel only, so the menu bar icon keeps matching the menu bar.
    func applyTheme() {
        let saved = UserDefaults.standard.string(forKey: Theme.key)
        appearance = saved.flatMap(Theme.init(rawValue:))?.appearance
    }

    /// Called when the panel closes or keyboard focus moves elsewhere.
    var onLoseFocus: () -> Void = {}

    override var canBecomeKey: Bool { true }

    override func cancelOperation(_ sender: Any?) { close() }

    override func close() {
        super.close()
        onLoseFocus()
    }

    override func resignKey() {
        super.resignKey()
        onLoseFocus()
    }

    /// Returns keyboard focus to the active app if the search field had taken it.
    func releaseFocus() async {
        guard isKeyWindow else { return }
        makeFirstResponder(nil)
        orderOut(nil)
        try? await Task.sleep(for: .milliseconds(60))
        orderFrontRegardless()
        try? await Task.sleep(for: .milliseconds(40))
    }
}

/// Lets the first click on a symbol count, without the panel taking keyboard focus.
private final class PanelHostingView: NSHostingView<AnyView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var needsPanelToBecomeKey: Bool { false }
}
