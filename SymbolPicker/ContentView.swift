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
    let applyTheme: () -> Void

    @State private var jumpTarget: String?
    @AppStorage(Theme.key) private var theme = Theme.system
    @AppStorage(ViewSettings.groupKey) private var isGrouped = true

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
                SettingsView(hotKey: hotKey, recordShortcut: recordShortcut, showGuide: { model.mode = .guide })
            case .guide:
                GuideView(shortcut: hotKey.shortcut.label, requestPermission: requestPermission,
                          done: { model.mode = .symbols })
            }
            if model.needsPermission, model.mode != .guide { permissionBar }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onChange(of: theme) { applyTheme() }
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
                .disabled(model.mode == .guide)

                Menu("Jump to") {
                    ForEach(model.sections) { section in
                        Button(section.name) { jumpTarget = section.id }
                    }
                }
                .fixedSize()
                .disabled(model.mode != .symbols || model.sections.isEmpty || !isGrouped)

                Button {
                    model.mode = model.mode == .settings ? .symbols : .settings
                } label: {
                    Image(systemName: "gearshape")
                }
                .help("Settings")
                .accessibilityLabel("Settings")
            }
            if model.mode == .symbols || model.mode == .fonts {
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
            Text("Allow Symbol Picker to control \(model.blockedApp ?? "the apps you use") so it can insert symbols there.")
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

    @AppStorage(ViewSettings.groupKey) private var isGrouped = true
    @AppStorage(ViewSettings.symbolSizeKey) private var symbolSize = ViewSettings.defaultSymbolSize

    var body: some View {
        let family = model.family
        let font = FontCatalog.font(family: family, size: symbolSize)
        let side = (symbolSize * 1.8).rounded()
        ScrollViewReader { proxy in
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: side), spacing: 2)], spacing: 2) {
                    if isGrouped {
                        ForEach(model.sections) { section in
                            Section {
                                cells(section.codes, family: family, font: font, side: side)
                            } header: {
                                Text(section.name)
                                    .font(.caption.bold())
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.top, 8)
                                    .id(section.id)
                            }
                        }
                    } else {
                        cells(model.sections.flatMap(\.codes), family: family, font: font, side: side)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, isGrouped ? 0 : 10)
                .padding(.bottom, isGrouped ? 10 : 0)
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

    private func cells(_ codes: [UInt32], family: String, font: NSFont, side: CGFloat) -> some View {
        ForEach(codes, id: \.self) { code in
            SymbolCell(symbol: SavedSymbol(code: code, family: family), font: font,
                       side: side, model: model, copy: copy)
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
            SymbolGlyph(code: symbol.code, font: font)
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

    @AppStorage(ViewSettings.previewSizeKey) private var previewSize = ViewSettings.defaultPreviewSize

    var body: some View {
        HStack(spacing: 12) {
            if let symbol = model.hovered {
                let font = FontCatalog.font(family: symbol.family, size: previewSize)
                SymbolGlyph(code: symbol.code, font: font)
                    .frame(width: previewSize * 1.5, height: previewSize * 1.5)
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
        .frame(height: max(48, previewSize * 1.5 + 8))
    }
}

private struct FontList: View {
    let model: PickerModel

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(model.filteredFamilies, id: \.self) { family in
                        FontRow(family: family, model: model)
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

private struct FontRow: View {
    let family: String
    let model: PickerModel

    @State private var isHovered = false

    var body: some View {
        Button {
            model.select(family: family)
        } label: {
            HStack {
                Image(systemName: "checkmark").opacity(family == model.family ? 1 : 0)
                Text(family).lineLimit(1)
                Spacer(minLength: 12)
                Text(model.sample(for: family))
                    .font(Font(FontCatalog.font(family: family, size: 16)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(width: 130, height: 24, alignment: .trailing)
                    .clipped()
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(isHovered ? Color.accentColor.opacity(0.25) : .clear, in: .rect(cornerRadius: 5))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
