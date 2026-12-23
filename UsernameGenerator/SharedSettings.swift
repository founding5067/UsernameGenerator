//
//  SharedSettings.swift
//  UsernameGenerator
//
//  Option choices live in an App Group so the widget sees what you picked in the app.
//  Generated usernames are never stored.
//

import Foundation

nonisolated enum SharedSettings {
    /// Debug (dev) builds use their own bundle IDs and App Group so they never share data with an installed release app.
    /// Keep in step with `APP_GROUP_ID` in the project's build settings.
    #if DEBUG
    static let appGroupID = "group.com.colebraswell.UsernameGenerator.dev"
    #else
    static let appGroupID = "group.com.colebraswell.UsernameGenerator"
    #endif
    static let widgetKind = "UsernameWidget"

    /// UI tests launch the app with this argument to get a clean, separate store.
    static let uiTestingArgument = "-uiTesting"

    static let defaults: UserDefaults = {
        if ProcessInfo.processInfo.arguments.contains(uiTestingArgument) {
            let suite = "UsernameGenerator.UITests"
            UserDefaults.standard.removePersistentDomain(forName: suite)
            if let defaults = UserDefaults(suiteName: suite) {
                defaults.removePersistentDomain(forName: suite)
                return defaults
            }
        }
        return UserDefaults(suiteName: appGroupID) ?? .standard
    }()

    /// Separator, capitalization and theme were single choices before they became sets. Carries the old choice over.
    static func migrateLegacyKeys(in d: UserDefaults = defaults) {
        if d.string(forKey: "separators") == nil, let v = d.string(forKey: "separator").flatMap(WordSeparator.init(rawValue:)) {
            d.set(WordSeparator.encode([v]), forKey: "separators")
        }
        if d.string(forKey: "wordCases") == nil, let v = d.string(forKey: "wordCase").flatMap(WordCase.init(rawValue:)) {
            d.set(WordCase.encode([v]), forKey: "wordCases")
        }
        if d.string(forKey: "themes") == nil, let v = d.string(forKey: "theme").flatMap(WordTheme.init(rawValue:)) {
            d.set(WordTheme.encode([v]), forKey: "themes")
        }
    }

    /// Reads the options saved by the app's `@AppStorage` keys, falling back to the defaults.
    static func loadOptions(from d: UserDefaults = defaults) -> UsernameOptions {
        var options = UsernameOptions()
        if let v = d.object(forKey: "wordCount") as? Int { options.wordCount = v }
        if let v = d.string(forKey: "separators") {
            options.separators = WordSeparator.decode(v)
        } else if let v = d.string(forKey: "separator").flatMap(WordSeparator.init(rawValue:)) {
            // Saved before multiple separators could be chosen.
            options.separators = [v]
        }
        if let v = d.string(forKey: "wordCases") {
            options.wordCases = WordCase.decode(v)
        } else if let v = d.string(forKey: "wordCase").flatMap(WordCase.init(rawValue:)) {
            // Saved before multiple styles could be chosen.
            options.wordCases = [v]
        }
        if let v = d.object(forKey: "includeNumber") as? Bool { options.includeNumber = v }
        if let v = d.object(forKey: "digitCount") as? Int { options.digitCount = v }
        if let v = d.string(forKey: "themes") {
            options.themes = WordTheme.decode(v)
        } else if let v = d.string(forKey: "theme").flatMap(WordTheme.init(rawValue:)) {
            // Saved before multiple themes could be chosen.
            options.themes = [v]
        }
        if let v = d.object(forKey: "limitLength") as? Bool { options.limitLength = v }
        if let v = d.object(forKey: "maxLength") as? Int { options.maxLength = v }
        if let v = d.object(forKey: "lettersAndDigitsOnly") as? Bool { options.lettersAndDigitsOnly = v }
        if let v = d.object(forKey: "includeBlockedWords") as? Bool { options.includeBlockedWords = v }
        if let v = d.string(forKey: "twists") { options.twists = WordTwist.decode(v) }
        if let v = d.string(forKey: "pattern").flatMap(WordPattern.init(rawValue:)) { options.pattern = v }
        if let v = d.object(forKey: "alliterate") as? Bool { options.alliterate = v }
        if let v = d.object(forKey: "madeUpWords") as? Bool { options.madeUpWords = v }
        if let v = d.string(forKey: "customWord") { options.pinnedWord = v }
        if let v = d.string(forKey: "customWordPosition").flatMap(PinPosition.init(rawValue:)) { options.pinnedPosition = v }
        if let v = d.string(forKey: "numberPosition").flatMap(PinPosition.init(rawValue:)) { options.numberPosition = v }
        if let v = d.object(forKey: "gamerTag") as? Bool { options.gamerTag = v }
        if let v = d.string(forKey: "initials") { options.initials = v }
        if let v = d.string(forKey: "initialsPosition").flatMap(PinPosition.init(rawValue:)) { options.initialsPosition = v }
        if let v = d.object(forKey: "avoidLookalikes") as? Bool { options.avoidLookalikes = v }
        if let v = d.string(forKey: hiddenWordsKey) { options.hiddenWords = decodeHiddenWords(v) }
        return options
    }

    /// Writes every option under the keys `loadOptions` reads. A kept word is never saved.
    static func saveOptions(_ options: UsernameOptions, to d: UserDefaults = defaults) {
        d.set(options.wordCount, forKey: "wordCount")
        d.set(WordSeparator.encode(options.separators), forKey: "separators")
        d.set(WordCase.encode(options.wordCases), forKey: "wordCases")
        d.set(options.includeNumber, forKey: "includeNumber")
        d.set(options.digitCount, forKey: "digitCount")
        d.set(WordTheme.encode(options.themes), forKey: "themes")
        d.set(options.limitLength, forKey: "limitLength")
        d.set(options.maxLength, forKey: "maxLength")
        d.set(options.lettersAndDigitsOnly, forKey: "lettersAndDigitsOnly")
        d.set(options.includeBlockedWords, forKey: "includeBlockedWords")
        d.set(WordTwist.encode(options.twists), forKey: "twists")
        d.set(options.pattern.rawValue, forKey: "pattern")
        d.set(options.alliterate, forKey: "alliterate")
        d.set(options.madeUpWords, forKey: "madeUpWords")
        d.set(options.pinnedWord, forKey: "customWord")
        d.set(options.pinnedPosition.rawValue, forKey: "customWordPosition")
        d.set(options.numberPosition.rawValue, forKey: "numberPosition")
        d.set(options.gamerTag, forKey: "gamerTag")
        d.set(options.initials, forKey: "initials")
        d.set(options.initialsPosition.rawValue, forKey: "initialsPosition")
        d.set(options.avoidLookalikes, forKey: "avoidLookalikes")
        d.set(encodeHiddenWords(options.hiddenWords), forKey: hiddenWordsKey)
    }

    /// Mac only: whether the menu bar extra is shown.
    static let showInMenuBarKey = "showInMenuBar"

    /// Words you chose never to see again. Stored like the other choices, as one string.
    static let hiddenWordsKey = "hiddenWords"

    static func encodeHiddenWords(_ words: Set<String>) -> String {
        words.sorted().joined(separator: ",")
    }

    static func decodeHiddenWords(_ string: String) -> Set<String> {
        Set(string.split(separator: ",").map { String($0) })
    }
}
