//
//  AgeSignalTests.swift
//  UsernameGeneratorTests
//

#if canImport(DeclaredAgeRange)
import DeclaredAgeRange
#endif
import Foundation
import Testing

@testable import UsernameGenerator

@Suite("Age signal")
struct AgeSignalTests {
    private let calendar = Calendar(identifier: .gregorian)
    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    @Test func neverAsksWhereNoLawApplies() {
        #expect(!AgeSignal.shouldAsk(lawApplies: false, lastAsked: nil, now: date(2027, 1, 2), calendar: calendar))
        #expect(
            !AgeSignal.shouldAsk(
                lawApplies: false, lastAsked: date(2020, 1, 1), now: date(2027, 1, 2), calendar: calendar))
    }

    @Test func asksTheFirstTimeALawApplies() {
        #expect(AgeSignal.shouldAsk(lawApplies: true, lastAsked: nil, now: date(2027, 1, 2), calendar: calendar))
    }

    @Test func asksAtMostOnceInTwelveMonths() {
        let asked = date(2027, 1, 2)
        #expect(!AgeSignal.shouldAsk(lawApplies: true, lastAsked: asked, now: asked, calendar: calendar))
        #expect(!AgeSignal.shouldAsk(lawApplies: true, lastAsked: asked, now: date(2028, 1, 1), calendar: calendar))
        #expect(AgeSignal.shouldAsk(lawApplies: true, lastAsked: asked, now: date(2028, 1, 2), calendar: calendar))
    }

    @Test func aDateInTheFutureCountsAsNeverAsked() {
        #expect(
            AgeSignal.shouldAsk(
                lawApplies: true, lastAsked: date(2030, 1, 1), now: date(2027, 1, 2), calendar: calendar))
    }

    @MainActor @Test func onlyOneWindowAsksAtATime() {
        let claim = AgeSignal.Claim()
        #expect(claim.take())  // the first window asks
        #expect(!claim.take())  // a second window opening meanwhile stops
        claim.release()
        #expect(claim.take())  // once the first has finished, the claim is free again
    }

    @Test func savesOnlyTheDate() throws {
        let defaults = try #require(UserDefaults(suiteName: "AgeSignalTests"))
        defer { defaults.removePersistentDomain(forName: "AgeSignalTests") }
        #expect(AgeSignal.lastAsked(in: defaults) == nil)
        AgeSignal.recordAsked(at: date(2027, 1, 2), in: defaults)
        #expect(AgeSignal.lastAsked(in: defaults) == date(2027, 1, 2))
        #expect(defaults.dictionaryRepresentation().keys.filter { $0.hasPrefix("ageSignal") } == [AgeSignal.storageKey])
    }

    @MainActor @Test func aFailedRequestSavesNothing() async throws {
        let suite = "AgeSignalTests.failedRequest"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }

        await AgeSignal.ask(savingIn: defaults) { throw CocoaError(.featureUnsupported) }
        #expect(AgeSignal.lastAsked(in: defaults) == nil)  // so the next launch asks again

        await AgeSignal.ask(savingIn: defaults) {}
        let asked = try #require(AgeSignal.lastAsked(in: defaults))

        // A later failure leaves the earlier date alone.
        await AgeSignal.ask(savingIn: defaults) { throw CocoaError(.featureUnsupported) }
        #expect(AgeSignal.lastAsked(in: defaults) == asked)
    }

    #if canImport(DeclaredAgeRange)
    /// Turning down Apple's setup arrives as an error, but the person was asked.
    @MainActor @Test func decliningAppleSetupCountsAsAsked() async throws {
        let suite = "AgeSignalTests.declinedSetup"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        await AgeSignal.ask(savingIn: defaults) { throw AgeRangeService.Error.declinedOnboarding }
        #expect(AgeSignal.lastAsked(in: defaults) != nil)
    }
    #endif
}
