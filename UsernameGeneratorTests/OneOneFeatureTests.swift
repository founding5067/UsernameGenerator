//
//  OneOneFeatureTests.swift
//  UsernameGeneratorTests
//
//  Version 1.1: digits at the start, gamer style, initials, hidden words and the pronounceability guess.
//

import Foundation
import Testing
@testable import UsernameGenerator

struct OneOneFeatureTests {
    private let generator = UsernameGenerator(words: ["alpha", "bravo", "charlie"])

    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "test-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    // MARK: - Number position

    @Test func digitsCanGoFirst() {
        let options = UsernameOptions(separators: [.hyphen], digitCount: 3, numberPosition: .start)
        for _ in 0..<20 {
            let parts = generator.generate(options: options).split(separator: "-")
            #expect(parts.count == 3)
            #expect(parts.first?.count == 3)
            #expect(parts.first?.allSatisfy { $0.isNumber } == true)
            #expect(parts.last?.allSatisfy { $0.isLetter } == true)
        }
    }

    @Test func digitsStayLastByDefault() {
        let name = generator.generate(options: UsernameOptions(separators: [.hyphen]))
        #expect(name.split(separator: "-").last?.allSatisfy { $0.isNumber } == true)
    }

    // MARK: - Gamer style

    @Test func gamerStyleWrapsTheName() {
        let name = generator.generate(options: UsernameOptions(includeNumber: false, gamerTag: true))
        #expect(name.hasPrefix("xX_"))
        #expect(name.hasSuffix("_Xx"))
    }

    @Test func gamerStyleWithLettersOnlyHasNoUnderscores() {
        let name = generator.generate(options: UsernameOptions(lettersAndDigitsOnly: true, gamerTag: true))
        #expect(name.hasPrefix("xX"))
        #expect(name.hasSuffix("Xx") || name.last?.isNumber == true)
        #expect(name.allSatisfy { $0.isLetter || $0.isNumber })
    }

    @Test(arguments: UsernameOptions.maxLengthRange)
    func gamerStyleAndInitialsRespectTheLengthLimit(limit: Int) {
        let generator = UsernameGenerator()
        let options = UsernameOptions(wordCount: 3, separators: [.hyphen], limitLength: true, maxLength: limit,
                                      gamerTag: true, initials: "cb")
        for _ in 0..<20 {
            #expect(generator.generate(options: options).count <= limit)
        }
    }

    @Test func gamerStyleIsDroppedBeforeWords() {
        // 3 + 5 + 3 = 11: no room for the tag and a second word, so the tag goes and both words stay.
        let options = UsernameOptions(wordCount: 2, includeNumber: false, limitLength: true, maxLength: 10, gamerTag: true)
        let name = generator.generate(options: options)
        #expect(!name.hasPrefix("xX"))
        #expect(name.count == 10)
    }

    // MARK: - Initials

    @Test func initialsAreAddedAtTheStartWithoutTakingASlot() {
        let options = UsernameOptions(wordCount: 2, separators: [.period], wordCases: [.lower], includeNumber: false, initials: "cb")
        let parts = generator.generate(options: options).split(separator: ".")
        #expect(parts.count == 3)
        #expect(parts.first == "cb")
    }

    @Test func initialsCanGoAtTheEnd() {
        let options = UsernameOptions(separators: [.period], wordCases: [.lower], digitCount: 2,
                                      initials: "cb", initialsPosition: .end)
        let parts = generator.generate(options: options).split(separator: ".")
        #expect(parts.count == 4)
        #expect(parts[2] == "cb")
        #expect(parts[3].allSatisfy { $0.isNumber })
    }

    @Test func initialsAreCleanedAndCapped() {
        #expect(UsernameOptions(initials: "C.B.R.X").effectiveInitials == "cbr")
        #expect(UsernameOptions(initials: "12!").effectiveInitials == nil)
        #expect(UsernameOptions(initials: "").effectiveInitials == nil)
    }

    @Test func initialsFollowTheCapitalization() {
        let title = generator.generate(options: UsernameOptions(separators: [.period], wordCases: [.title], includeNumber: false, initials: "cb"))
        #expect(title.hasPrefix("CB."))
        let camel = generator.generate(options: UsernameOptions(separators: [.period], wordCases: [.camel], includeNumber: false, initials: "cb"))
        #expect(camel.hasPrefix("cb."))
    }

    @Test func initialsWithOneWordAndNoDigitsAreStillJoined() {
        let options = UsernameOptions(wordCount: 1, separators: [.hyphen, .period], includeNumber: false, initials: "cb")
        // One word plus initials is two parts, so each separator gives a different username.
        let single = UsernameOptions(wordCount: 1, separators: [.hyphen], includeNumber: false, initials: "cb")
        #expect(generator.combinationCount(options: options) == 2 * generator.combinationCount(options: single))
    }

    // MARK: - Hidden words

    @Test func hiddenWordsNeverAppear() {
        let options = UsernameOptions(wordCount: 3, separators: [.hyphen], wordCases: [.lower], includeNumber: false,
                                      hiddenWords: ["alpha", "bravo"])
        for _ in 0..<30 {
            #expect(generator.generate(options: options) == "charlie-charlie-charlie")
        }
    }

    @Test func hiddenWordsLowerTheCount() {
        let all = generator.combinationCount(options: UsernameOptions(includeNumber: false))
        let fewer = generator.combinationCount(options: UsernameOptions(includeNumber: false, hiddenWords: ["alpha"]))
        #expect(all == 9)
        #expect(fewer == 4)
    }

    @Test func hiddenRespelledWordIsHidden() {
        let options = UsernameOptions(wordCount: 1, wordCases: [.lower], includeNumber: false, twists: [.leet],
                                      hiddenWords: ["4lph4", "br4v0"])
        for _ in 0..<20 {
            #expect(generator.generate(options: options) == "ch4rl13")
        }
    }

    @Test func yourOwnWordIsNeverHidden() {
        let options = UsernameOptions(wordCount: 2, separators: [.hyphen], wordCases: [.lower], includeNumber: false,
                                      pinnedWord: "alpha", hiddenWords: ["alpha"])
        for _ in 0..<20 {
            let parts = generator.generate(options: options).split(separator: "-")
            #expect(parts.first == "alpha")
            #expect(parts.last != "alpha")
        }
    }

    @Test func hidingEveryWordGivesNothingRatherThanAHiddenWord() {
        let options = UsernameOptions(includeNumber: false, hiddenWords: ["alpha", "bravo", "charlie"])
        #expect(generator.generate(options: options).isEmpty)
        #expect(generator.combinationCount(options: options) == 0)
    }

    @Test func hiddenWordsRoundTrip() {
        let words: Set<String> = ["otter", "0tt3r", "badger"]
        #expect(SharedSettings.decodeHiddenWords(SharedSettings.encodeHiddenWords(words)) == words)
        #expect(SharedSettings.decodeHiddenWords("").isEmpty)
    }

    // MARK: - Saved settings

    @Test func newOptionsDefaultToTheOldBehavior() {
        let o = UsernameOptions()
        #expect(o.numberPosition == .end)
        #expect(!o.gamerTag)
        #expect(o.initials.isEmpty)
        #expect(o.initialsPosition == .start)
        #expect(o.hiddenWords.isEmpty)
    }

    @Test func newOptionsLoadFromSettings() {
        withDefaults { d in
            d.set("start", forKey: "numberPosition")
            d.set(true, forKey: "gamerTag")
            d.set("cb", forKey: "initials")
            d.set("end", forKey: "initialsPosition")
            d.set("badger,otter", forKey: SharedSettings.hiddenWordsKey)

            let expected = UsernameOptions(numberPosition: .start, gamerTag: true, initials: "cb",
                                           initialsPosition: .end, hiddenWords: ["badger", "otter"])
            #expect(SharedSettings.loadOptions(from: d) == expected)
        }
    }

    // MARK: - Pronounceability

    @Test func plainWordsAreEasyToSay() {
        #expect(Pronounceability.rate("QuietOtter4821") == .easy)
        #expect(Pronounceability.rate("brave-falcon") == .easy)
    }

    @Test func noVowelsIsHardToSay() {
        #expect(Pronounceability.rate("Qtttr") == .hard)
        #expect(Pronounceability.rate("strngthbrdg") == .hard)
    }

    @Test func capitalsMarkWhereWordsBreak() {
        // "tsgl" is one cluster only when the words run together.
        #expect(Pronounceability.rate("CongratsGlitter") > Pronounceability.rate("congratsglitter"))
    }

    @Test func leetspeakIsHarderThanPlain() {
        #expect(Pronounceability.rate("0tt3rb4dg3r") < Pronounceability.rate("otterbadger"))
    }

    @Test func longNumbersCostALittle() {
        #expect(Pronounceability.penalty(for: "otter123456") > Pronounceability.penalty(for: "otter1234"))
    }

    @Test func madeUpWordsAreEasyToSay() {
        // Made-up words are built from consonant-vowel syllables, so nearly all should be easy.
        let pool = MadeUpWords.pool
        let sample = stride(from: 0, to: pool.count, by: 37).map { pool[$0] }
        let easy = sample.filter { Pronounceability.rate($0) == .easy }.count
        #expect(easy * 10 >= sample.count * 9)
    }
}
