import AVFAudio
import Observation
import os

/// Plays the game's music and effects (docs/SOUND-PLAN.md §4).
///
/// - **A good citizen.** The session is `.ambient`: the silent switch mutes
///   it and it never stops another app's audio. While something else is
///   playing, the music stays off and only the effects play.
/// - **Music** streams from disk (decoded, the loops would hold about 100 MB) and
///   crossfades when the scene changes. The band's tracks are started at
///   the bar the band has reached, so the board picks up where the clearing is.
/// - **Effects** are decoded up front, so they start with their haptic.
///
/// Every callback AVFAudio makes off the main thread is an explicit
/// `@Sendable` closure that hops back: one that inherited this class's main
/// actor would trap when it ran.
@MainActor
@Observable
final class SoundPlayer {
    static let shared = SoundPlayer()

    /// Device settings, like the reminder: in UserDefaults, never synced.
    var musicOn: Bool {
        didSet {
            UserDefaults.standard.set(musicOn, forKey: Self.musicKey)
            applyMusic()
        }
    }
    var effectsOn: Bool {
        didSet { UserDefaults.standard.set(effectsOn, forKey: Self.effectsKey) }
    }
    /// What should be sounding, whether or not it can be right now.
    private(set) var scene: MusicScene?
    /// Another app's audio is playing, so the music keeps quiet.
    private(set) var yielding = false
    private(set) var isRunning = false

    private static let musicKey = "sound.music"
    private static let effectsKey = "sound.effects"
    private static let crossfade = 1.5
    private static let step = 0.03
    private static let log = Logger(subsystem: "app.silbak.Silbak", category: "sound")

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private let musicMixer = AVAudioMixerNode()
    @ObservationIgnored private var voices: [MusicTrack: MusicVoice] = [:]
    private var effects: [SoundEffect: AVAudioPCMBuffer] = [:]
    /// Players taken in turn. A six-count overlaps six ringing notes.
    @ObservationIgnored private var effectNodes: [AVAudioPlayerNode] = []
    @ObservationIgnored private var nextEffectNode = 0
    @ObservationIgnored private var isSetUp = false
    @ObservationIgnored private var isActive = false
    /// The host time, in seconds, at which the band played its first beat.
    @ObservationIgnored private var bandStart: Double?
    @ObservationIgnored private var fader: Task<Void, Never>?
    @ObservationIgnored private var dip: Float = 1
    @ObservationIgnored private var dipEnd: Task<Void, Never>?

    private init() {
        UserDefaults.standard.register(defaults: [Self.musicKey: true, Self.effectsKey: true])
        musicOn = UserDefaults.standard.bool(forKey: Self.musicKey)
        effectsOn = UserDefaults.standard.bool(forKey: Self.effectsKey)
    }

    // MARK: What the app calls

    /// The app came to the front.
    func activate() {
        guard !isActive else { return }
        isActive = true
        setUp()
        restart()
    }

    /// The app left the screen: iOS is about to suspend it, so stop cleanly.
    func deactivate() {
        guard isActive else { return }
        isActive = false
        silence()
        engine.stop()
        isRunning = false
    }

    func play(_ scene: MusicScene?) {
        guard scene != self.scene else { return }
        self.scene = scene
        applyMusic()
    }

    func play(_ effect: SoundEffect) {
        guard effectsOn, isActive, engine.isRunning, let buffer = effects[effect] else { return }
        let node = effectNodes[nextEffectNode]
        nextEffectNode = (nextEffectNode + 1) % effectNodes.count
        node.scheduleBuffer(buffer, at: nil, options: .interrupts)
        node.play()
        Self.log.info("Effect \(effect.rawValue, privacy: .public)")
    }

    func play(_ effect: SoundEffect, after delay: Duration) {
        guard delay > .zero else { return play(effect) }
        Task {
            try? await Task.sleep(for: delay)
            play(effect)
        }
    }

    /// A finished game: the music steps out for the phrase, then returns.
    func playEnding(_ effect: SoundEffect, after delay: Duration = .zero) {
        play(effect, after: delay)
        if effectsOn { dipMusic(to: 0, for: delay + effect.phrase) }
    }

    /// Lowers the music for a moment, under the count.
    func dipMusic(to level: Float, for time: Duration) {
        dip = level
        dipEnd?.cancel()
        dipEnd = Task {
            try? await Task.sleep(for: time)
            guard !Task.isCancelled else { return }
            dip = 1
            startFader()
        }
        startFader()
    }

    // MARK: Setting up

    private func setUp() {
        guard !isSetUp else { return }
        isSetUp = true
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient)
        } catch {
            Self.log.error("Audio session: \(error.localizedDescription, privacy: .public)")
        }
        engine.attach(musicMixer)
        engine.connect(musicMixer, to: engine.mainMixerNode, format: nil)
        for track in MusicTrack.allCases {
            guard let voice = MusicVoice(track) else {
                Self.log.error("Missing music \(track.rawValue, privacy: .public)")
                continue
            }
            engine.attach(voice.node)
            engine.connect(voice.node, to: musicMixer, format: voice.format)
            voices[track] = voice
        }
        for effect in SoundEffect.allCases {
            guard let buffer = Self.decode(effect.rawValue) else {
                Self.log.error("Missing effect \(effect.rawValue, privacy: .public)")
                continue
            }
            effects[effect] = buffer
        }
        if let format = effects.values.first?.format {
            for _ in 0..<8 {
                let node = AVAudioPlayerNode()
                engine.attach(node)
                engine.connect(node, to: engine.mainMixerNode, format: format)
                effectNodes.append(node)
            }
        }
        observe()
        #if DEBUG
        installMeter()
        #endif
    }

    private static func decode(_ name: String) -> AVAudioPCMBuffer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "caf"),
              let file = try? AVAudioFile(forReading: url),
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil
        else { return nil }
        return buffer
    }

    /// Calls, headphones and other apps' audio. The first two stop the
    /// engine, so everything starts again from the top.
    private func observe() {
        let center = NotificationCenter.default
        center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { @Sendable note in
            let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            let began = raw == AVAudioSession.InterruptionType.began.rawValue
            MainActor.assumeIsolated {
                if began { SoundPlayer.shared.silence() } else { SoundPlayer.shared.restart() }
            }
        }
        center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { @Sendable _ in
            MainActor.assumeIsolated { SoundPlayer.shared.restart() }
        }
        center.addObserver(forName: AVAudioSession.silenceSecondaryAudioHintNotification, object: nil, queue: .main) { @Sendable _ in
            MainActor.assumeIsolated { SoundPlayer.shared.applyMusic() }
        }
    }

    private func restart() {
        guard isActive else { return }
        silence()
        isRunning = false
        engine.prepare()
        do {
            try engine.start()
        } catch {
            Self.log.error("Engine didn't start: \(error.localizedDescription, privacy: .public)")
            return
        }
        isRunning = true
        applyMusic()
    }

    /// Every player stopped at once, with nothing left half faded.
    private func silence() {
        fader?.cancel()
        fader = nil
        dipEnd?.cancel()
        dip = 1
        musicMixer.outputVolume = 1
        voices.values.forEach { $0.stop() }
        effectNodes.forEach { $0.stop() }
        bandStart = nil
    }

    // MARK: Music

    /// Points every loop at the volume the scene wants, starting the ones
    /// that need it. Called whenever anything it depends on changes.
    private func applyMusic() {
        yielding = AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint
        guard isActive, engine.isRunning else { return }
        let wanted = musicOn && !yielding ? scene?.tracks ?? [] : []
        // A moment ahead, so tracks starting together start on one sample.
        let start = AVAudioTime.seconds(forHostTime: mach_absolute_time()) + 0.1
        if !voices.contains(where: { $0.key.isBand && $0.value.isPlaying }) { bandStart = nil }
        for (track, voice) in voices {
            voice.target = wanted.contains(track) ? 1 : 0
            guard voice.target > 0, !voice.isPlaying else { continue }
            var elapsed = 0.0
            if track.isBand {
                bandStart = bandStart ?? start
                elapsed = start - (bandStart ?? start)
            }
            voice.start(at: start, elapsed: elapsed)
        }
        startFader()
        Self.log.info("Music \(wanted.map(\.rawValue).sorted().joined(separator: "+"), privacy: .public), yielding \(self.yielding, privacy: .public)")
    }

    /// Moves every volume toward its target until all have arrived.
    private func startFader() {
        guard fader == nil else { return }
        fader = Task {
            while !Task.isCancelled {
                var moving = false
                for voice in voices.values where voice.isPlaying {
                    voice.volume = Self.toward(voice.target, from: voice.volume, by: Float(Self.step / Self.crossfade), &moving)
                    if voice.volume == 0, voice.target == 0 { voice.stop() }
                }
                // Out quickly, back at the crossfade's pace.
                let pace = dip < musicMixer.outputVolume ? 0.15 : Self.crossfade
                musicMixer.outputVolume = Self.toward(dip, from: musicMixer.outputVolume, by: Float(Self.step / pace), &moving)
                guard moving else { break }
                try? await Task.sleep(for: .seconds(Self.step))
            }
            if !Task.isCancelled { fader = nil }
        }
    }

    private static func toward(_ target: Float, from value: Float, by step: Float, _ moving: inout Bool) -> Float {
        if abs(target - value) <= step { return target }
        moving = true
        return value + (target > value ? step : -step)
    }

    // MARK: Debug

    #if DEBUG
    /// The output's peak over the last moment, in dBFS, for the Sounds sheet.
    private(set) var level: Float = -120

    func seconds(_ effect: SoundEffect) -> Double? {
        effects[effect].map { Double($0.frameLength) / $0.format.sampleRate }
    }

    /// `-SilbakLogSound` also writes the level to the log, so a run can be
    /// checked without ears.
    private func installMeter() {
        let logs = ProcessInfo.processInfo.arguments.contains("-SilbakLogSound")
        engine.mainMixerNode.installTap(onBus: 0, bufferSize: 9600, format: nil) { @Sendable buffer, _ in
            var peak: Float = 0
            if let data = buffer.floatChannelData {
                for c in 0..<Int(buffer.format.channelCount) {
                    for i in 0..<Int(buffer.frameLength) { peak = max(peak, abs(data[c][i])) }
                }
            }
            let db = 20 * log10(max(peak, 1e-6))
            Task { @MainActor in
                SoundPlayer.shared.level = db
                if logs { SoundPlayer.log.info("Level \(Int(db), privacy: .public) dB") }
            }
        }
    }
    #endif
}

/// One looping file, streamed. Two readers of it take turns in the player's
/// queue, so the next pass is always waiting and the join is gapless.
@MainActor
private final class MusicVoice {
    let node = AVAudioPlayerNode()
    let format: AVAudioFormat
    var target: Float = 0
    var volume: Float = 0 { didSet { node.volume = volume } }
    private(set) var isPlaying = false
    private let readers: [AVAudioFile]
    private var nextReader = 0
    /// Bumped by every start and stop. Stopping a player also fires its
    /// pending callbacks, and those must not queue another pass.
    private var run = 0

    init?(_ track: MusicTrack) {
        guard let url = Bundle.main.url(forResource: track.rawValue, withExtension: "caf"),
              let a = try? AVAudioFile(forReading: url), let b = try? AVAudioFile(forReading: url)
        else { return nil }
        readers = [a, b]
        format = a.processingFormat
    }

    /// Starts at a host time, `elapsed` seconds into the endless loop.
    func start(at time: Double, elapsed: Double) {
        stop()
        isPlaying = true
        volume = 0
        let length = readers[0].length
        let from = AVAudioFramePosition((elapsed * format.sampleRate).rounded()) % length
        queue(from: from)
        queue(from: 0)
        node.play(at: AVAudioTime(hostTime: AVAudioTime.hostTime(forSeconds: time)))
    }

    func stop() {
        run += 1
        isPlaying = false
        volume = 0
        nextReader = 0
        node.stop()
    }

    private func queue(from frame: AVAudioFramePosition) {
        let file = readers[nextReader]
        nextReader = 1 - nextReader
        let run = run
        node.scheduleSegment(file, startingFrame: frame, frameCount: AVAudioFrameCount(file.length - frame),
                             at: nil, completionCallbackType: .dataConsumed) { @Sendable [weak self] _ in
            Task { @MainActor in
                guard let self, self.run == run else { return }
                self.queue(from: 0)
            }
        }
    }
}
