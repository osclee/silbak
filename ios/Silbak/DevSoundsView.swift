#if DEBUG
import SwiftUI

/// Debug only: every loop and effect the app ships, with the output level.
/// Opening it stops the game's own music. An effect whose file is missing
/// shows MISSING. The only place to hear them all; the songs themselves are
/// in `audio/songs` (docs/SOUND-PLAN.md).
struct DevSoundsView: View {
    private let sound = SoundPlayer.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.space4) {
                Text("Engine \(sound.isRunning ? "running" : "stopped") · \(Int(sound.level)) dB\(sound.yielding ? " · another app is playing, music held" : "")\(sound.musicOn ? "" : " · music off")\(sound.effectsOn ? "" : " · effects off")")
                    .font(.silbak(.mono, 12, relativeTo: .caption))
                section("Music")
                ForEach(MusicScene.allCases, id: \.self) { scene in
                    row(String(describing: scene), detail: scene.tracks.map(\.rawValue).sorted().joined(separator: " + "),
                        on: sound.scene == scene) { sound.play(sound.scene == scene ? nil : scene) }
                }
                section("Effects")
                ForEach(SoundEffect.allCases, id: \.self) { effect in
                    row(effect.rawValue, detail: sound.seconds(effect).map { String(format: "%.2f s", $0) } ?? "MISSING") {
                        if effect.phrase > .zero { sound.playEnding(effect) } else { sound.play(effect) }
                    }
                }
            }
            .foregroundStyle(Theme.forest)
            .padding(Theme.space4)
        }
        .background(Theme.paper)
        .navigationTitle("Sounds")
    }

    private func section(_ title: String) -> some View {
        Text(title).font(.silbak(.display, 20, relativeTo: .title3))
    }

    private func row(_ title: String, detail: String, on: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: on ? "stop.fill" : "play.fill")
                Text(title).font(.silbak(.bodyMedium, 16))
                Spacer()
                Text(detail).font(.silbak(.mono, 11, relativeTo: .caption))
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
#endif
