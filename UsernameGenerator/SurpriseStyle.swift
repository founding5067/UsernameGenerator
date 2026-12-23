//
//  SurpriseStyle.swift
//  UsernameGenerator
//

import Foundation

extension UsernameOptions {
    /// These options with a random style, for the Surprise Me button. Only the look of a username changes.
    /// Your word, initials, a kept word, Avoid lookalikes, the site rules and the word filter were chosen for a reason, so they stay.
    /// The rarer styles are picked less often, so most results still look like something you'd use.
    nonisolated func surprised<R: RandomNumberGenerator>(using rng: inout R) -> UsernameOptions {
        func chance(_ percent: Int) -> Bool { Int.random(in: 1...100, using: &rng) <= percent }

        var options = self
        repeat {
            // Always leave a slot for a random word next to your word and a kept one.
            let fewest = max(2, effectivePins.count + 1)
            options.wordCount = chance(70) ? fewest : max(3, fewest)
            options.madeUpWords = chance(15)
            options.themes = chance(25) ? [.any] : [WordTheme.allCases.filter { $0 != .any }.randomElement(using: &rng)!]
            options.pattern = chance(50) ? .adjectiveNoun : .random
            options.alliterate = chance(25)
            options.separators = [chance(40) ? .none : WordSeparator.allCases.randomElement(using: &rng)!]
            options.wordCases = [chance(50) ? .title : WordCase.allCases.randomElement(using: &rng)!]
            options.twists = [chance(80) ? .plain : WordTwist.allCases.randomElement(using: &rng)!]
            options.gamerTag = chance(10)
            options.includeNumber = chance(60)
            options.digitCount = Int.random(in: 2...4, using: &rng)
            options.numberPosition = chance(85) ? .end : .start
        } while options == self
        return options
    }
}
