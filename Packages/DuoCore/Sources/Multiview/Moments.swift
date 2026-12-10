import Foundation
import Library
import LiveTiming

/// B8-MOM My moments: a moment the viewer marked while watching a session. Kept on this iPhone
/// only, never sent anywhere. Everything its label needs is stored when it is marked (the session's
/// page has no timing loaded): the lap and the time into the session at the picture's time, never
/// a position, a gap or a result.
public struct Moment: Codable, Sendable, Hashable, Identifiable {
    public var id: String
    /// The session's F1 TV content ID: the moments of a session are listed on its page.
    public var contentId: Int
    /// The picture's time when it was marked; nil for a session with no timing (then `seconds`
    /// places it).
    public var t: UTCms?
    /// The main feed's position when it was marked, in seconds.
    public var seconds: Double
    /// The lap the picture showed (races and sprints); nil otherwise.
    public var lap: Int?
    /// How far into the session the picture was, in milliseconds (negative before the start); nil
    /// without timing.
    public var intoMs: Int64?
    /// The viewer's short note; "" for none.
    public var note: String
    /// Marked on a live feed: `seconds` is then a place in the live window, on another base than a
    /// replay's position or its bookmark, so only picture time says whether the picture reached it.
    /// nil (moments kept before this existed, and every replay) reads as not live.
    public var markedLive: Bool?

    public init(
        id: String, contentId: Int, t: UTCms?, seconds: Double, lap: Int?, intoMs: Int64?, note: String = "",
        markedLive: Bool? = nil
    ) {
        self.id = id
        self.contentId = contentId
        self.t = t
        self.seconds = seconds
        self.lap = lap
        self.intoMs = intoMs
        self.note = note
        self.markedLive = markedLive
    }
}

/// The rules of My moments, as plain values.
public enum MomentRules {
    /// The longest note kept.
    public static let noteLimit = 40
    /// The most moments kept for one session.
    public static let perSession = 100

    /// A moment can be marked at picture time `t` (the session's timing), or, without timing, by
    /// the feed's position, but only for a replay: a live feed's position moves with its window.
    public static func canMark(hasPictureTime: Bool, isLive: Bool) -> Bool {
        hasPictureTime || !isLive
    }

    /// The moment at picture time `t` (nil without timing): the lap and the time into the session
    /// read at `t` only. `sessionStart` is the session's scheduled start, else its stream's start.
    /// `isLive`: marked on a live feed (kept as `markedLive`).
    public static func moment(
        id: String, contentId: Int, t: UTCms?, seconds: Double, session: LoadedSession?, note: String = "",
        isLive: Bool = false
    ) -> Moment {
        var lap: Int?
        var into: Int64?
        if let t, let session {
            lap = session.info.isRace ? session.header.at(t).lap : nil
            into = t - (session.info.start ?? session.streamStart)
        }
        return Moment(
            id: id, contentId: contentId, t: t, seconds: max(seconds, 0), lap: lap, intoMs: into,
            note: cleanNote(note), markedLive: isLive ? true : nil)
    }

    /// The note as kept: one line, trimmed, at most `noteLimit` characters.
    public static func cleanNote(_ text: String) -> String {
        let oneLine = text.split(whereSeparator: \.isNewline).joined(separator: " ")
        let trimmed = oneLine.trimmingCharacters(in: .whitespaces)
        return String(trimmed.prefix(noteLimit)).trimmingCharacters(in: .whitespaces)
    }

    /// Whether the picture has reached `m`, so its note may show (controller's ruling: a moment
    /// later than the picture shows its lap and time only; jumping to it is allowed). Compared by
    /// picture time when both have one, else by the main feed's position (`position`: the feed's
    /// seconds now, or where the viewer left off; nil for a live feed, whose position moves with
    /// its window). With neither, nothing is reached: nothing has been watched. A moment marked
    /// live is reached by picture time only: its seconds are a place in the live window.
    public static func reached(_ m: Moment, pictureT: UTCms?, position: Double?) -> Bool {
        if let t = m.t, let pictureT { return t <= pictureT }
        if m.markedLive == true { return false }
        if let position { return m.seconds <= position }
        return false
    }

    /// Where the viewer left off a session that isn't playing: its resume bookmark's position, in
    /// seconds; nil without one, or for a live one (its position moves with the live window).
    public static func leftOff(_ bookmark: WatchBookmark?) -> Double? {
        guard let bookmark, !bookmark.live else { return nil }
        return Double(bookmark.positionMs) / 1000
    }

    /// A session's moments in the order they happen in it.
    public static func sorted(_ moments: [Moment]) -> [Moment] {
        moments.enumerated().sorted { a, b in
            let ka = a.element.t.map(Double.init) ?? a.element.seconds * 1000
            let kb = b.element.t.map(Double.init) ?? b.element.seconds * 1000
            return (ka, a.offset) < (kb, b.offset)
        }.map(\.element)
    }
}

/// The moments, kept between launches: JSON under `moments.<contentId>` and `moments.index` (the
/// sessions that have any). Each call is atomic for this instance; what can't be read gives
/// nothing.
public final class MomentStore: @unchecked Sendable {
    static let prefix = "moments."
    static let indexKey = "moments.index"
    static func key(_ contentId: Int) -> String { prefix + String(contentId) }

    private let lock = NSLock()
    private let store: any KeyValueStore

    public init(store: any KeyValueStore) {
        self.store = store
    }

    /// The session's moments, in the order they happen in it.
    public func moments(contentId: Int) -> [Moment] {
        lock.lock()
        defer { lock.unlock() }
        return MomentRules.sorted(read(contentId))
    }

    /// Keeps `moment`; false when its session already has `MomentRules.perSession`.
    @discardableResult
    public func add(_ moment: Moment) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        var list = read(moment.contentId)
        guard list.count < MomentRules.perSession else { return false }
        list.append(moment)
        write(list, contentId: moment.contentId)
        return true
    }

    /// A new note ("" removes it); nothing for a moment that isn't kept.
    public func rename(id: String, contentId: Int, note: String) {
        lock.lock()
        defer { lock.unlock() }
        var list = read(contentId)
        guard let i = list.firstIndex(where: { $0.id == id }) else { return }
        list[i].note = MomentRules.cleanNote(note)
        write(list, contentId: contentId)
    }

    public func delete(id: String, contentId: Int) {
        lock.lock()
        defer { lock.unlock() }
        let list = read(contentId)
        let kept = list.filter { $0.id != id }
        guard kept.count != list.count else { return }
        write(kept, contentId: contentId)
    }

    private func read(_ contentId: Int) -> [Moment] {
        guard let data = store.data(forKey: Self.key(contentId)) else { return [] }
        return (try? JSONDecoder().decode([Moment].self, from: data)) ?? []
    }

    /// An empty list removes the session's key and its place in the index.
    private func write(_ list: [Moment], contentId: Int) {
        var index = readIndex()
        if list.isEmpty {
            store.set(nil, forKey: Self.key(contentId))
            index.removeAll { $0 == contentId }
        } else {
            guard let data = try? JSONEncoder().encode(list) else { return }
            store.set(data, forKey: Self.key(contentId))
            if !index.contains(contentId) { index.append(contentId) }
        }
        if let data = try? JSONEncoder().encode(index) { store.set(data, forKey: Self.indexKey) }
    }

    private func readIndex() -> [Int] {
        guard let data = store.data(forKey: Self.indexKey) else { return [] }
        return (try? JSONDecoder().decode([Int].self, from: data)) ?? []
    }
}

/// The words of My moments.
public enum MomentText {
    public static let title = "My moments"
    /// The multiview's top bar chip.
    public static let chip = "Moments"
    public static let markLong = "Mark this moment"
    public static let marked = "Moment marked"
    public static let none = "No moments yet. Tap Mark while you watch to keep one."
    public static let full = "This session has 100 moments. Delete one to mark another."
    public static let cannotMark = "Nothing to mark yet: wait for the picture to start."
    public static let rename = "Rename"
    public static let delete = "Delete"
    public static let notePlaceholder = "Note (optional)"
    public static let save = "Save"
    public static let cancel = "Cancel"
    public static let done = "Done"
    public static let beforeStart = "Before the start"
    public static let sessionFooter = "Tap a moment to watch from there. Kept on this iPhone only."

    /// "Lap 12 · 1:02:03", "43:10 in", "Before the start", or, without timing, "12:34 into the video".
    public static func label(_ m: Moment) -> String {
        guard let into = m.intoMs else { return "\(clock(Int64(m.seconds * 1000))) into the video" }
        if into < 0 { return beforeStart }
        if let lap = m.lap { return "Lap \(lap) · \(clock(into))" }
        return "\(clock(into)) in"
    }

    /// The row's title: the note, else the label.
    /// A moment the picture hasn't reached shows its label only: its note stays hidden.
    public static func title(_ m: Moment, reached: Bool) -> String {
        m.note.isEmpty || !reached ? label(m) : m.note
    }

    /// What VoiceOver reads for a row: the note (if any, and reached), then the label.
    public static func spoken(_ m: Moment, reached: Bool) -> String {
        m.note.isEmpty || !reached ? label(m) : "\(m.note), \(label(m))"
    }

    /// The note shows under the label, for a reached moment with one.
    public static func showsNote(_ m: Moment, reached: Bool) -> Bool {
        reached && !m.note.isEmpty
    }

    /// "1:02:03" or "43:10" from milliseconds (never negative).
    public static func clock(_ ms: Int64) -> String {
        let s = max(ms, 0) / 1000
        let h = s / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        let mm = h > 0 ? String(format: "%02d", m) : String(m)
        return (h > 0 ? "\(h):" : "") + "\(mm):" + String(format: "%02d", sec)
    }
}
