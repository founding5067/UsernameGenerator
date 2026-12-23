//
//  SurpriseAndResetTests.swift
//  UsernameGeneratorTests
//

import Foundation
import Testing
@testable import UsernameGenerator

struct SurpriseAndResetTests {
    /// Every option set to something other than its default.
    private let custom = UsernameOptions(
        wordCount: 4, separators: [.hyphen, .none], wordCases: [.lower, .upper], includeNumber: false, digitCount: 6,
        themes: [.space, .food], limitLength: true, maxLength: 22, lettersAndDigitsOnly: true, includeBlockedWords: true,
        twists: [.leet], pattern: .adjectiveNoun, alliterate: true, pinnedWord: "cole", pinnedPosition: .end,
        madeUpWords: true, numberPosition: .start, gamerTag: true, initials: "cb", initialsPosition: .end,
        hiddenWords: ["otter", "badger"], avoidLookalikes: true
    )

    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "test-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    @Test func everySavedOptionLoadsBack() {
        withDefaults { d in
            SharedSettings.saveOptions(custom, to: d)
            #expect(SharedSettings.loadOptions(from: d) == custom)
        }
    }

    @Test func savingDefaultsReplacesOldChoices() {
        withDefaults { d in
            // A choice saved by the first version must not come back after a reset.
            d.set(WordTheme.space.rawValue, forKey: "theme")
            SharedSettings.saveOptions(custom, to: d)
            SharedSettings.saveOptions(UsernameOptions(), to: d)
            #expect(SharedSettings.loadOptions(from: d) == UsernameOptions())
        }
    }

    @Test func aKeptWordIsNeverSaved() {
        withDefaults { d in
            SharedSettings.saveOptions(UsernameOptions(keptWord: "otter", keptPosition: .end), to: d)
            #expect(SharedSettings.loadOptions(from: d) == UsernameOptions())
        }
    }

    @Test func surpriseKeepsWhatYouChoseForAReason() {
        var rng = SplitMix64(seed: 1)
        for _ in 0..<200 {
            let o = custom.surprised(using: &rng)
            #expect(o.pinnedWord == custom.pinnedWord)
            #expect(o.pinnedPosition == custom.pinnedPosition)
            #expect(o.initials == custom.initials)
            #expect(o.initialsPosition == custom.initialsPosition)
            #expect(o.limitLength == custom.limitLength)
            #expect(o.maxLength == custom.maxLength)
            #expect(o.lettersAndDigitsOnly == custom.lettersAndDigitsOnly)
            #expect(o.includeBlockedWords == custom.includeBlockedWords)
            #expect(o.avoidLookalikes == custom.avoidLookalikes)
            #expect(o.hiddenWords == custom.hiddenWords)
        }
    }

    @Test func surpriseAlwaysChangesSomethingAndLeavesARandomWord() {
        var rng = SplitMix64(seed: 2)
        var options = UsernameOptions(pinnedWord: "cole", keptWord: "otter")
        for _ in 0..<200 {
            let next = options.surprised(using: &rng)
            #expect(next != options)
            #expect(next.wordCount == 3)
            options = next
        }
    }

    @Test func surpriseStylesMakeUsernamesThatFollowTheSiteRules() {
        var rng = SplitMix64(seed: 3)
        let generator = UsernameGenerator()
        let start = UsernameOptions(limitLength: true, maxLength: 12, lettersAndDigitsOnly: true)
        for _ in 0..<100 {
            let name = generator.generate(options: start.surprised(using: &rng), using: &rng)
            #expect(!name.isEmpty)
            #expect(name.count <= 12)
            #expect(name.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) })
        }
    }
}
