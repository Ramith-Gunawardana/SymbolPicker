//
//  GuideIllustrations.swift
//  SymbolPicker
//

import AppKit
import SwiftUI

// Simplified drawings of the screens the guide describes. The steps beside them say the same
// in words, so they are hidden from VoiceOver.

/// The list in System Settings where Symbol Picker is allowed.
struct PermissionIllustration: View {
    /// True from macOS 27.3, where apps are added with + instead of switched on.
    let choosesApps: Bool

    var body: some View {
        MockWindow(title: choosesApps ? "System & App Protection Override" : "Accessibility") {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 5).fill(.quaternary).frame(width: 22, height: 22)
                Capsule().fill(.quaternary).frame(width: 80, height: 7)
                Spacer()
                if choosesApps { info } else { MockSwitch(isOn: false) }
            }
            .mockRow()
            Divider()
            HStack(spacing: 8) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 26, height: 26).padding(-2)
                Text("SymbolPicker")
                Spacer()
                if choosesApps { info } else { MockSwitch(isOn: true).highlighted() }
            }
            .mockRow()
            if choosesApps {
                Divider()
                MockAddBar()
            }
        }
    }

    private var info: some View {
        Image(systemName: "info.circle").foregroundStyle(.secondary)
    }
}

/// The sheet where the apps to type in are chosen.
struct ChooseAppsIllustration: View {
    var body: some View {
        MockWindow(title: "SymbolPicker") {
            row("TextEdit", icon: "doc.text.fill", color: .gray)
            Divider()
            row("Word", icon: "doc.richtext.fill", color: .blue)
            Divider()
            MockAddBar()
        }
    }

    private func row(_ name: String, icon: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundStyle(color).frame(width: 22, height: 22)
            Text(name)
            Spacer()
            HStack(spacing: 4) {
                Text("Always")
                Image(systemName: "chevron.up.chevron.down").imageScale(.small)
            }
            .foregroundStyle(.secondary)
        }
        .mockRow()
    }
}

/// Clicking a symbol in the panel puts it at the text cursor.
struct InsertIllustration: View {
    private let symbols = ["π", "Ω", "√", "∞", "≠", "→", "€", "©", "½"]

    var body: some View {
        HStack(spacing: 10) {
            MockWindow(title: "Symbols") {
                VStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { row in
                        HStack(spacing: 3) {
                            ForEach(0..<3, id: \.self) { column in cell(symbols[row * 3 + column]) }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(8)
            }
            Image(systemName: "arrow.right").font(.title3.bold()).foregroundStyle(.orange)
            MockWindow(title: "Document") {
                VStack(alignment: .leading, spacing: 8) {
                    Capsule().fill(.quaternary).frame(height: 6)
                    HStack(spacing: 3) {
                        Text("10 k")
                        Text("Ω").foregroundStyle(.orange)
                        Rectangle().fill(.primary).frame(width: 1.5, height: 17)
                    }
                    .font(.system(size: 15))
                    Capsule().fill(.quaternary).frame(height: 6)
                    Capsule().fill(.quaternary).frame(width: 45, height: 6)
                }
                .frame(maxWidth: .infinity, minHeight: 90, alignment: .leading)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private func cell(_ symbol: String) -> some View {
        let cell = Text(symbol)
            .font(.system(size: 15))
            .frame(width: 28, height: 28)
            .background(.quaternary.opacity(0.6), in: .rect(cornerRadius: 4))
        if symbol == "Ω" { cell.highlighted() } else { cell }
    }
}

private struct MockWindow<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            Text(title)
                .font(.caption.bold())
                .lineLimit(1)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
            Divider()
            content
        }
        .font(.callout)
        .background(Color(nsColor: .controlBackgroundColor), in: .rect(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(.quaternary) }
        .frame(maxWidth: 320)
        .padding(.vertical, 4)
        .accessibilityHidden(true)
    }
}

private struct MockAddBar: View {
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "plus").frame(width: 20, height: 18).highlighted()
            Image(systemName: "minus").frame(width: 20, height: 18).foregroundStyle(.tertiary)
            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
    }
}

private struct MockSwitch: View {
    let isOn: Bool

    var body: some View {
        Capsule()
            .fill(isOn ? AnyShapeStyle(.green) : AnyShapeStyle(.quaternary))
            .frame(width: 30, height: 17)
            .overlay(alignment: isOn ? .trailing : .leading) { Circle().fill(.white).padding(2) }
    }
}

private extension View {
    func mockRow() -> some View {
        padding(.horizontal, 10).padding(.vertical, 6)
    }

    /// Rings the control the step asks for.
    func highlighted() -> some View {
        overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(.orange, lineWidth: 2).padding(-3) }
    }
}
