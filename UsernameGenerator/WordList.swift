//
//  WordList.swift
//  UsernameGenerator
//
//  The words the generator can use. We maintain these lists ourselves: a word appears only if someone added it.
//

import Foundation

nonisolated enum WordList {
    /// Respellings of innocent words that read as profanity ("shut" and "deck" without vowels).
    static let blockedRespellings: Set<String> = ["sht", "dck"]

    /// Every approved word (see words.txt). The other lists are picked from this one.
    static let all: [String] = load(resource: "words")

    /// Adjectives for the adjective + noun pattern.
    static let adjectives: [String] = load(resource: "adjectives")

    /// Nouns for the noun slot when the theme is Any.
    static let nouns: [String] = load(resource: "nouns")

    static func load(resource: String) -> [String] {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "txt"),
              let contents = try? String(contentsOf: url, encoding: .utf8) else {
            assertionFailure("Missing word list \(resource).txt in bundle")
            return []
        }
        return contents
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }
    }
}

/// Optional vocabularies. Each theme file is picked from words.txt.
nonisolated enum WordTheme: String, CaseIterable, Identifiable, Sendable, SetStorable {
    case any
    case animals
    case nature
    case space
    case food
    case ocean
    case weather
    case music
    case colors
    case fantasy
    case sports
    case spooky
    case tech
    case mythology
    case gems

    var id: String { rawValue }

    var label: String {
        switch self {
        case .any: "Any"
        case .animals: "Animals"
        case .nature: "Nature"
        case .space: "Space"
        case .food: "Food"
        case .ocean: "Ocean"
        case .weather: "Weather"
        case .music: "Music"
        case .colors: "Colors"
        case .fantasy: "Fantasy"
        case .sports: "Sports"
        case .spooky: "Spooky"
        case .tech: "Tech"
        case .mythology: "Mythology"
        case .gems: "Gems"
        }
    }

    var words: [String] { Self.cache[self] ?? WordList.all }

    /// Words for the noun slot of the adjective + noun pattern. Themes are already nouns.
    var nouns: [String] {
        self == .any ? WordList.nouns : words
    }

    /// The combined vocabulary of several themes, without repeats.
    static func words(for themes: [WordTheme]) -> [String] {
        union(themes, kind: "words:") { $0.words }
    }

    static func nouns(for themes: [WordTheme]) -> [String] {
        union(themes, kind: "nouns:") { $0.nouns }
    }

    private static func union(_ themes: [WordTheme], kind: String, _ words: (WordTheme) -> [String]) -> [String] {
        guard themes.count > 1 else { return words(themes.first ?? .any) }
        let key = kind + themes.map(\.rawValue).joined(separator: ",")
        if let cached = unionCache.value(for: key) { return cached }
        var seen = Set<String>()
        let merged = themes.flatMap(words).filter { seen.insert($0).inserted }
        unionCache.set(merged, for: key)
        return merged
    }

    /// Merged vocabularies are rebuilt only when the combination of themes changes.
    private final class UnionCache: @unchecked Sendable {
        private let lock = NSLock()
        private var storage: [String: [String]] = [:]

        func value(for key: String) -> [String]? {
            lock.lock(); defer { lock.unlock() }
            return storage[key]
        }

        func set(_ words: [String], for key: String) {
            lock.lock(); defer { lock.unlock() }
            storage[key] = words
        }
    }

    private static let unionCache = UnionCache()

    private static let cache: [WordTheme: [String]] = Dictionary(uniqueKeysWithValues: allCases.map { theme in
        let words = theme == .any ? WordList.all : WordList.load(resource: theme.rawValue)
        return (theme, words)
    })
}
