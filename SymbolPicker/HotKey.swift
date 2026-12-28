//
//  HotKey.swift
//  SymbolPicker
//

import AppKit
import Carbon.HIToolbox
import Observation

struct Shortcut: Codable, Equatable {
    var keyCode: UInt32
    var modifiers: UInt32
    var key: String

    static let standard = Shortcut(keyCode: UInt32(kVK_ANSI_S), modifiers: UInt32(controlKey | optionKey), key: "S")

    init(keyCode: UInt32, modifiers: UInt32, key: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.key = key
    }

    /// Nil unless the event includes Control, Option or Command, so normal typing is never captured.
    init?(event: NSEvent) {
        let flags = event.modifierFlags
        guard !flags.isDisjoint(with: [.control, .option, .command]) else { return nil }
        var modifiers = 0
        if flags.contains(.control) { modifiers |= controlKey }
        if flags.contains(.option) { modifiers |= optionKey }
        if flags.contains(.shift) { modifiers |= shiftKey }
        if flags.contains(.command) { modifiers |= cmdKey }
        let character = event.charactersIgnoringModifiers?.uppercased() ?? ""
        let isPrintable = character.unicodeScalars.allSatisfy { $0.value > 32 && $0.value < 0xF700 && $0.value != 127 }
        let key = event.keyCode == UInt16(kVK_Space) ? "Space"
            : isPrintable && !character.isEmpty ? character : "Key \(event.keyCode)"
        self.init(keyCode: UInt32(event.keyCode), modifiers: UInt32(modifiers), key: key)
    }

    var label: String {
        var text = ""
        if modifiers & UInt32(controlKey) != 0 { text += "⌃" }
        if modifiers & UInt32(optionKey) != 0 { text += "⌥" }
        if modifiers & UInt32(shiftKey) != 0 { text += "⇧" }
        if modifiers & UInt32(cmdKey) != 0 { text += "⌘" }
        return text + key
    }
}

/// The system-wide shortcut that opens the panel.
@Observable
final class HotKey {
    private(set) var shortcut: Shortcut
    private(set) var isRecording = false
    private(set) var failed = false

    @ObservationIgnored var action: () -> Void = {}
    @ObservationIgnored private var reference: EventHotKeyRef?
    @ObservationIgnored private var monitor: Any?

    init() {
        let data = UserDefaults.standard.data(forKey: "shortcut")
        shortcut = data.flatMap { try? JSONDecoder().decode(Shortcut.self, from: $0) } ?? .standard
    }

    func start() {
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, context in
            guard let context else { return noErr }
            let address = UInt(bitPattern: context)
            MainActor.assumeIsolated {
                guard let pointer = UnsafeRawPointer(bitPattern: address) else { return }
                Unmanaged<HotKey>.fromOpaque(pointer).takeUnretainedValue().action()
            }
            return noErr
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), nil)
        register()
    }

    func startRecording() {
        guard !isRecording else { return }
        isRecording = true
        unregister()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.record(event)
            return nil
        }
    }

    func stopRecording() {
        guard isRecording else { return }
        isRecording = false
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        register()
    }

    private func record(_ event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) { return stopRecording() }
        guard let new = Shortcut(event: event) else { return NSSound.beep() }
        shortcut = new
        UserDefaults.standard.set(try? JSONEncoder().encode(new), forKey: "shortcut")
        stopRecording()
    }

    private func register() {
        unregister()
        let id = EventHotKeyID(signature: 0x53594D50, id: 1) // "SYMP"
        failed = RegisterEventHotKey(
            shortcut.keyCode, shortcut.modifiers, id, GetApplicationEventTarget(), 0, &reference) != noErr
    }

    private func unregister() {
        if let reference { UnregisterEventHotKey(reference) }
        reference = nil
    }
}
