//
//  SettingsView.swift
//  SymbolPicker
//

import ServiceManagement
import SwiftUI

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

    @AppStorage(ViewSettings.groupKey) private var isGrouped = true
    @AppStorage(ViewSettings.symbolSizeKey) private var symbolSize = ViewSettings.defaultSymbolSize
    @AppStorage(ViewSettings.previewSizeKey) private var previewSize = ViewSettings.defaultPreviewSize
    @AppStorage(SymbolInserter.sizeKey) private var insertSize = SymbolInserter.defaultSize

    var body: some View {
        Form {
            Section("View") {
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
                Button("Quit Symbol Picker") { NSApp.terminate(nil) }
            }
        }
        .formStyle(.grouped)
        .onDisappear { hotKey.stopRecording() }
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
