//
//  Pronounceability.swift
//  UsernameGenerator
//
//  A rough guess at how easy a username is to say out loud, for reading it to a friend or on a stream.
//  It looks only at the letters and digits, on device.
//

import Foundation

nonisolated enum Pronounceability: Int, Comparable, CaseIterable, Sendable {
    case hard
    case okay
    case easy

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

    var label: String {
        switch self {
        case .easy: "Easy to say"
        case .okay: "Sayable"
        case .hard: "Hard to say"
        }
    }

    var systemImage: String {
        switch self {
        case .easy: "speaker.wave.3"
        case .okay: "speaker.wave.1"
        case .hard: "speaker.slash"
        }
    }

    private static let vowels: Set<Character> = ["a", "e", "i", "o", "u", "y"]

    /// Penalty points: long consonant clusters, too few vowels, digits inside words (leetspeak),
    /// long numbers and very long names. Under 1 is easy, under 3 is sayable, the rest is hard.
    static func penalty(for username: String) -> Double {
        let original = Array(username)
        let characters = Array(username.lowercased())
        var penalty = 0.0
        var letters = 0
        var vowelCount = 0
        var consonantRun = 0
        var digitRun = 0

        func endConsonantRun() {
            if consonantRun > 2 { penalty += Double(consonantRun - 2) }
            if consonantRun > 3 { penalty += 1 }
            consonantRun = 0
        }
        func endDigitRun() {
            if digitRun > 4 { penalty += Double(digitRun - 4) * 0.25 }
            digitRun = 0
        }

        for (index, character) in characters.enumerated() {
            if character.isLetter {
                endDigitRun()
                // A capital after a lowercase letter starts a new word (QuietOtter), and you pause between words.
                if index > 0, original[index].isUppercase, original[index - 1].isLowercase { endConsonantRun() }
                letters += 1
                if vowels.contains(character) {
                    vowelCount += 1
                    endConsonantRun()
                } else {
                    consonantRun += 1
                }
            } else if character.isNumber {
                endConsonantRun()
                digitRun += 1
                // A digit standing in for a letter, like the 3 in 0tt3r, has to be spelled out.
                let before = index > 0 && characters[index - 1].isLetter
                let after = index + 1 < characters.count && characters[index + 1].isLetter
                if before && after { penalty += 1 }
            } else {
                endConsonantRun()
                endDigitRun()
            }
        }
        endConsonantRun()
        endDigitRun()

        if letters > 0, Double(vowelCount) / Double(letters) < 0.25 { penalty += 2 }
        if letters > 20 { penalty += 1 }
        return penalty
    }

    static func rate(_ username: String) -> Pronounceability {
        let penalty = penalty(for: username)
        return penalty < 1 ? .easy : penalty < 3 ? .okay : .hard
    }
}
