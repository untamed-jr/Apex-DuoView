import LiveTiming
import SwiftUI

/// E27 Voice questions' card at the top of the player: the words heard, in quotes, as they come
/// ("Listening…" before any, only while the microphone runs: `heardLine`), then the answer under
/// them for `VoiceQuestion.answerSeconds`; with nothing heard, the answer alone (the help line)
/// (`VoiceController` clears it then, or sooner on a seek). Glass, and touches pass through it.
struct AnswerCard: View {
    let voice: VoiceController
    /// Room above it in the player's top stack.
    var topInset: CGFloat = 64

    var body: some View {
        let line = voice.heardLine
        let answer = voice.answer
        if line != nil || answer != nil {
            VStack(alignment: .leading, spacing: 4) {
                if let line {
                    Text(verbatim: line)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                }
                if let answer {
                    Text(answer)
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: 420, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .videoGlass(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .padding(.horizontal, 16)
            .padding(.top, topInset)
            .allowsHitTesting(false)
            .accessibilityElement(children: .combine)
            .transition(.opacity)
        }
    }
}
