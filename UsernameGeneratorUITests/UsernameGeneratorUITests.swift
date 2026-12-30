//
//  UsernameGeneratorUITests.swift
//  UsernameGeneratorUITests
//
//  Runs on macOS, iPhone, iPad and Apple Vision. The app is launched with `-uiTesting`, which gives
//  it a clean settings store, so every test starts from the default options.
//

import XCTest
#if os(macOS)
import AppKit
#endif

final class UsernameGeneratorUITests: XCTestCase {
    private var app: XCUIApplication!

    @MainActor
    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()
        app.activate()
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 10), "No usernames appeared")
    }

    // MARK: - Helpers

    private var rows: XCUIElementQuery {
        app.buttons.matching(identifier: "username")
    }

    private var usernames: [String] {
        scrollToTop()
        return rows.allElementsBoundByIndex.map(\.label)
    }

    /// The form's scroll container. Gestures need a real element; on visionOS the app element has no scene to send them to.
    private var form: XCUIElement {
        let list = app.collectionViews.firstMatch
        return list.exists ? list : app.scrollViews.firstMatch
    }

    /// Changing an option can scroll the form down, and rows that leave the screen stop existing.
    private func scrollToTop() {
        for _ in 0..<10 where !(app.buttons["generate"].exists && app.buttons["generate"].isHittable) {
            #if os(macOS)
            app.scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: 300)
            #else
            form.swipeDown()
            #endif
        }
    }

    private func generate() {
        scrollToTop()
        press(app.buttons["generate"])
    }

    /// iPhone and iPad expose a stepper as two buttons named "<id>-Increment" and "<id>-Decrement".
    /// macOS exposes one stepper element with increment and decrement arrows.
    /// visionOS exposes one stepper element with buttons named "plus" and "minus".
    private func stepperButton(_ id: String, up: Bool) -> XCUIElement {
        #if os(iOS)
        app.buttons["\(id)-\(up ? "Increment" : "Decrement")"]
        #elseif os(macOS)
        let stepper = app.steppers[id]
        return (up ? stepper.incrementArrows : stepper.decrementArrows).firstMatch
        #else
        app.steppers[id].buttons[up ? "plus" : "minus"]
        #endif
    }

    private func stepperExists(_ id: String) -> Bool {
        #if os(iOS)
        app.buttons["\(id)-Increment"].exists
        #else
        app.steppers[id].exists
        #endif
    }

    /// Finds an element by identifier whatever its type, since SwiftUI maps controls differently per platform.
    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Scrolls the form until the element can be hit. Rows off screen don't exist until they scroll into view,
    /// so start from the top to reach rows above the current position as well as below it.
    private func reveal(_ element: XCUIElement) {
        if !(element.exists && element.isHittable) { scrollToTop() }
        for _ in 0..<10 where !(element.exists && element.isHittable) {
            #if os(macOS)
            app.scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: -300)
            #else
            form.swipeUp()
            #endif
        }
        XCTAssertTrue(element.exists && element.isHittable, "\(element) can't be reached")
    }

    private func toggle(_ id: String) {
        let control = app.switches[id]
        reveal(control)
        #if os(macOS)
        control.click()
        #elseif os(visionOS)
        // The switch element covers the whole row, and tapping anywhere on it toggles.
        control.tap()
        #else
        // The row's label is also tappable text, so aim for the switch itself.
        // It sits a fixed distance from the trailing edge, however wide the row is.
        control.coordinate(withNormalizedOffset: CGVector(dx: 1 - 45 / control.frame.width, dy: 0.5)).tap()
        #endif
    }

    private func step(_ id: String, up: Bool, times: Int = 1) {
        reveal(stepperButton(id, up: up))
        for _ in 0..<times {
            press(stepperButton(id, up: up))
        }
    }

    /// Clicks on macOS and taps elsewhere.
    private func press(_ element: XCUIElement) {
        #if os(macOS)
        element.click()
        #else
        element.tap()
        #endif
    }

    /// The visible text of an element. Static text keeps it in `value` on some platforms.
    private func text(_ id: String) -> String {
        let element = element(id)
        return element.label.isEmpty ? (element.value as? String ?? "") : element.label
    }

    /// The UI updates a moment after a tap, so wait for the condition instead of reading once.
    private func wait(_ message: String, timeout: TimeInterval = 5, until condition: () -> Bool) {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() && Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        XCTAssertTrue(condition(), message)
    }

    private func capitals(in name: String) -> Int {
        name.filter(\.isUppercase).count
    }

    // MARK: - Tests

    @MainActor
    func testLaunchShowsFiveUsernames() {
        XCTAssertEqual(rows.count, 5)
        XCTAssertTrue(usernames.allSatisfy { !$0.isEmpty })
        XCTAssertTrue(element("strength").exists)
        XCTAssertTrue(element("generate").exists)
    }

    @MainActor
    func testGenerateReplacesUsernames() {
        let before = usernames
        generate()
        wait("Usernames did not change") { usernames != before }
        XCTAssertEqual(rows.count, 5)
    }

    @MainActor
    func testTappingAUsernameCopiesIt() {
        let name = rows.firstMatch.label
        press(rows.firstMatch)
        wait("Row was not marked as copied") { rows.firstMatch.value as? String == "Copied" }
        #if os(macOS)
        XCTAssertEqual(NSPasteboard.general.string(forType: .string), name)
        #endif
    }

    @MainActor
    func testReadAloudIsInTheContextMenu() {
        openContextMenu(on: rows.firstMatch)
        #if os(macOS)
        let readAloud = app.menuItems["Read Aloud"]
        #else
        let readAloud = app.buttons["Read Aloud"]
        #endif
        XCTAssertTrue(readAloud.waitForExistence(timeout: 5))
        press(readAloud)
        XCTAssertEqual(rows.count, 5)
    }

    @MainActor
    func testWordCountChangesUsernames() {
        // Title case with no separator: each word starts with one capital letter.
        XCTAssertTrue(usernames.allSatisfy { capitals(in: $0) == 2 }, "\(usernames)")
        let strength = text("strength")
        XCTAssertFalse(strength.isEmpty)
        step("wordCount", up: true)
        wait("Usernames did not get a third word") { usernames.allSatisfy { capitals(in: $0) == 3 } }
        XCTAssertNotEqual(text("strength"), strength)
    }

    @MainActor
    func testTurningNumbersOff() {
        XCTAssertTrue(usernames.allSatisfy { $0.contains(where: \.isNumber) })
        // Rows below the fold only exist once scrolled to, so bring the toggle and its stepper into view first.
        reveal(app.switches["addNumbers"])
        reveal(stepperButton("digitCount", up: true))
        XCTAssertTrue(stepperExists("digitCount"))
        toggle("addNumbers")
        wait("Usernames still have numbers") { usernames.allSatisfy { !$0.contains(where: \.isNumber) } }
        XCTAssertFalse(stepperExists("digitCount"))
    }

    @MainActor
    func testLengthLimitIsRespected() {
        toggle("limitLength")
        step("maxLength", up: false, times: 9)
        wait("Usernames are longer than 6") { usernames.allSatisfy { $0.count <= 6 } }
        generate()
        wait("New usernames are longer than 6") { usernames.allSatisfy { $0.count <= 6 } }
    }

    @MainActor
    func testOneWordDisablesPatternAndAlliteration() {
        reveal(element("pattern"))
        XCTAssertTrue(element("alliterate").isEnabled)
        step("wordCount", up: false)
        wait("Usernames did not drop to one word") { usernames.allSatisfy { capitals(in: $0) == 1 } }
        reveal(element("alliterate"))
        XCTAssertFalse(element("alliterate").isEnabled)
        XCTAssertFalse(element("pattern").exists)
        XCTAssertTrue(element("patternFixed").exists)
    }

    @MainActor
    func testLettersAndNumbersOnlyDisablesSeparators() {
        reveal(element("separatorMenu"))
        XCTAssertTrue(element("separatorMenu").isEnabled)
        toggle("lettersOnly")
        reveal(element("separatorMenu"))
        wait("Separator menu is still enabled") { !element("separatorMenu").isEnabled }
    }

    @MainActor
    func testPickingASecondSeparator() {
        reveal(element("separatorMenu"))
        #if os(iOS)
        // On iPhone and iPad the whole row is one button, but only the value at the trailing edge opens the menu.
        let menu = element("separatorMenu")
        menu.coordinate(withNormalizedOffset: CGVector(dx: 1 - 40 / menu.frame.width, dy: 0.5)).tap()
        #else
        press(element("separatorMenu"))
        #endif
        let hyphen = app.descendants(matching: .any)["Hyphen ( - )"].firstMatch
        XCTAssertTrue(hyphen.waitForExistence(timeout: 5))
        press(hyphen)
        #if !os(macOS)
        // The menu stays open on iOS and visionOS so several choices can be made. Tap outside to close it.
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.12)).tap()
        // The menu row may have scrolled out of view, and a missing element can't be read.
        reveal(element("separatorMenu"))
        wait("Separator menu does not show 2 separators") { element("separatorMenu").label.contains("2 separators") }
        #endif

        // Each username picks either no separator or a hyphen, so hyphens turn up across a few batches.
        var sawHyphen = false
        for _ in 0..<10 where !sawHyphen {
            let before = usernames
            generate()
            wait("Usernames did not change") { usernames != before }
            sawHyphen = usernames.contains { $0.contains("-") }
        }
        XCTAssertTrue(sawHyphen)
    }

    // MARK: - Helpers for the newer controls

    /// Opens the menu behind a row. On iPhone and iPad only the value at the trailing edge opens it.
    private func openMenu(_ id: String) {
        reveal(element(id))
        #if os(iOS)
        let menu = element(id)
        menu.coordinate(withNormalizedOffset: CGVector(dx: 1 - 40 / menu.frame.width, dy: 0.5)).tap()
        #else
        press(element(id))
        #endif
    }

    /// A menu item or button with this title.
    private func menuChoice(_ title: String) -> XCUIElement {
        app.descendants(matching: .any)[title].firstMatch
    }

    /// Picks one value from a picker row. The menu closes by itself afterwards.
    private func pickFromPicker(_ id: String, _ title: String) {
        reveal(element(id))
        press(element(id))
        let choice = menuChoice(title)
        XCTAssertTrue(choice.waitForExistence(timeout: 5), "No menu item named \(title)")
        press(choice)
    }

    #if !os(visionOS)
    private func typeYourWord(_ word: String) {
        let field = app.textFields["customWord"]
        reveal(field)
        press(field)
        field.typeText(word)
        #if os(iOS)
        field.typeText("\n")
        #endif
    }
    #endif

    private func openContextMenu(on row: XCUIElement) {
        #if os(macOS)
        row.rightClick()
        // The menu opens after the click returns. Wait for its first item; with one word it has none to wait for.
        _ = keepItemQuery().firstMatch.waitForExistence(timeout: 2)
        #else
        row.press(forDuration: 1.0)
        #endif
    }

    /// The "Keep “word”" items of an open context menu. macOS menu items carry their text in `title`, not `label`.
    private func keepItemQuery() -> XCUIElementQuery {
        #if os(macOS)
        app.menuItems.matching(NSPredicate(format: "title BEGINSWITH %@", "Keep “"))
        #else
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Keep “"))
        #endif
    }

    /// The "Keep “word”" choices in an open context menu, in the order of the words.
    private func keepChoices() -> [XCUIElement] {
        keepItemQuery().allElementsBoundByIndex
    }

    private func keepTitle(of choice: XCUIElement) -> String {
        #if os(macOS)
        choice.title
        #else
        choice.label
        #endif
    }

    private func word(fromKeepLabel label: String) -> String {
        String(label.drop { $0 != "“" }.dropFirst().prefix { $0 != "”" })
    }

    /// Keeps one word of the first result. Returns the word, lowercase as it is listed in the menu.
    @discardableResult
    private func keepWord(at index: Int?) -> String {
        scrollToTop()
        openContextMenu(on: rows.firstMatch)
        let choices = keepChoices()
        XCTAssertFalse(choices.isEmpty, "The context menu has no Keep choices")
        let choice = index.map { choices[min($0, choices.count - 1)] } ?? choices[choices.count - 1]
        let kept = word(fromKeepLabel: keepTitle(of: choice))
        press(choice)
        return kept
    }

    // MARK: - Your own word

    #if !os(visionOS)
    @MainActor
    func testYourWordAppearsAtTheStartOfEveryUsername() {
        typeYourWord("zed")
        // Title case, so the word shows up as "Zed".
        wait("Not every username starts with the word") { usernames.allSatisfy { $0.hasPrefix("Zed") } }
        generate()
        wait("Rerolling dropped the word") { usernames.allSatisfy { $0.hasPrefix("Zed") } }
    }

    @MainActor
    func testYourWordCanMoveToTheEnd() {
        toggle("addNumbers")
        typeYourWord("zed")
        wait("Not every username starts with the word") { usernames.allSatisfy { $0.hasPrefix("Zed") } }
        pickFromPicker("customWordPosition", "End")
        wait("Not every username ends with the word") { usernames.allSatisfy { $0.hasSuffix("Zed") } }
        XCTAssertTrue(usernames.allSatisfy { !$0.hasPrefix("Zed") })
    }

    @MainActor
    func testYourWordTakesOneOfTheWordSlots() {
        toggle("addNumbers")
        typeYourWord("zed")
        // Two words by default: the typed one plus one random word, so two capitals.
        wait("Usernames do not have two words") { usernames.allSatisfy { capitals(in: $0) == 2 } }
    }

    @MainActor
    func testYourWordIsShortenedByTheLengthLimit() {
        typeYourWord("averylongusername")
        toggle("limitLength")
        step("maxLength", up: false, times: 9)
        wait("Usernames are longer than 6") { usernames.allSatisfy { $0.count <= 6 } }
    }
    #endif

    // MARK: - Keeping a word

    @MainActor
    func testKeepingAWordHoldsItWhileTheRestAreRerolled() {
        let kept = keepWord(at: 0)
        XCTAssertFalse(kept.isEmpty)
        XCTAssertTrue(element("keptWord").waitForExistence(timeout: 5), "No Keeping row appeared")
        wait("Not every username has the kept word first") { usernames.allSatisfy { $0.lowercased().hasPrefix(kept) } }
        generate()
        wait("Rerolling dropped the kept word") { usernames.allSatisfy { $0.lowercased().hasPrefix(kept) } }
        // The other word still changes between rerolls.
        let before = usernames
        generate()
        wait("The other words did not change") { usernames != before }
    }

    @MainActor
    func testClearingTheKeptWordFreesIt() {
        let kept = keepWord(at: 0)
        wait("Not every username has the kept word") { usernames.allSatisfy { $0.lowercased().hasPrefix(kept) } }
        press(element("clearKept"))
        wait("The Keeping row is still there") { !element("keptWord").exists }
        // A common word could start a result by chance, but not all five of several batches.
        var freed = false
        for _ in 0..<5 where !freed {
            generate()
            freed = usernames.contains { !$0.lowercased().hasPrefix(kept) }
        }
        XCTAssertTrue(freed, "Every username still starts with \(kept)")
    }

    @MainActor
    func testGoingToOneWordClearsTheKeptWord() {
        keepWord(at: 0)
        XCTAssertTrue(element("keptWord").waitForExistence(timeout: 5))
        step("wordCount", up: false)
        wait("The Keeping row stayed after dropping to one word") { !element("keptWord").exists }
    }

    @MainActor
    func testOneWordHasNothingToKeep() {
        step("wordCount", up: false)
        wait("Usernames did not drop to one word") { usernames.allSatisfy { capitals(in: $0) == 1 } }
        scrollToTop()
        openContextMenu(on: rows.firstMatch)
        XCTAssertTrue(keepChoices().isEmpty, "A single word should offer nothing to keep")
    }

    #if !os(visionOS)
    /// Regression: keeping a word used to replace the word typed into "Your word".
    @MainActor
    func testKeepingAWordDoesNotDropYourOwnWord() {
        toggle("addNumbers")
        typeYourWord("zed")
        wait("Not every username starts with the word") { usernames.allSatisfy { $0.hasPrefix("Zed") } }
        // The second word of a result is the random one, which goes to the end when kept.
        let kept = keepWord(at: nil)
        XCTAssertNotEqual(kept, "zed")
        wait("Your word or the kept word went missing") { usernames.allSatisfy { $0.lowercased() == "zed" + kept } }
        generate()
        wait("Rerolling lost one of the words") { usernames.allSatisfy { $0.lowercased() == "zed" + kept } }
    }
    #endif

    // MARK: - Made-up words

    @MainActor
    func testMadeUpWordsDisableThemesAndPatterns() {
        // Read the strength meter first: it is under the results, and scrolling to the pattern can hide it.
        reveal(element("strength"))
        let strength = text("strength")
        reveal(element("themeMenu"))
        XCTAssertTrue(element("themeMenu").isEnabled)
        reveal(element("pattern"))

        pickFromPicker("madeUp", "Made-up")

        reveal(element("themeMenu"))
        wait("The theme menu is still enabled") { !element("themeMenu").isEnabled }
        wait("The pattern picker is still there") { !element("pattern").exists && element("patternFixed").exists }
        reveal(element("strength"))
        wait("The strength meter did not change") { text("strength") != strength }
        // Reading the usernames scrolls back up, since rows off screen don't exist.
        XCTAssertEqual(usernames.count, 5)
    }

    @MainActor
    func testSwitchingBackToRealWordsReturnsTheControls() {
        pickFromPicker("madeUp", "Made-up")
        reveal(element("themeMenu"))
        wait("The theme menu is still enabled") { !element("themeMenu").isEnabled }
        pickFromPicker("madeUp", "Real words")
        reveal(element("themeMenu"))
        wait("The theme menu did not come back") { element("themeMenu").isEnabled }
        reveal(element("pattern"))
    }

    // MARK: - Spelling

    @MainActor
    func testLeetspeakLeavesNoSubstitutedVowels() {
        openMenu("twistMenu")
        press(menuChoice("Leetspeak (l33t)"))
        #if os(macOS)
        // The menu closes after each choice on a Mac.
        openMenu("twistMenu")
        #endif
        press(menuChoice("Plain"))
        #if !os(macOS)
        // The menu stays open on iOS and visionOS so several choices can be made. Tap outside to close it.
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.12)).tap()
        #endif
        wait("Usernames still have a, e, i or o") {
            usernames.allSatisfy { name in !name.lowercased().contains { "aeio".contains($0) } }
        }
        generate()
        wait("New usernames have a, e, i or o") {
            usernames.allSatisfy { name in !name.lowercased().contains { "aeio".contains($0) } }
        }
    }

    // MARK: - Avoid lookalikes, Surprise Me and Reset

    @MainActor
    func testAvoidLookalikesLeavesOutConfusingCharacters() {
        toggle("avoidLookalikes")
        let isClear = { (names: [String]) in names.allSatisfy { name in !name.contains { "0O1lI".contains($0) } } }
        wait("Usernames still have lookalikes") { isClear(usernames) }
        generate()
        wait("New usernames have lookalikes") { isClear(usernames) }
    }

    @MainActor
    func testResetPutsTheOptionsBack() {
        let original = text("strength")
        step("wordCount", up: true)
        wait("Usernames did not get a third word") { usernames.allSatisfy { capitals(in: $0) == 3 } }

        let reset = app.buttons["resetOptions"]
        reveal(reset)
        press(reset)
        let confirm = app.buttons.matching(NSPredicate(format: "label == %@", "Reset")).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "No confirmation appeared")
        press(confirm)

        wait("The word count was not reset") { usernames.allSatisfy { capitals(in: $0) == 2 } }
        XCTAssertEqual(text("strength"), original)
        reveal(reset)
        XCTAssertFalse(reset.isEnabled, "There is nothing left to reset")
    }

    @MainActor
    func testSurpriseMeChangesTheOptions() {
        let before = usernames
        press(app.buttons["surpriseMe"])
        wait("Usernames did not change") { usernames != before }
        XCTAssertEqual(rows.count, 5)
        let reset = app.buttons["resetOptions"]
        reveal(reset)
        XCTAssertTrue(reset.isEnabled, "The options did not change")
    }

    // MARK: - Keyboard section

    @MainActor
    func testKeyboardSectionIsOnlyOnIPhoneAndIPad() {
        let instructions = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Username Keyboard")).firstMatch
        #if os(iOS)
        reveal(instructions)
        XCTAssertTrue(instructions.exists)
        #else
        // Scroll to the very bottom first, since rows off screen don't exist yet.
        for _ in 0..<10 {
            #if os(macOS)
            app.scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: -600)
            #else
            form.swipeUp()
            #endif
        }
        XCTAssertFalse(instructions.exists, "The keyboard is only built for iPhone and iPad")
        #endif
    }
}
