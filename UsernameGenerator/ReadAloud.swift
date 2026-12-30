//
//  ReadAloud.swift
//  UsernameGenerator
//
//  Speaks a username with the system voice, on device, so you can hear how it sounds.
//

import AVFoundation

extension GeneratedUsername {
    /// The username written the way you'd say it: `QuietOtter42` becomes `quiet otter 4 2`.
    /// Separators are pauses, digits are read one at a time and leetspeak is read as the word it stands for.
    nonisolated var spokenText: String {
        var pieces: [String] = []
        var rest = text[...]
        for (index, word) in words.enumerated() {
            guard let range = rest.range(of: word, options: .caseInsensitive) else { continue }
            pieces += Self.spelledOut(rest[..<range.lowerBound])
            pieces += ownWords[index].map(Self.split) ?? Self.spoken(word: word)
            rest = rest[range.upperBound...]
        }
        pieces += Self.spelledOut(rest)
        return pieces.joined(separator: " ")
    }

    /// Whatever isn't a word (numbers, initials, the gamer tag), one character at a time.
    private nonisolated static func spelledOut(_ text: Substring) -> [String] {
        text.lowercased().filter { $0.isLetter || $0.isNumber }.map { String($0) }
    }

    private nonisolated static func spoken(word: String) -> [String] {
        let word = word.lowercased()
        guard word.contains(where: \.isNumber) else { return [word] }

        // Leetspeak replaces every a, e, i and o, so a word that still has one just contains numbers, like "cole99".
        let vowels: [Character: Character] = ["4": "a", "3": "e", "1": "i", "0": "o"]
        let isLeet = word.contains(where: \.isLetter)
            && !word.contains { "aeio".contains($0) }
            && word.allSatisfy { !$0.isNumber || vowels[$0] != nil }
        if isLeet { return [String(word.map { vowels[$0] ?? $0 })] }
        return split(word)
    }

    /// Letters together and digits one at a time: `cole99` becomes `cole`, `9`, `9`.
    private nonisolated static func split(_ word: String) -> [String] {
        var pieces: [String] = []
        var letters = ""
        for character in word {
            if character.isNumber {
                if !letters.isEmpty { pieces.append(letters) }
                letters = ""
                pieces.append(String(character))
            } else {
                letters.append(character)
            }
        }
        if !letters.isEmpty { pieces.append(letters) }
        return pieces
    }
}

@MainActor
final class UsernameSpeaker {
    private let synthesizer = AVSpeechSynthesizer()

    init() {
        #if !os(macOS)
        // Let the system manage the audio, so music dips while speaking and comes back after.
        synthesizer.usesApplicationAudioSession = false
        #endif
    }

    func speak(_ username: GeneratedUsername) {
        // A new request replaces the one being read.
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: username.spokenText)
        // The words are English. Keep the person's own voice if it is too.
        if !AVSpeechSynthesisVoice.currentLanguageCode().hasPrefix("en") {
            utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        }
        synthesizer.speak(utterance)
    }
}
