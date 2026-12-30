//
//  AgeSignal.swift
//  UsernameGenerator
//

#if canImport(DeclaredAgeRange)
import DeclaredAgeRange
#endif
import Foundation
import SwiftUI

// MARK: - When to ask

/// The app store age laws (California's from 2027-01-01, and Texas, Utah, Louisiana and Alabama) ask every app to request
/// an age signal from the operating system when it is launched. UsernameGenerator is a username maker with nothing age restricted in it,
/// so it asks and then ignores the answer: nobody is blocked, the reply is never read, and no age is kept anywhere.
///
/// Apple says whether a law covers the person (`requiredRegulatoryFeatures`), so no list of states is kept, and nobody
/// else ever sees Apple's sheet. Where a law applies it asks at most once in 12 months, because Utah (13-76-202(2)) and
/// Alabama (§9(b)) let an app ask again only once in each 12-month period. The only thing saved is the date it last asked,
/// and a request that fails saves nothing.
///
/// For California, Apple shares an age category by itself only for Apple Accounts created from 2027-01-01, on iOS, iPadOS
/// and macOS 27.3 or later (https://developer.apple.com/support/age-assurance/, read 2026-12-25).
enum AgeSignal {
    static let storageKey = "ageSignal.lastAsked"

    /// Whether to ask now: a law applies and the app has not asked in the last 12 calendar months.
    static func shouldAsk(lawApplies: Bool, lastAsked: Date?, now: Date, calendar: Calendar = .current) -> Bool {
        guard lawApplies else { return false }
        guard let lastAsked, let due = calendar.date(byAdding: .month, value: 12, to: lastAsked) else { return true }
        // A date in the future (the clock was changed) counts as never asked, so it can't put the next ask off for years.
        return now >= due || lastAsked > now
    }

    static func lastAsked(in defaults: UserDefaults) -> Date? {
        defaults.object(forKey: storageKey) as? Date
    }

    static func recordAsked(at date: Date, in defaults: UserDefaults) {
        defaults.set(date, forKey: storageKey)
    }

    /// Makes the request and saves the date only if the person answered it: shared, declined, or turned down Apple's own
    /// setup, which arrives as an error. Any other error (no network, say) got no answer, so nothing is saved and the
    /// next launch tries again.
    static func ask(savingIn defaults: UserDefaults, request: () async throws -> Void) async {
        do {
            try await request()
        } catch {
            guard isAnswer(error) else { return }
        }
        recordAsked(at: .now, in: defaults)
    }

    /// Whether an error is the person turning down Apple's age range setup. Without saving the date for it, they would
    /// be asked again at every launch.
    private static func isAnswer(_ error: any Error) -> Bool {
        #if canImport(DeclaredAgeRange)
        if case AgeRangeService.Error.declinedOnboarding = error { return true }
        #endif
        return false
    }

    // MARK: One window at a time

    /// Each window has its own `RootView`, so two windows opening together (a Mac restoring windows, an iPad scene)
    /// would both start asking before either had saved the date. The first to claim this asks; the others stop.
    /// It lives for the app's run only: the saved date is what keeps the next launch from asking again.
    final class Claim {
        static let shared = Claim()
        private var isAsking = false

        /// Takes the claim if nobody holds it, and says whether it was taken.
        func take() -> Bool {
            guard !isAsking else { return false }
            isAsking = true
            return true
        }

        func release() {
            isAsking = false
        }
    }
}

// MARK: - Asking

#if canImport(DeclaredAgeRange)
private struct AgeSignalRequest: ViewModifier {
    @Environment(\.requestAgeRange) private var requestAgeRange

    func body(content: Content) -> some View {
        // The UI tests never ask: Apple's sheet would cover the app and Apple's answer differs between machines.
        content.task {
            guard !ProcessInfo.processInfo.arguments.contains(SharedSettings.uiTestingArgument) else { return }
            await ask()
        }
    }

    private func ask() async {
        // Claimed before the first await, so a second window's task finds it taken and stops.
        guard AgeSignal.Claim.shared.take() else { return }
        defer { AgeSignal.Claim.shared.release() }
        let defaults = SharedSettings.defaults
        let lawApplies: Bool
        do {
            lawApplies = try await AgeRangeService.shared.requiredRegulatoryFeatures
                .contains(.declaredAgeRangeRequired)
        } catch {
            return  // offline, say: nothing depends on it, so try again at the next launch
        }
        guard AgeSignal.shouldAsk(lawApplies: lawApplies, lastAsked: AgeSignal.lastAsked(in: defaults), now: .now)
        else { return }
        // The reply (a range, or declined) is ignored on purpose: the app is the same for everyone.
        await AgeSignal.ask(savingIn: defaults) {
            _ = try await requestAgeRange(ageGates: 18)
        }
    }
}

extension View {
    /// Requests the age signal the app store age laws ask for, and ignores the answer (`AgeSignal`).
    func requestsAgeSignal() -> some View {
        modifier(AgeSignalRequest())
    }
}
#else
extension View {
    /// visionOS has no DeclaredAgeRange framework, so there is nothing to ask.
    func requestsAgeSignal() -> some View { self }
}
#endif
