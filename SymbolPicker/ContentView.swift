//
//  ContentView.swift
//  SymbolPicker
//

import SwiftUI

struct ContentView: View {
    @Bindable var model: PickerModel
    let hotKey: HotKey
    let copy: (SavedSymbol) -> Void
    let requestPermission: () -> Void
    let recordShortcut: () -> Void

    @State private var jumpTarget: String?

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Divider()
            switch model.mode {
            case .symbols:
                if model.query.isEmpty { savedRows }
                SymbolGrid(model: model, jumpTarget: $jumpTarget, copy: copy)
                Divider()
                PreviewBar(model: model)
            case .fonts:
                FontList(model: model)
            case .settings:
                SettingsView(hotKey: hotKey, recordShortcut: recordShortcut)
            }
            if model.needsPermission { permissionBar }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var toolbar: some View {
        VStack(spacing: 8) {
            HStack {
                Button {
                    model.mode = model.mode == .fonts ? .symbols : .fonts
                } label: {
                    HStack {
                        Text(model.family).lineLimit(1)
                        Spacer(minLength: 4)
                        Image(systemName: model.mode == .fonts ? "chevron.up" : "chevron.down").imageScale(.small)
                    }
                }
                .help("Choose a font")

                Menu("Jump to") {
                    ForEach(model.sections) { section in
                        Button(section.name) { jumpTarget = section.id }
                    }
                }
                .fixedSize()
                .disabled(model.mode != .symbols || model.sections.isEmpty)

                Button {
                    model.mode = model.mode == .settings ? .symbols : .settings
                } label: {
                    Image(systemName: "gearshape")
                }
                .help("Settings")
                .accessibilityLabel("Settings")
            }
            if model.mode != .settings {
                TextField(model.mode == .fonts ? "Search fonts" : "Search by name or code, such as arrow or 2192",
                          text: $model.query)
                    .textFieldStyle(.roundedBorder)
            }
        }
        .padding(10)
    }

    @ViewBuilder private var savedRows: some View {
        if !model.favourites.isEmpty {
            SavedRow(title: "Favourites", symbols: model.favourites, model: model, copy: copy)
        }
        if !model.recents.isEmpty {
            SavedRow(title: "Recent", symbols: model.recents, model: model, copy: copy)
        }
        if !model.favourites.isEmpty || !model.recents.isEmpty { Divider() }
    }

    private var permissionBar: some View {
        HStack {
            Text("To type into other apps, allow Symbol Picker in Accessibility settings.")
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button("Allow…", action: requestPermission)
        }
        .font(.callout)
        .padding(10)
        .background(.yellow.opacity(0.2))
    }
}

private struct SavedRow: View {
    let title: String
    let symbols: [SavedSymbol]
    let model: PickerModel
    let copy: (SavedSymbol) -> Void

    var body: some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 60, alignment: .leading)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) {
                    ForEach(symbols) { symbol in
                        SymbolCell(symbol: symbol, font: FontCatalog.font(family: symbol.family, size: 18),
                                   side: 30, model: model, copy: copy)
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 3)
    }
}

private struct SymbolGrid: View {
    let model: PickerModel
    @Binding var jumpTarget: String?
    let copy: (SavedSymbol) -> Void

    var body: some View {
        let family = model.family
        let font = FontCatalog.font(family: family, size: 21)
        ScrollViewReader { proxy in
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 38), spacing: 2)], spacing: 2) {
                    ForEach(model.sections) { section in
                        Section {
                            ForEach(section.codes, id: \.self) { code in
                                SymbolCell(symbol: SavedSymbol(code: code, family: family), font: font,
                                           side: 38, model: model, copy: copy)
                            }
                        } header: {
                            Text(section.name)
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 8)
                                .id(section.id)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
            }
            .id(family)
            .onChange(of: jumpTarget) { _, target in
                guard let target else { return }
                proxy.scrollTo(target, anchor: .top)
                jumpTarget = nil
            }
        }
        .overlay {
            if model.isLoading {
                ProgressView()
            } else if model.sections.isEmpty {
                Text("No matching symbols in \(family)").foregroundStyle(.secondary)
            }
        }
    }
}

private struct SymbolCell: View {
    let symbol: SavedSymbol
    let font: NSFont
    let side: CGFloat
    let model: PickerModel
    let copy: (SavedSymbol) -> Void

    @State private var isHovered = false

    var body: some View {
        Button {
            model.insert(symbol)
        } label: {
            Text(FontCatalog.string(for: symbol.code))
                .font(Font(font))
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .frame(width: side, height: side)
                .background(isHovered ? Color.accentColor.opacity(0.25) : Color.primary.opacity(0.05),
                            in: .rect(cornerRadius: 5))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(FontCatalog.name(of: symbol.code, in: font) ?? FontCatalog.codeLabel(symbol.code))
        .onHover { inside in
            isHovered = inside
            if inside { model.hovered = symbol }
        }
        .contextMenu {
            Button(model.favourites.contains(symbol) ? "Remove from Favourites" : "Add to Favourites") {
                model.toggleFavourite(symbol)
            }
            Button("Copy") { copy(symbol) }
        }
    }
}

private struct PreviewBar: View {
    let model: PickerModel

    var body: some View {
        HStack(spacing: 12) {
            if let symbol = model.hovered {
                let font = FontCatalog.font(family: symbol.family, size: 40)
                Text(FontCatalog.string(for: symbol.code))
                    .font(Font(font))
                    .lineLimit(1)
                    .minimumScaleFactor(0.3)
                    .frame(width: 64, height: 60)
                VStack(alignment: .leading, spacing: 2) {
                    Text(FontCatalog.name(of: symbol.code, in: font) ?? "Unnamed symbol").lineLimit(2)
                    Text("\(FontCatalog.codeLabel(symbol.code))  ·  \(symbol.family)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("Click a symbol to insert it. Right-click to add it to favourites.")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let message = model.message {
                Text(message).font(.callout).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 68)
    }
}

private struct FontList: View {
    let model: PickerModel

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(model.filteredFamilies, id: \.self) { family in
                        Button {
                            model.select(family: family)
                        } label: {
                            HStack {
                                Image(systemName: "checkmark").opacity(family == model.family ? 1 : 0)
                                Text(family)
                                Spacer()
                            }
                            .padding(.vertical, 5)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)
            }
            .onAppear { proxy.scrollTo(model.family, anchor: .center) }
        }
        .overlay {
            if model.filteredFamilies.isEmpty { Text("No matching fonts").foregroundStyle(.secondary) }
        }
    }
}

private struct SettingsView: View {
    let hotKey: HotKey
    let recordShortcut: () -> Void

    @AppStorage(SymbolInserter.sizeKey) private var size = SymbolInserter.defaultSize

    var body: some View {
        Form {
            LabeledContent("Open shortcut") {
                Button(hotKey.isRecording ? "Press keys (Esc to cancel)" : hotKey.shortcut.label) {
                    recordShortcut()
                }
            }
            if hotKey.failed {
                Text("macOS did not accept this shortcut. Choose another.").foregroundStyle(.red)
            }
            Stepper("Font size: \(Int(size)) pt", value: $size, in: 6...144)
            Text("Used when the app you are typing in does not report its own size.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("Quit Symbol Picker") { NSApp.terminate(nil) }
        }
        .formStyle(.grouped)
        .onDisappear { hotKey.stopRecording() }
    }
}
