import F1TV
import Library
import LiveTiming
import SwiftUI

/// "Up next" at the top of Race Weekend: up to 7 large tiles, each with its reason under it.
/// Hidden while there are no picks.
///
/// - **A video** opens its page (a series its collection); **the schedule card** opens its
///   weekend; **"Pick up where you left off"** resumes the bookmark (`AppModel.resume`).
/// - **Never a result** (Up next never names one): F1 TV's own title and thumbnail can carry a
///   winner's name or a podium. A live item shows as F1 TV gives it, as "Live now" does below; a
///   bookmark as Continue watching shows it; the schedule card shows the weekend's name, with its
///   picture only before the weekend starts. Every other video (none watched to the end: Up next
///   leaves those out) shows only DuoCore's plain title, the session's name or F1 TV's kind of
///   video and the weekend ("Practice 2 · 2026 São Paulo Grand Prix", `UpNextText.plainTitle`),
///   on a plain block instead of its picture. Picks whose tiles would read the same come once
///   (`UpNext.distinctTiles`, in the controller).
struct UpNextRow: View {
    let upNext: UpNextController
    let model: AppModel
    let now: Date

    var body: some View {
        let picks = upNext.picks
        if !picks.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(UpNextText.title)
                    .sectionLabel()
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal)
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: 12) {
                        ForEach(Array(picks.enumerated()), id: \.offset) { _, pick in
                            tile(pick)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }

    @ViewBuilder
    private func tile(_ pick: UpNextPick) -> some View {
        switch pick {
        case .item(let reason, let item):
            if item.isLive {
                TileView(title: item.title, subtitle: reason, picturePath: item.picturePath,
                         route: .forItem(item), live: true)
            } else {
                TileView(title: UpNextText.plainTitle(item, now: now, calendar: CalendarService.gregorian),
                         subtitle: reason, picturePath: nil, route: .forItem(item))
            }
        case .weekend(let reason, let meeting):
            // The weekend's picture only before it starts: once under way, F1 TV may swap it.
            TileView(title: meeting.name, subtitle: reason,
                     picturePath: meeting.start > now ? meeting.picturePath : nil, route: .weekend(meeting))
        case .resume(let reason, let bookmark):
            TileView(title: bookmark.title, subtitle: reason, picturePath: bookmark.picturePath,
                     progress: RaceWeekendRoom.progress(bookmark)) {
                Task { await model.resume(bookmark) }
            }
        }
    }
}
