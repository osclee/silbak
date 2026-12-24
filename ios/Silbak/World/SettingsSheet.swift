import SwiftUI
import SilbakGame

/// Behind the clearing's gear (WORLD-PLAN §8 #5): the reminder, sound and How to
/// play, which left the Stats screen when it became the tally tree's, and in
/// debug builds the Apes, Figures, Items and Sounds sheets, the first two of which used to be tabs.
struct SettingsSheet: View {
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    @State private var showHelp = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.space5) {
                HStack {
                    Text("Settings")
                        .font(.silbak(.display, 24, relativeTo: .title2))
                        .foregroundStyle(Theme.forest)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Theme.moss)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Close")
                }

                section("Reminder") {
                    ReminderSettingsView()
                }

                section("Sound") {
                    SoundSettingsView()
                }

                section("About") {
                    row("How to play", systemImage: "questionmark.circle") { showHelp = true }
                    Text("Each weekday has a par — the guesses a careful player needs. Results share as rows of 🍌 and 🪨: no names, nothing that spoils the day.")
                        .font(.silbak(.body, 14))
                        .foregroundStyle(Theme.mist)
                        .fixedSize(horizontal: false, vertical: true)
                }

                #if DEBUG
                section("Debug") {
                    row("Portrait matrix", systemImage: "square.grid.3x3") { openDebug(.apes) }
                    row("Figures", systemImage: "figure.walk") { openDebug(.figures) }
                    row("Items", systemImage: "shippingbox") { openDebug(.items) }
                    row("Sounds", systemImage: "speaker.wave.2") { openDebug(.sounds) }
                }
                #endif
            }
            .padding(Theme.space4)
        }
        .scrollIndicators(.hidden)
        .background(Theme.paper)
        .presentationDragIndicator(.visible)
        .sheet(isPresented: $showHelp) { HowToPlayView() }
    }

    private func openDebug(_ route: Route) {
        dismiss()
        navigator.open(route)
    }

    private func row(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Label(title, systemImage: systemImage)
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
            }
            .font(.silbak(.bodyMedium, 16))
            .foregroundStyle(Theme.paper)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            Text(title)
                .font(.silbak(.display, 20, relativeTo: .title3))
                .foregroundStyle(Theme.forest)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: Theme.space3, content: content)
                .padding(Theme.space4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .relief()
        }
    }
}
