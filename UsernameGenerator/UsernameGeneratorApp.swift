//
//  UsernameGeneratorApp.swift
//  UsernameGenerator
//
//  Created by Cole Braswell on 10/30/26.
//

import SwiftUI

@main
struct UsernameGeneratorApp: App {
    static let mainWindowID = "main"

    #if os(macOS)
    @AppStorage(SharedSettings.showInMenuBarKey, store: SharedSettings.defaults) private var showInMenuBar = true
    #endif

    var body: some Scene {
        WindowGroup(id: Self.mainWindowID) {
            ContentView()
                .requestsAgeSignal()
        }
        #if os(macOS)
        .windowResizability(.contentSize)
        #elseif os(visionOS)
        .defaultSize(width: 560, height: 820)
        #endif

        #if os(macOS)
        MenuBarExtra("Username Generator", systemImage: "person.crop.circle.badge.plus", isInserted: $showInMenuBar) {
            MenuBarView()
        }
        .menuBarExtraStyle(.window)
        #endif
    }
}
