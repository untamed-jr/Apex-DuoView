import LiveTiming
import SwiftUI

/// E27 Voice questions' "Ask" in the players' top bars, while the switch is on: a 44 pt
/// microphone, held to ask. "Listening…" while the microphone runs. Pressed starts listening in
/// `host`; let go (or the press cancelled, or the button going) ends it. The controls stay up
/// while it is held. VoiceOver's activate starts, then ends, listening. Listening ends as the app
/// leaves the screen (locked, home, the app switcher).
struct AskButton: View {
    let voice: VoiceController
    let host: any PlaybackHost
    /// The closed phone's narrow bar: the microphone alone.
    var iconOnly = false
    let onInteraction: @MainActor () -> Void

    /// True while the finger is down; reset by iOS on a cancelled press too.
    @GestureState private var pressing = false
    /// The app leaving the screen ends listening at once (VoiceOver's activate has no hold that
    /// iOS would cancel).
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let listening = voice.listening
        label(listening: listening)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).updating($pressing) { _, state, _ in
                state = true
            })
            .onChange(of: pressing) { _, down in
                if down {
                    onInteraction()
                    voice.begin(host: host)
                } else {
                    Task { await voice.end() }
                }
            }
            .onDisappear {
                if voice.listening { Task { await voice.end() } }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase != .active, voice.listening { Task { await voice.end() } }
            }
            // The controls hide 4 s after the last touch: held, they stay up.
            .task(id: listening) {
                while listening, !Task.isCancelled {
                    onInteraction()
                    try? await Task.sleep(for: .seconds(1))
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(listening ? VoiceText.listening : VoiceText.ask)
            .accessibilityHint(VoiceText.holdToAsk)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                if voice.listening {
                    Task { await voice.end() }
                } else {
                    voice.begin(host: host)
                }
            }
    }

    @ViewBuilder
    private func label(listening: Bool) -> some View {
        let icon = listening ? "mic.fill" : "mic"
        let tint: Color = listening ? Theme.accent : .white
        if iconOnly {
            Image(systemName: icon)
                .font(.footnote.bold())
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .videoGlass(in: Circle())
                .frame(width: 44, height: 44)
        } else {
            Label(listening ? VoiceText.listening : VoiceText.ask, systemImage: icon)
                .font(.footnote.bold())
                .fontWidth(.condensed)
                .foregroundStyle(tint)
                .lineLimit(1)
                .padding(.horizontal, 12)
                .frame(minHeight: 32)
                .videoGlass(in: Capsule())
                .frame(minHeight: 44)
                .fixedSize()
        }
    }
}
