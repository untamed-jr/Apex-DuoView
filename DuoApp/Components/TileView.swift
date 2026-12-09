import F1TV
import LiveTiming
import SwiftUI

enum TileStyle {
    case wide
    case poster
}

/// One tile: a 16:9 picture (or 2:3 poster), a title and a subtitle. A button that opens `route`,
/// or runs `action` (Up next's "Pick up where you left off"). Without a picture it shows a plain
/// block; with `hidden`, a picture left out on purpose (anti-spoiler), `HiddenPicture` for that
/// kind of video.
struct TileView: View {
    let title: String
    let subtitle: String
    let picturePath: String?
    /// The picture is left out on purpose: `HiddenPicture` for this kind of video, never F1 TV's.
    var hidden: PlainPictureKind?
    let style: TileStyle
    let route: Route?
    var action: (@MainActor () -> Void)?
    var progress: Double?
    var dimmed = false
    var live = false

    @Environment(\.horizontalSizeClass) private var sizeClass

    init(
        title: String, subtitle: String, picturePath: String?, style: TileStyle = .wide,
        route: Route, progress: Double? = nil, dimmed: Bool = false, live: Bool = false,
        hidden: PlainPictureKind? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.picturePath = picturePath
        self.hidden = hidden
        self.style = style
        self.route = route
        self.progress = progress
        self.dimmed = dimmed
        self.live = live
    }

    /// A tile that runs `action` when tapped, instead of opening a route.
    init(
        title: String, subtitle: String, picturePath: String?, style: TileStyle = .wide,
        progress: Double? = nil, action: @escaping @MainActor () -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.picturePath = picturePath
        self.style = style
        self.route = nil
        self.action = action
        self.progress = progress
    }

    init(item: CatalogItem, style: TileStyle = .wide, now: Date) {
        self.init(
            title: item.title,
            subtitle: item.subtitle(now: now, calendar: .current),
            picturePath: item.picturePath, style: style, route: .forItem(item),
            dimmed: item.isUpcoming(now: now), live: item.isLive)
    }

    private var width: CGFloat {
        let regular = sizeClass == .regular
        switch style {
        case .wide: return regular ? 300 : 220
        case .poster: return regular ? 170 : 130
        }
    }

    private var height: CGFloat {
        switch style {
        case .wide: return width * 9 / 16
        case .poster: return width * 3 / 2
        }
    }

    private var pictureURL: URL? {
        // About twice the point size, for a sharp picture on a 3x screen without wasting bytes.
        // Never for a hidden picture, whatever path it was given.
        guard hidden == nil else { return nil }
        return picturePath.map { Endpoints.image(path: $0, width: Int(width * 2), height: Int(height * 2)) }
    }

    var body: some View {
        target
            .buttonStyle(.plain)
            .disabled(dimmed)
            .accessibilityLabel(subtitle.isEmpty ? title : "\(title), \(subtitle)")
    }

    /// A button for `action`, else a link to `route`.
    @ViewBuilder
    private var target: some View {
        if let action {
            Button(action: action) { label }
        } else {
            NavigationLink(value: route) { label }
        }
    }

    private var label: some View {
        VStack(alignment: .leading, spacing: 0) {
            picture
            // Every tile keeps room for two title lines and the subtitle line, so all tiles in a
            // row are the same height. A lazy row takes its height from its first tile, so a
            // short first tile used to cut the text off the tiles after it.
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .rowTitle(.subheadline)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                Text(subtitle.isEmpty ? " " : subtitle)
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .accessibilityHidden(subtitle.isEmpty)
            }
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: width, alignment: .leading)
        .card()
        .opacity(dimmed ? 0.4 : 1)
    }

    private var picture: some View {
        ZStack(alignment: .bottom) {
            if let hidden {
                HiddenPicture(kind: hidden)
                    .frame(width: width, height: height)
            } else {
                AsyncImage(url: pictureURL) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        Rectangle().fill(Theme.raised)
                    }
                }
                .frame(width: width, height: height)
                .clipped()
            }
            if let progress {
                // A red bar on a hairline track; the subtitle already says how much is left.
                Rectangle()
                    .fill(Theme.hairline)
                    .frame(height: 3)
                    .overlay(alignment: .leading) {
                        GeometryReader { proxy in
                            Rectangle()
                                .fill(Theme.accent)
                                .frame(width: proxy.size.width * min(max(progress, 0), 1))
                        }
                    }
                    .accessibilityHidden(true)
            }
        }
        .frame(width: width, height: height)
        .clipped()
        .overlay(alignment: .topLeading) {
            if live {
                Text("LIVE").liveBadge().padding(6)
            }
        }
    }
}
