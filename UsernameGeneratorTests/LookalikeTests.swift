//
//  LookalikeTests.swift
//  UsernameGeneratorTests
//

import Testing
@testable import UsernameGenerator

struct LookalikeTests {
    private func isClear(_ name: String) -> Bool { !name.contains(where: Lookalikes.characters.contains) }

    @Test(arguments: WordCase.allCases, WordTwist.allCases)
    func everyStyleIsClear(wordCase: WordCase, twist: WordTwist) {
        var rng = SplitMix64(seed: 4)
        let generator = UsernameGenerator()
        for count in 1...4 {
            for pattern in WordPattern.allCases {
                let options = UsernameOptions(wordCount: count, wordCases: [wordCase], digitCount: 6, twists: [twist],
                                              pattern: pattern, avoidLookalikes: true)
                for _ in 0..<10 {
                    let name = generator.generate(options: options, using: &rng)
                    #expect(!name.isEmpty && isClear(name), "\(name)")
                }
            }
        }
    }

    @Test(arguments: WordTheme.allCases)
    func everyThemeHasClearWords(theme: WordTheme) {
        var rng = SplitMix64(seed: 5)
        let generator = UsernameGenerator()
        for wordCase in WordCase.allCases {
            let options = UsernameOptions(wordCases: [wordCase], themes: [theme], avoidLookalikes: true)
            for _ in 0..<20 {
                let name = generator.generate(options: options, using: &rng)
                #expect(isClear(name), "\(name)")
            }
        }
    }

    @Test func clearWithAlliterationMadeUpWordsAndALengthLimit() {
        var rng = SplitMix64(seed: 6)
        let generator = UsernameGenerator()
        for madeUp in [false, true] {
            let options = UsernameOptions(wordCases: Set(WordCase.allCases), limitLength: true, maxLength: 12, alliterate: true,
                                          madeUpWords: madeUp, avoidLookalikes: true)
            for _ in 0..<100 {
                let name = generator.generate(options: options, using: &rng)
                #expect(isClear(name) && name.count <= 12, "\(name)")
            }
        }
    }

    @Test func yourWordAndInitialsAreNotChanged() {
        let generator = UsernameGenerator(words: ["bat"])
        let options = UsernameOptions(wordCases: [.lower], includeNumber: false, pinnedWord: "lol01", initials: "il", avoidLookalikes: true)
        #expect(generator.generate(options: options) == "illol01bat")
    }

    @Test func aVocabularyWithNoClearWordsStillWorks() {
        let options = UsernameOptions(wordCount: 1, wordCases: [.lower], includeNumber: false, avoidLookalikes: true)
        #expect(UsernameGenerator(words: ["llama"]).generate(options: options) == "llama")
    }

    @Test func combinationsCountOnlyClearUsernames() {
        let generator = UsernameGenerator(words: ["bat", "llama", "igloo", "lark"])
        func count(_ cases: Set<WordCase>, words: Int, digits: Bool = false) -> Double {
            generator.combinationCount(options: UsernameOptions(wordCount: words, wordCases: cases, includeNumber: digits,
                                                                digitCount: 1, avoidLookalikes: true))
        }
        #expect(count([.lower], words: 1) == 1) // bat
        #expect(count([.title], words: 1) == 2) // Bat, Lark
        #expect(count([.camel], words: 2) == 2) // bat, then Bat or Lark
        #expect(count([.upper], words: 1) == 3) // BAT, LLAMA, LARK
        #expect(count([.lower, .title], words: 1) == 3)
        #expect(count([.lower], words: 1, digits: true) == 8)
    }

    /// Space has a single word without i, l or o, so every username used to be the same one.
    @Test(arguments: WordTheme.allCases, WordTwist.allCases)
    func smallThemesStillGiveVariedClearNames(theme: WordTheme, twist: WordTwist) {
        var rng = SplitMix64(seed: 7)
        for wordCase in WordCase.allCases {
            for pattern in WordPattern.allCases {
                let options = UsernameOptions(wordCases: [wordCase], includeNumber: false, themes: [theme], twists: [twist],
                                              pattern: pattern, avoidLookalikes: true)
                let names = (0..<20).map { _ in UsernameGenerator().generate(options: options, using: &rng) }
                #expect(names.allSatisfy(isClear), "\(wordCase) \(pattern): \(names)")
                #expect(Set(names).count > 5, "\(wordCase) \(pattern): \(names)")
            }
        }
    }

    @Test func toppingUpNeverBringsBackHiddenWords() {
        let hidden: Set<String> = ["venus", "wrath", "bacon"]
        let options = UsernameOptions(wordCases: [.alternating], themes: [.space], hiddenWords: hidden, avoidLookalikes: true)
        let words = UsernameGenerator().generateDetailedBatch(options: options, count: 200).flatMap(\.words)
        #expect(hidden.isDisjoint(with: words))
    }

    @Test func capitalsNeverAddALookalikeToWhatYouTyped() {
        let generator = UsernameGenerator(words: ["bat"])
        func name(_ wordCase: WordCase, word: String = "", kept: String = "", initials: String = "") -> String {
            generator.generate(options: UsernameOptions(wordCases: [wordCase], includeNumber: false, pinnedWord: word, keptWord: kept,
                                                        initials: initials, avoidLookalikes: true))
        }
        #expect(name(.title, word: "otter") == "otterBat")
        #expect(name(.upper, kept: "otter") == "otterBAT")
        #expect(name(.title, initials: "jo") == "joBatBat")
        // Nothing to gain from lowercase here, so the style applies as usual.
        #expect(name(.title, word: "cole") == "ColeBat")
        #expect(name(.title, initials: "cb") == "CBBatBat")
    }

    @Test func stylesThatLeaveYourWordLowercaseCountOnce() {
        let options = UsernameOptions(wordCount: 1, wordCases: [.lower, .title], includeNumber: false, pinnedWord: "otter", avoidLookalikes: true)
        #expect(UsernameGenerator().combinationCount(options: options) == 1)
    }

    /// The quick check reads bytes, so compare it with really spelling each word out.
    @Test(arguments: WordCase.allCases, [true, false])
    func clearMatchesTheRealSpelling(wordCase: WordCase, isFirst: Bool) {
        for twist in WordTwist.allCases {
            let pool = twist.apply(to: WordList.eff)
            let expected = pool.filter { word in
                let spellings = wordCase == .alternating
                    ? [word.lowercased(), word.uppercased()]
                    : [isFirst ? wordCase.apply(to: [word])[0] : wordCase.apply(to: ["a", word])[1]]
                return spellings.allSatisfy(isClear)
            }
            #expect(Lookalikes.clear(pool, in: wordCase, isFirst: isFirst) == expected)
        }
    }
}
