import F1TV
import Foundation
import SwiftUI
import WidgetKit

/// One moment of the countdown's timeline: the next sessions the app last saved, read at `date`.
struct CountdownEntry: TimelineEntry {
    let date: Date
    /// nil: nothing saved (the app not opened since the widget came, or no App Group).
    let snapshot: NextSessionsSnapshot?
}

/// The timeline: an entry now and at each of `NextSessionsSnapshot.entryDates(now:)`, a new
/// timeline after the last (`policyDate(now:)`). With nothing ahead it waits for the app, which
/// reloads it each time it saves the next sessions.
struct CountdownProvider: TimelineProvider {
    func placeholder(in context: Context) -> CountdownEntry {
        CountdownEntry(date: Date(), snapshot: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (CountdownEntry) -> Void) {
        completion(CountdownEntry(date: Date(), snapshot: WidgetShare.read()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CountdownEntry>) -> Void) {
        let now = Date()
        let snapshot = WidgetShare.read()
        let dates = snapshot?.entryDates(now: now) ?? [now]
        let policy: TimelineReloadPolicy = snapshot?.policyDate(now: now).map { .after($0) } ?? .never
        completion(Timeline(entries: dates.map { CountdownEntry(date: $0, snapshot: snapshot) }, policy: policy))
    }
}

// MARK: - Views

/// The countdown to the next session, for the Lock Screen and StandBy.
struct CountdownWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetShare.countdownKind, provider: CountdownProvider()) { entry in
            CountdownView(entry: entry)
                .containerBackground(.black, for: .widget)
        }
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .systemSmall])
    }
}

/// DuoCore's `CountdownFace` at the entry's date, drawn: "Next: {Session}", "{Weekend}", then
/// its day and time, the countdown, or "Live now"; or one of the two messages.
struct CountdownView: View {
    let entry: CountdownEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let face = CountdownFace.face(snapshot: entry.snapshot, at: entry.date)
        if family == .accessoryInline {
            inline(face)
        } else {
            block(face)
        }
    }

    /// One line: "Next: {Session} · " and the day and time, the countdown or "Live now".
    @ViewBuilder
    private func inline(_ face: CountdownFace) -> some View {
        switch face {
        case .openApp:
            Text(LampText.openApp)
        case .noNextSeason:
            Text(LampText.noNextSeason)
        case .date(let s):
            Text(verbatim: "\(LampText.next(s.title)) · \(CalendarText.when(s.start, timeZone: .current))")
        case .timer(let s):
            Text("\(LampText.next(s.title)) · \(Text(timerInterval: entry.date...s.start, countsDown: true))")
        case .live(let s):
            Text(verbatim: "\(LampText.next(s.title)) · \(LampText.liveNow)")
        }
    }

    /// The Lock Screen's rectangle and StandBy's small widget.
    @ViewBuilder
    private func block(_ face: CountdownFace) -> some View {
        let large = family == .systemSmall
        VStack(alignment: .leading, spacing: large ? 4 : 1) {
            if let s = face.session {
                Text(LampText.next(s.title))
                    .font(large ? .title3.bold() : .headline)
                    .lineLimit(large ? 2 : 1)
                Text(s.weekend)
                    .font(large ? .subheadline : .caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(large ? 2 : 1)
                if large { Spacer(minLength: 0) }
                switch face {
                case .date:
                    Text(CalendarText.when(s.start, timeZone: .current))
                        .font(large ? .subheadline.bold() : .caption.bold())
                        .lineLimit(large ? 2 : 1)
                case .timer:
                    Text(timerInterval: entry.date...s.start, countsDown: true)
                        .font(large ? .title.bold().monospacedDigit() : .headline.monospacedDigit())
                        .lineLimit(1)
                case .live:
                    Text(LampText.liveNow)
                        .font(large ? .title2.bold() : .headline)
                        .lineLimit(1)
                case .openApp, .noNextSeason:
                    EmptyView()
                }
            } else {
                Text(face == .openApp ? LampText.openApp : LampText.noNextSeason)
                    .font(large ? .subheadline : .caption)
                    .lineLimit(large ? 5 : 3)
                if large { Spacer(minLength: 0) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: large ? CGFloat.infinity : nil, alignment: .leading)
        .foregroundStyle(.white)
    }
}
