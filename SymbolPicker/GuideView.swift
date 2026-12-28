//
//  GuideView.swift
//  SymbolPicker
//

import SwiftUI

/// Setup steps and basic use. Shown on first launch, and from settings after that.
struct GuideView: View {
    let shortcut: String
    let requestPermission: () -> Void
    let done: () -> Void

    @State private var hasAccess = AppControl.hasAnyAccess

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Set up Symbol Picker").font(.title2.bold())
                    setup
                    Divider()
                    Text("Use it").font(.title3.bold())
                    usage
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            }
            Divider()
            HStack {
                Text("You can find this guide again in settings.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Start using it", action: done).buttonStyle(.borderedProminent)
            }
            .padding(10)
        }
        .task {
            // macOS does not announce when access is granted.
            while !Task.isCancelled {
                hasAccess = AppControl.hasAnyAccess
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    @ViewBuilder private var setup: some View {
        GuideStep(marker: "1", title: "Allow Symbol Picker to insert symbols") {
            if #available(macOS 27.3, *) {
                Text("Open settings, then click **+** under the list and choose **SymbolPicker**. If it is already listed, go to step 2.")
                PermissionIllustration(choosesApps: true)
            } else {
                Text("Open settings, then turn on **SymbolPicker** in the Accessibility list.")
                PermissionIllustration(choosesApps: false)
            }
            HStack {
                Button("Open Settings", action: requestPermission)
                if hasAccess {
                    Label("Permission is on", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                }
            }
        }
        if #available(macOS 27.3, *) {
            GuideStep(marker: "2", title: "Add the apps you type in") {
                Text("When macOS asks, click **Choose Apps** and add apps such as TextEdit or Word. Set each one to **Always**.")
                ChooseAppsIllustration()
                Text("To add more later, click **ⓘ** next to SymbolPicker in the same list, then **+**.")
                Text("You don’t need Bypass System Protections. It gives far more access than this app uses.")
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder private var usage: some View {
        GuideStep(marker: "•", title: "Insert a symbol") {
            Text("Click where you want the symbol in your document. Press **\(shortcut)** or click the menu bar icon, then click a symbol.")
            InsertIllustration()
        }
        GuideStep(marker: "•", title: "Find a symbol") {
            Text("Choose a font at the top. Search by name or code, such as **arrow** or **2192**, or use **Jump to**.")
        }
        GuideStep(marker: "•", title: "Keep favourites") {
            Text("Right-click a symbol to add it to favourites or copy it.")
        }
        GuideStep(marker: "•", title: "If a symbol doesn’t appear") {
            Text("If the app you are typing in isn’t allowed yet, the symbol is copied instead. Press **⌘V** to paste it, or click **Allow…** in the yellow bar.")
        }
    }
}

private struct GuideStep<Content: View>: View {
    let marker: String
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(marker).font(.headline).foregroundStyle(.secondary).frame(width: 14)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline)
                content.fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
