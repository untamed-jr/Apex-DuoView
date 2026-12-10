import LiveTiming
import SwiftUI

/// B8-DIR Auto director: the offer, at the top of the multiview (open or closed) while one stands:
/// its line ("Battle for P4: NOR and PIA, 0.6 s. Show onboards?"), which is the button that puts
/// both onboards in the multiview, and ✕, which rests that pair for 5 minutes. Its `.task` keeps
/// the controller watching while the multiview shows. Kept apart from `DirectorController`, which
/// has no SwiftUI.
struct DirectorChip: View {
    let director: DirectorController
    /// Room above it in the multiview's top stack.
    let topInset: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            // Always there, so the `.task` runs while the multiview shows, offer or not.
            Color.clear.frame(height: 0).accessibilityHidden(true)
            if let line = director.line {
                HStack(spacing: 0) {
                    Button {
                        director.accept()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "flag.2.crossed.fill")
                                .foregroundStyle(Theme.accent)
                                .accessibilityHidden(true)
                            Text(line)
                                .font(.footnote.bold())
                                .fontWidth(.condensed)
                                .foregroundStyle(Theme.textPrimary)
                                .lineLimit(2)
                                .minimumScaleFactor(0.85)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(.leading, 16)
                        .padding(.vertical, 6)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(line)
                    .accessibilityHint(DirectorText.hint)
                    Button {
                        director.dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.footnote.bold())
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(DirectorText.dismiss)
                }
                .padding(.trailing, 4)
                .videoGlass(in: Capsule())
                .padding(.horizontal, 16)
                .padding(.top, topInset)
                .transition(.opacity)
            }
        }
        .animation(director.seekCleared ? nil : .snappy, value: director.line == nil)
        .task { await director.watchPicture() }
    }
}
