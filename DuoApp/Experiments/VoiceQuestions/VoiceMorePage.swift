import LiveTiming
import Multiview
import SwiftUI

/// Settings › Experiments › "Voice questions" › More: "Type a question" (the simulator, or a quiet
/// test): typed text goes through the same parser and answers as a spoken question, at picture
/// time now. The answer shows here (the player's card is not on screen in Settings). Nothing
/// while the switch is off.
struct VoiceMorePage: View {
    let voice: VoiceController

    @State private var text = ""

    var body: some View {
        let on = voice.gate.isOn(.voiceQuestions)
        List {
            Section {
                TextField(VoiceText.typeAQuestion, text: $text)
                    .submitLabel(.send)
                    .autocorrectionDisabled()
                    .onSubmit {
                        voice.ask(typed: text)
                    }
                    .disabled(!on)
                if let answer = voice.answer {
                    VStack(alignment: .leading, spacing: 4) {
                        if !voice.heard.isEmpty {
                            Text(verbatim: "\u{201C}\(voice.heard)\u{201D}")
                                .font(.footnote)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Text(answer)
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
            } header: {
                Text(VoiceText.typeAQuestion)
            }
            .listRowBackground(Theme.surface)
        }
        .scrollContentBackground(.hidden)
        .themedBackground()
        .navigationTitle(ExperimentText.title(.voiceQuestions))
        .navigationBarTitleDisplayMode(.inline)
        // The question and its answer go with the page.
        .onDisappear { voice.clear() }
    }
}

extension VoiceController {
    /// Made in `AppModel`: "Voice questions" in Settings › Experiments. Turning it on asks for
    /// on-device English, the microphone and speech recognition (`turnOn`); its More page is
    /// "Type a question".
    static func registered(gate: ExperimentGate, timing: TimingController, calendar: CalendarService,
                           radio: RadioController) -> VoiceController {
        let voice = VoiceController(gate: gate, timing: timing, calendar: calendar, radio: radio)
        gate.register(.voiceQuestions, turnOn: { [weak voice] in
            await voice?.turnOn()
        }, more: { [weak voice] in
            guard let voice else { return AnyView(EmptyView()) }
            return AnyView(VoiceMorePage(voice: voice))
        })
        return voice
    }
}
