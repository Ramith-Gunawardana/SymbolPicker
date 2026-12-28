//
//  SymbolPickerApp.swift
//  SymbolPicker
//

import AppKit
import Carbon
import SwiftUI

@main
struct SymbolPickerApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        // The panel is managed by AppDelegate; a scene is required, but this one stays unused.
        Settings { EmptyView() }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    // Created after launch, once AppKit has set up its font manager.
    private lazy var model = PickerModel()
    private let hotKey = HotKey()
    private let inserter = SymbolInserter()
    private var panel: PickerPanel?
    private var statusItem: NSStatusItem?
    private var permissionTask: Task<Void, Never>?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let openedAtLogin = Self.wasOpenedAtLogin
        let view = ContentView(
            model: model,
            hotKey: hotKey,
            copy: { [weak self] symbol in
                self?.inserter.copy(symbol)
                self?.model.message = "Copied"
            },
            requestPermission: { [weak self] in self?.requestPermission() },
            recordShortcut: { [weak self] in
                self?.panel?.makeKey()
                self?.hotKey.startRecording()
            })
        let panel = PickerPanel(content: view)
        panel.onClose = { [weak self] in self?.hotKey.stopRecording() }
        self.panel = panel

        inserter.releaseFocus = { [weak panel] in await panel?.releaseFocus() }
        model.onInsert = { [weak self] in self?.insert($0) }
        hotKey.action = { [weak self] in self?.togglePanel() }
        hotKey.start()

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "character.cursor.ibeam", accessibilityDescription: "Symbol Picker")
        item.button?.target = self
        item.button?.action = #selector(statusItemClicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        statusItem = item

        // At login, wait in the menu bar instead of covering the screen.
        if !openedAtLogin { showPanel() }
    }

    private static var wasOpenedAtLogin: Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              event.eventID == AEEventID(kAEOpenApplication) else { return false }
        return event.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue
            == OSType(keyAELaunchedAsLogInItem)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showPanel()
        return false
    }

    private func insert(_ symbol: SavedSymbol) {
        guard inserter.isTrusted else {
            inserter.copy(symbol)
            model.needsPermission = true
            model.message = "Copied. Press ⌘V to paste."
            return
        }
        model.needsPermission = false
        model.message = nil
        inserter.insert(symbol)
    }

    private func requestPermission() {
        inserter.requestPermission()
        // macOS does not announce the change, so check until access is granted.
        permissionTask?.cancel()
        permissionTask = Task {
            while !inserter.isTrusted {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { return }
            }
            model.needsPermission = false
            model.message = nil
        }
    }

    private func showPanel() {
        model.reloadFamilies()
        model.message = nil
        model.needsPermission = !inserter.isTrusted
        panel?.orderFrontRegardless()
    }

    private func togglePanel() {
        if panel?.isVisible == true { panel?.close() } else { showPanel() }
    }

    @objc private func statusItemClicked() {
        guard NSApp.currentEvent?.type == .rightMouseUp else { return togglePanel() }
        let menu = NSMenu()
        menu.addItem(withTitle: "Quit Symbol Picker", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        // Attached only for this click, so a left click still toggles the panel.
        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        statusItem?.menu = nil
    }
}
