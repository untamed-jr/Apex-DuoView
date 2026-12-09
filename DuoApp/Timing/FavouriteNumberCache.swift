import LiveTiming

/// Your driver's racing number in a loaded session (F15): the settings keep a last name
/// (`TimingController.favouriteDriverName`), DuoCore's board and ring take a racing number.
/// Found with `Tower.carNumber(forDriver:in:)` once per session (its path) and driver; a miss is
/// tried again only with a newer revision (a live session whose driver list came later). The
/// Kitchen Board and the Island Flag Ring each keep one.
struct FavouriteNumberCache {
    private var cached: (path: String, name: String?, revision: Int, number: String?)?

    /// The racing number of `name` in `session` (`revision`: `TimingController.sessionRevision`);
    /// nil with no driver picked or none of that name in the session.
    mutating func number(in session: LoadedSession, name: String?, revision: Int) -> String? {
        let path = session.info.path
        if let cached, cached.path == path, cached.name == name,
            cached.number != nil || cached.revision == revision
        {
            return cached.number
        }
        let number = name.flatMap { Tower.carNumber(forDriver: $0, in: session) }
        cached = (path: path, name: name, revision: revision, number: number)
        return number
    }
}
