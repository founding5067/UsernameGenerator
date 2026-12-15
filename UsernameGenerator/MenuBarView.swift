//
//  MenuBarView.swift
//  UsernameGenerator
//
//  The Mac menu bar extra: five usernames from your saved options, click one to copy it.
//  Like the app, nothing generated is stored.
//

#if os(macOS)
import AppKit
import SwiftUI

struct MenuBarView: View {
    @Environment(\.openWindow) private var openWindow
    @State private var usernames: [String] = []
    @State private var copied: String?

    private static let batchSize = 5
    private let generator = UsernameGenerator()

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Click a username to copy it")
                .font(.caption)
                .foregroundStyle(.secondary)

            ForEach(usernames, id: \.self) { name in
                Button {
                    copy(name)
                } label: {
                    HStack {
                        Text(name)
                            .font(.system(.body, design: .monospaced, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        Spacer()
                        Image(systemName: copied == name ? "checkmark.circle.fill" : "doc.on.doc")
                            .foregroundStyle(copied == name ? Color.green : Color.secondary)
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(name)
                .accessibilityValue(copied == name ? "Copied" : "")
                .accessibilityHint("\(Pronounceability.rate(name).label). Copies to the clipboard.")
            }

            Divider()

            HStack {
                Button("Generate", systemImage: "arrow.clockwise", action: generate)
                    .keyboardShortcut("r")
                Spacer()
                Button("Options…") {
                    openWindow(id: UsernameGeneratorApp.mainWindowID)
                    NSApp.activate()
                }
                Button("Quit", systemImage: "power") { NSApp.terminate(nil) }
                    .labelStyle(.iconOnly)
                    .help("Quit Username Generator")
            }
        }
        .padding(12)
        .frame(width: 300)
        .onAppear(perform: generate)
    }

    private func generate() {
        // Read fresh each time, so changes made in the main window show up here.
        let options = SharedSettings.loadOptions().applyingScreenRules(kept: nil)
        usernames = generator.generateBatch(options: options, count: Self.batchSize)
        copied = nil
    }

    private func copy(_ name: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(name, forType: .string)
        withAnimation { copied = name }
    }
}
#endif
