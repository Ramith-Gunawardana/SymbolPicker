//
//  PickerModel.swift
//  SymbolPicker
//

import AppKit
import Observation

struct SavedSymbol: Codable, Hashable, Identifiable {
    let code: UInt32
    let family: String
    var id: Self { self }
}

@Observable
final class PickerModel {
    enum Mode { case symbols, fonts, settings, guide }

    private(set) var families: [String] = []
    private(set) var family: String
    private(set) var sections: [SymbolSection] = []
    private(set) var isLoading = false
    private(set) var recents: [SavedSymbol]
    private(set) var favourites: [SavedSymbol]

    var mode: Mode = .symbols {
        didSet {
            guard mode != oldValue else { return }
            query = ""
            if oldValue == .guide { defaults.set(true, forKey: "hasSeenGuide") }
            // Clearing the query outside symbols mode does not refresh the grid, so do it on return.
            if mode == .symbols { refresh() }
        }
    }
    var query = "" { didSet { if query != oldValue, mode == .symbols { refresh(delay: true) } } }
    var hovered: SavedSymbol?
    var message: String?
    var needsPermission = false
    /// The app that needs permission, or nil when no app has been allowed yet.
    var blockedApp: String?

    @ObservationIgnored var onInsert: (SavedSymbol) -> Void = { _ in }
    @ObservationIgnored private var allSections: [SymbolSection] = []
    @ObservationIgnored private var samples: [String: String] = [:]
    @ObservationIgnored private var loadedFamily: String?
    @ObservationIgnored private var refreshTask: Task<Void, Never>?
    @ObservationIgnored private let defaults = UserDefaults.standard

    private static let recentLimit = 20

    init() {
        family = UserDefaults.standard.string(forKey: "family") ?? "Helvetica Neue"
        recents = Self.load("recents")
        favourites = Self.load("favourites")
        reloadFamilies()
        refresh()
        if !defaults.bool(forKey: "hasSeenGuide") { mode = .guide }
    }

    var filteredFamilies: [String] {
        query.isEmpty ? families : families.filter { $0.localizedCaseInsensitiveContains(query) }
    }

    /// Picks up fonts installed or removed since the panel was last open.
    func reloadFamilies() {
        families = FontCatalog.families()
        if !families.contains(family), let fallback = families.first { select(family: fallback) }
    }

    func sample(for family: String) -> String {
        if let sample = samples[family] { return sample }
        let sample = FontCatalog.sample(family: family)
        samples[family] = sample
        return sample
    }

    func select(family newFamily: String) {
        mode = .symbols
        guard newFamily != family else { return }
        family = newFamily
        defaults.set(newFamily, forKey: "family")
        hovered = nil
        refresh()
    }

    func insert(_ symbol: SavedSymbol) {
        recents.removeAll { $0 == symbol }
        recents.insert(symbol, at: 0)
        recents = Array(recents.prefix(Self.recentLimit))
        save(recents, "recents")
        onInsert(symbol)
    }

    func toggleFavourite(_ symbol: SavedSymbol) {
        if favourites.contains(symbol) {
            favourites.removeAll { $0 == symbol }
        } else {
            favourites.append(symbol)
        }
        save(favourites, "favourites")
    }

    private func refresh(delay: Bool = false) {
        refreshTask?.cancel()
        let family = family, query = query
        let cached = loadedFamily == family ? allSections : nil
        isLoading = cached == nil
        refreshTask = Task {
            if delay { try? await Task.sleep(for: .milliseconds(120)) }
            guard !Task.isCancelled else { return }
            let work = Task.detached(priority: .userInitiated) {
                let font = FontCatalog.font(family: family, size: 20)
                let all = cached ?? FontCatalog.sections(for: font)
                let shown = query.isEmpty ? all : FontCatalog.search(query, in: all, font: font)
                return (all, shown)
            }
            let (all, shown) = await withTaskCancellationHandler { await work.value } onCancel: { work.cancel() }
            guard !Task.isCancelled else { return }
            allSections = all
            loadedFamily = family
            sections = shown
            isLoading = false
        }
    }

    private static func load(_ key: String) -> [SavedSymbol] {
        guard let data = UserDefaults.standard.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([SavedSymbol].self, from: data)) ?? []
    }

    private func save(_ symbols: [SavedSymbol], _ key: String) {
        defaults.set(try? JSONEncoder().encode(symbols), forKey: key)
    }
}
