import LiveTiming
import SwiftUI

/// What shows where a video's picture is left out on purpose (anti-spoiler: F1 TV's thumbnails
/// can show a winner or a podium): a calm dark gradient, a large symbol for the kind of video
/// (`UpNextText.plainKind`) and a small "Picture hidden · no spoilers". Up next's plain tiles,
/// its weekend card once the weekend has started, and a video page shown plainly use it; a
/// picture that is still loading, failed, or that F1 TV never gave keeps the plain grey block, so
/// the line never claims a picture was hidden when it wasn't.
///
/// Opaque (nothing shows through it, so Reduce Transparency has nothing to take away; with it on,
/// the gradient is a flat fill). The symbol and the line follow Dynamic Type: when both no longer
/// fit the block's height, the line goes first. It has no VoiceOver label of its own: a tile's
/// label says what the tile is, and Up next's heading says once that pictures are hidden
/// (`UpNextRow`); a page labels its block itself (`DetailView`).
struct HiddenPicture: View {
    let kind: PlainPictureKind

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack {
            background
            ViewThatFits(in: .vertical) {
                VStack(spacing: 8) {
                    symbol
                    caption
                }
                symbol
                Color.clear
            }
            .padding(8)
        }
    }

    @ViewBuilder
    private var background: some View {
        if reduceTransparency {
            Rectangle().fill(Theme.raised)
        } else {
            Rectangle().fill(
                .linearGradient(colors: [Theme.raised, Theme.surface],
                                startPoint: .topLeading, endPoint: .bottomTrailing))
        }
    }

    private var symbol: some View {
        Image(systemName: Self.symbol(kind))
            .font(.largeTitle)
            .fontWeight(.light)
            .foregroundStyle(Theme.textSecondary)
    }

    private var caption: some View {
        Label(UpNextText.pictureHidden, systemImage: "eye.slash")
            .font(.caption2)
            .fontWidth(.condensed)
            .foregroundStyle(Theme.textSecondary)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }

    /// Long-standing SF Symbols (the chequered flag is also Race Weekend's tab); never a trophy or a
    /// podium.
    static func symbol(_ kind: PlainPictureKind) -> String {
        switch kind {
        case .session: return "flag.checkered"
        case .talk: return "mic"
        case .video: return "video"
        case .weekend: return "calendar"
        }
    }
}
