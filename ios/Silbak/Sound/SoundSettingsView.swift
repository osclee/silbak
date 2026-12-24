import SwiftUI

/// The gear sheet's Sound section: music and effects, each on by default.
struct SoundSettingsView: View {
    @Bindable private var sound = SoundPlayer.shared

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space3) {
            toggle("Music", isOn: $sound.musicOn)
            toggle("Sound effects", isOn: $sound.effectsOn)
            Text("The silent switch mutes both. If you're already listening to something, Silbak leaves its music off.")
                .font(.silbak(.body, 14))
                .foregroundStyle(Theme.mist)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func toggle(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title)
                .font(.silbak(.bodyMedium, 16))
                .foregroundStyle(Theme.paper)
        }
        .tint(Theme.moss)
    }
}
