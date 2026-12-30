//
//  ReadAloudTests.swift
//  UsernameGeneratorTests
//

import Testing
@testable import UsernameGenerator

struct ReadAloudTests {
    @Test(arguments: [
        ("QuietOtter4821", ["quiet", "otter"], "quiet otter 4 8 2 1"),
        ("quietotter", ["quiet", "otter"], "quiet otter"),
        ("07-BRAVE-FALCON", ["brave", "falcon"], "0 7 brave falcon"),
        ("CB.QuietOtter", ["quiet", "otter"], "c b quiet otter"),
        ("xX_QuietOtter_Xx", ["quiet", "otter"], "x x quiet otter x x"),
        // Leetspeak is read as the word. Numbers in your own word are not leetspeak.
        ("Qu13t0tt3r42", ["qu13t", "0tt3r"], "quiet otter 4 2"),
        ("cole13-Otter", ["cole13", "otter"], "cole 1 3 otter"),
        ("r2d2-Otter", ["r2d2", "otter"], "r 2 d 2 otter"),
        ("1340Otter", ["1340", "otter"], "1 3 4 0 otter"),
    ])
    func spokenText(text: String, words: [String], expected: String) {
        #expect(GeneratedUsername(text: text, words: words).spokenText == expected)
    }

    @Test func everyGeneratedWordIsSpoken() {
        let options = UsernameOptions(separators: Set(WordSeparator.allCases), wordCases: Set(WordCase.allCases), digitCount: 3)
        for username in UsernameGenerator().generateDetailedBatch(options: options, count: 200) {
            let digits = username.text.filter(\.isNumber).map { String($0) }
            #expect(username.spokenText == (username.words + digits).joined(separator: " "), "\(username.text)")
        }
    }

    @Test(arguments: [
        ("ps4", WordTwist.plain, "ps 4"), ("mp3", .plain, "mp 3"), ("ps4", .leet, "ps 4"),
        ("cole99", .leet, "cole 9 9"), ("otter", .leet, "otter"),
    ])
    func yourWordIsReadAsTyped(word: String, twist: WordTwist, expected: String) {
        let options = UsernameOptions(includeNumber: false, twists: [twist], pinnedWord: word)
        let name = UsernameGenerator(words: ["sky"]).generateDetailedBatch(options: options, count: 1)[0]
        #expect(name.spokenText == expected + " sky")
    }
}
