//
//  AppControl.swift
//  SymbolPicker
//

import AppKit
import ApplicationServices

/// Permission to control other apps, and the ways to make them paste.
///
/// From macOS 27.3 people can allow control of chosen apps only. AXIsProcessTrusted is then true
/// if any app is allowed, and simulated keystrokes are rejected, so both need per-app handling.
nonisolated enum AppControl {
    // Literal value of kAXTrustedCheckOptionPrompt, which is not concurrency-safe to reference.
    private static let promptOption = "AXTrustedCheckOptionPrompt"

    static var hasAnyAccess: Bool { AXIsProcessTrusted() }

    private static var hasFullAccess: Bool {
        guard #available(macOS 27.3, *) else { return AXIsProcessTrusted() }
        return isTrusted(for: kAXTrustedCheckTargetAllApplications)
    }

    static func canControl(_ app: NSRunningApplication) -> Bool {
        guard #available(macOS 27.3, *) else { return AXIsProcessTrusted() }
        guard let id = app.bundleIdentifier else { return hasFullAccess }
        return isTrusted(for: id as CFString)
    }

    @available(macOS 27.3, *)
    private static func isTrusted(for target: CFString) -> Bool {
        AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionTargetBundleIdentifier: target] as CFDictionary)
    }

    /// Asks macOS to prompt for access, to one app where that is supported.
    static func requestAccess(to bundleIdentifier: String?) {
        var options: [String: Any] = [promptOption: true]
        if #available(macOS 27.3, *), let bundleIdentifier {
            options[kAXTrustedCheckOptionTargetBundleIdentifier as String] = bundleIdentifier
        }
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    static func paste(into app: NSRunningApplication) {
        if hasFullAccess {
            sendPasteKeys { $0.post(tap: .cghidEventTap) }
        } else if !pressPasteMenuItem(pid: app.processIdentifier) {
            sendPasteKeys { $0.postToPid(app.processIdentifier) }
        }
    }

    private static func sendPasteKeys(_ post: (CGEvent) -> Void) {
        let source = CGEventSource(stateID: .privateState)
        let vKey: CGKeyCode = 9
        for keyDown in [true, false] {
            guard let event = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: keyDown) else { continue }
            event.flags = .maskCommand
            post(event)
        }
    }

    /// Chooses the app's own Paste command, found by its ⌘V shortcut so any language works.
    static func pressPasteMenuItem(pid: pid_t) -> Bool {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 1)
        guard let menuBar = value(of: app, kAXMenuBarAttribute), CFGetTypeID(menuBar) == AXUIElementGetTypeID() else {
            return false
        }
        for title in children(of: menuBar as! AXUIElement) {
            for item in children(of: title).flatMap(children(of:)) {
                guard (value(of: item, kAXMenuItemCmdCharAttribute) as? String)?.uppercased() == "V",
                      value(of: item, kAXMenuItemCmdModifiersAttribute) as? Int == 0 else { continue }
                let result = AXUIElementPerformAction(item, kAXPressAction as CFString)
                // A slow app can time out after accepting the command; retrying would paste twice.
                return result == .success || result == .cannotComplete
            }
        }
        return false
    }

    private static func children(of element: AXUIElement) -> [AXUIElement] {
        value(of: element, kAXChildrenAttribute) as? [AXUIElement] ?? []
    }

    private static func value(of element: AXUIElement, _ attribute: String) -> CFTypeRef? {
        var result: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, attribute as CFString, &result) == .success ? result : nil
    }
}
