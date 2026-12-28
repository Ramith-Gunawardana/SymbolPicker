//
//  SettingsView.swift
//  SymbolPicker
//

import AppKit
import ServiceManagement
import SwiftUI

enum Theme: String, CaseIterable {
    case system, light, dark

    static let key = "theme"

    /// Nil follows the system setting.
    var appearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

enum ViewSettings {
    static let symbolSizeKey = "symbolSize"
    static let defaultSymbolSize = 21.0
    static let previewSizeKey = "previewSize"
    static let defaultPreviewSize = 40.0
    static let groupKey = "groupByCategory"
}

struct SettingsView: View {
    let hotKey: HotKey
    let recordShortcut: () -> Void
    let showGuide: () -> Void

    @AppStorage(Theme.key) private var theme = Theme.system
    @AppStorage(ViewSettings.groupKey) private var isGrouped = true
    @AppStorage(ViewSettings.symbolSizeKey) private var symbolSize = ViewSettings.defaultSymbolSize
    @AppStorage(ViewSettings.previewSizeKey) private var previewSize = ViewSettings.defaultPreviewSize
    @AppStorage(SymbolInserter.sizeKey) private var insertSize = SymbolInserter.defaultSize

    var body: some View {
        Form {
            Section("View") {
                Picker("Theme", selection: $theme) {
                    Text("System").tag(Theme.system)
                    Text("Light").tag(Theme.light)
                    Text("Dark").tag(Theme.dark)
                }
                Picker("Show symbols", selection: $isGrouped) {
                    Text("By category").tag(true)
                    Text("All together").tag(false)
                }
                Stepper("Grid symbol size: \(Int(symbolSize)) pt", value: $symbolSize, in: 12...60, step: 1)
                Stepper("Preview size: \(Int(previewSize)) pt", value: $previewSize, in: 24...120, step: 4)
            }
            Section("Inserting") {
                Stepper("Font size: \(Int(insertSize)) pt", value: $insertSize, in: 6...144)
                Text("Used when the app you are typing in does not report its own size.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("General") {
                LoginItemToggle()
                LabeledContent("Open shortcut") {
                    Button(hotKey.isRecording ? "Press keys (Esc to cancel)" : hotKey.shortcut.label) {
                        recordShortcut()
                    }
                }
                if hotKey.failed {
                    Text("macOS did not accept this shortcut. Choose another.").foregroundStyle(.red)
                }
                LabeledContent("Setup and user guide") {
                    Button("Open", action: showGuide)
                }
                Button("Quit Symbol Picker") { NSApp.terminate(nil) }
            }
            Section("About") { AboutRow() }
        }
        .formStyle(.grouped)
        .onDisappear { hotKey.stopRecording() }
    }
}

private struct AboutRow: View {
    private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String

    var body: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 64, height: 64)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Symbol Picker").font(.headline)
                if let version { Text("Version \(version)").foregroundStyle(.secondary) }
                Text("Insert symbols from any font into any app.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct LoginItemToggle: View {
    // macOS owns this setting, and it can also be changed in System Settings.
    @State private var status = SMAppService.mainApp.status
    @State private var error: String?

    var body: some View {
        Toggle("Open at login", isOn: Binding(
            get: { status == .enabled || status == .requiresApproval },
            set: { setEnabled($0) }))
            .onAppear { status = SMAppService.mainApp.status }
        if status == .requiresApproval {
            LabeledContent("Needs your approval in System Settings") {
                Button("Open…") { SMAppService.openSystemSettingsLoginItems() }
            }
        }
        if let error { Text(error).foregroundStyle(.red) }
    }

    private func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
        status = SMAppService.mainApp.status
    }
}
