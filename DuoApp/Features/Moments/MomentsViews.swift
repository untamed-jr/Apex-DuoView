import F1TV
import Multiview
import SwiftUI

/// B8-MOM's chip in the multiview's top bar: "Moments" opens the sheet (Mark, and the session's
/// moments). Nothing with the switch off.
struct MomentsButton: View {
    let moments: MomentsController
    let onInteraction: @MainActor () -> Void

    var body: some View {
        if moments.isOn {
            Button {
                onInteraction()
                moments.sheetShown = true
            } label: {
                MultiviewChromeLabel(title: MomentText.chip, systemImage: "bookmark")
            }
            .buttonStyle(.plain)
            .fixedSize()
            .accessibilityLabel(MomentText.chip)
        }
    }
}

/// B8-MOM's Mark in the single player's top bar (the multiview marks from its "Moments" sheet): one
/// tap marks the picture's time, and the outcome line the sheet uses ("Moment marked: Lap 12 ·
/// 1:02:03", or why it couldn't) shows under the button for `lineShown` and is read out by
/// VoiceOver. The moments are listed on the session's page. Nothing with the switch off.
struct PlayerMarkButton: View {
    static let lineShown: Duration = .seconds(3)

    let moments: MomentsController
    let onInteraction: @MainActor () -> Void

    @State private var line: String?
    /// Bumped by every tap: the line's timer starts again.
    @State private var taps = 0

    var body: some View {
        if moments.isOn {
            Button {
                onInteraction()
                line = MomentsSheet.line(for: moments.mark())
                taps &+= 1
                if let line { AccessibilityNotification.Announcement(line).post() }
            } label: {
                Image(systemName: line == nil ? "bookmark" : "bookmark.fill")
                    .font(.footnote.bold())
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .videoGlass(in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(MomentText.markLong)
            .overlay(alignment: .topTrailing) {
                if let line {
                    Text(line)
                        .font(.footnote)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.trailing)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .videoGlass(in: RoundedRectangle(cornerRadius: 10))
                        .frame(width: 260, alignment: .trailing)
                        .fixedSize(horizontal: false, vertical: true)
                        .offset(y: 48)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .task(id: taps) {
                guard line != nil else { return }
                do {
                    try await Task.sleep(for: Self.lineShown)
                } catch {
                    return
                }
                line = nil
            }
        }
    }
}

extension View {
    /// B8-MOM's "My moments" sheet over the multiview, while `moments.sheetShown`; nothing with nil.
    func momentsSheet(_ moments: MomentsController?) -> some View {
        modifier(MomentsSheetModifier(moments: moments))
    }
}

private struct MomentsSheetModifier: ViewModifier {
    let moments: MomentsController?

    @ViewBuilder
    func body(content: Content) -> some View {
        if let moments {
            let shown = moments.sheetShown && moments.isOn
            content.sheet(
                isPresented: Binding(
                    get: { shown },
                    set: { presented in
                        if !presented { moments.sheetShown = false }
                    })
            ) {
                MomentsSheet(moments: moments)
            }
        } else {
            content
        }
    }
}

/// "Mark this moment" at the top, then the session's moments in the order they happen; a tap jumps
/// every feed there and closes the sheet. Delete by swipe or a long press; Rename only for a moment
/// the picture has reached. A moment past the picture shows its lap and time only, never its note
/// (`MomentRules.reached`), redrawn every `MomentRow.redraw` so a backward seek hides a note again
/// within 250 ms.
struct MomentsSheet: View {
    let moments: MomentsController

    @State private var line: String?
    @State private var renaming: Moment?
    @State private var draft = ""
    /// Bumped every `MomentRow.redraw`: the body reads how far the picture is again.
    @State private var tick = 0

    var body: some View {
        let _ = tick
        let contentId = moments.showingContentId
        let list = contentId.map { moments.moments(contentId: $0) } ?? []
        let watched = moments.watched(contentId: contentId ?? 0, leftOff: nil)
        NavigationStack {
            List {
                Section {
                    Button {
                        line = Self.line(for: moments.mark())
                    } label: {
                        Label(MomentText.markLong, systemImage: "bookmark.fill")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Theme.accent)
                    .listRowBackground(Color.clear)
                    if let line {
                        Text(line)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                            .listRowBackground(Color.clear)
                    }
                }
                Section {
                    if list.isEmpty {
                        Text(MomentText.none)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    // Straight in the Section, so each moment is its own row (swipe, separator).
                    ForEach(list) { moment in
                        let reached = MomentRules.reached(
                            moment, pictureT: watched.pictureT, position: watched.position)
                        Button {
                            // Not yet in place (the timing loading): it jumps once the clock reads.
                            if !moments.jump(to: moment) { moments.expect(moment) }
                            moments.sheetShown = false
                        } label: {
                            MomentRow(moment: moment, reached: reached)
                        }
                        .buttonStyle(.plain)
                        .swipeActions {
                            Button(MomentText.delete, role: .destructive) { moments.delete(moment) }
                            if reached { Button(MomentText.rename) { startRename(moment) } }
                        }
                        .contextMenu {
                            MomentMenu(moment: moment, reached: reached, moments: moments, rename: startRename)
                        }
                    }
                }
                .listRowBackground(Theme.surface)
            }
            .task { await MomentRow.everyRedraw { tick &+= 1 } }
            .scrollContentBackground(.hidden)
            .themedBackground()
            .navigationTitle(MomentText.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(MomentText.done) { moments.sheetShown = false }
                }
            }
            .momentRenameAlert(renaming: $renaming, draft: $draft, moments: moments)
        }
        .presentationDetents([.medium, .large])
    }

    private func startRename(_ moment: Moment) {
        draft = moment.note
        renaming = moment
    }

    /// The line under Mark after a tap.
    static func line(for outcome: MomentsController.MarkOutcome) -> String? {
        switch outcome {
        case .marked(let m): return "\(MomentText.marked): \(MomentText.label(m))"
        case .full: return MomentText.full
        case .notYet, .nothingPlaying: return MomentText.cannotMark
        case .off: return nil
        }
    }
}

/// One moment: its note over its label once the picture has reached it, else the label alone.
struct MomentRow: View {
    /// The lists read how far the picture is this often: a backward seek hides a note again within it.
    static let redraw: TimeInterval = 0.25

    /// Calls `step` every `redraw` until the task is cancelled (the list goes away).
    static func everyRedraw(_ step: @MainActor () -> Void) async {
        while !Task.isCancelled {
            do {
                try await Task.sleep(for: .seconds(redraw))
            } catch {
                return
            }
            step()
        }
    }

    let moment: Moment
    let reached: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "bookmark.fill")
                .foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(MomentText.title(moment, reached: reached))
                    .rowTitle()
                if MomentText.showsNote(moment, reached: reached) {
                    Text(MomentText.label(moment))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(MomentText.spoken(moment, reached: reached))
        .accessibilityAddTraits(.isButton)
    }
}

/// Rename (only for a reached moment: its note is hidden until then) and Delete, for a long press.
private struct MomentMenu: View {
    let moment: Moment
    let reached: Bool
    let moments: MomentsController
    let rename: (Moment) -> Void

    var body: some View {
        if reached {
            Button {
                rename(moment)
            } label: {
                Label(MomentText.rename, systemImage: "pencil")
            }
        }
        Button(role: .destructive) {
            moments.delete(moment)
        } label: {
            Label(MomentText.delete, systemImage: "trash")
        }
    }
}

extension View {
    /// The "Rename" alert: one text field, Save and Cancel.
    fileprivate func momentRenameAlert(
        renaming: Binding<Moment?>, draft: Binding<String>, moments: MomentsController
    ) -> some View {
        alert(
            MomentText.rename,
            isPresented: Binding(
                get: { renaming.wrappedValue != nil },
                set: { if !$0 { renaming.wrappedValue = nil } })
        ) {
            TextField(MomentText.notePlaceholder, text: draft)
            Button(MomentText.save) {
                if let moment = renaming.wrappedValue { moments.rename(moment, note: draft.wrappedValue) }
                renaming.wrappedValue = nil
            }
            Button(MomentText.cancel, role: .cancel) { renaming.wrappedValue = nil }
        }
    }
}

/// B8-MOM on the session's page: "My moments" under the feeds, when the session has any. A tap
/// jumps the player that shows this session; with none, the session opens (multiview where the
/// account has it and the session has two feeds or more, else its main feed) and jumps once its
/// clock reads. Delete with a long press, Rename only for a reached moment. How far the viewer has
/// watched: the picture, while a player shows this session; else where they left off (its resume
/// bookmark in Recents, `MomentRules.leftOff`); with neither, every note stays hidden.
struct MomentsSection: View {
    let item: CatalogItem
    let detail: VideoDetail
    let context: RoomContext

    @State private var renaming: Moment?
    @State private var draft = ""
    /// Bumped every `MomentRow.redraw`: the body reads the picture and the bookmark again.
    @State private var tick = 0

    var body: some View {
        if let moments = MomentsController.current, moments.isOn {
            let _ = tick
            let list = moments.moments(contentId: item.contentId)
            if !list.isEmpty {
                // Read at every redraw: a rewind in the player moves the bookmark back.
                let watched = moments.watched(contentId: item.contentId, leftOff: leftOff)
                VStack(alignment: .leading, spacing: 8) {
                    Text(MomentText.title).sectionLabel()
                    ForEach(list) { moment in
                        let reached = MomentRules.reached(
                            moment, pictureT: watched.pictureT, position: watched.position)
                        Button {
                            open(moment, moments: moments)
                        } label: {
                            MomentRow(moment: moment, reached: reached)
                                .padding(.horizontal, 12)
                                .card()
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            MomentMenu(moment: moment, reached: reached, moments: moments, rename: startRename)
                        }
                    }
                    Text(MomentText.sessionFooter)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.top, 8)
                .task { await MomentRow.everyRedraw { tick &+= 1 } }
                .momentRenameAlert(renaming: $renaming, draft: $draft, moments: moments)
            }
        }
    }

    /// Where the viewer left this session: its resume bookmark.
    private var leftOff: Double? {
        MomentRules.leftOff(context.model.recents.all().first { $0.contentId == item.contentId })
    }

    private func startRename(_ moment: Moment) {
        draft = moment.note
        renaming = moment
    }

    private func open(_ moment: Moment, moments: MomentsController) {
        if moments.jump(to: moment) { return }
        // A player already shows this session (an onboard, its timeline not yet known): keep its
        // feed and jump once its clock reads.
        if moments.showingContentId == item.contentId {
            moments.expect(moment)
            return
        }
        let model = context.model
        var playing = item
        if playing.title.isEmpty { playing.title = detail.title }
        if playing.timingRef == nil { playing.timingRef = detail.timingRef }
        let session = playing
        if detail.channels.count >= 2, case .signedIn(let account) = model.auth, account.hasMultiview {
            moments.expect(moment)
            Task { await model.openMultiview(item: session, detail: detail) }
        } else if let main = detail.channels.first(where: \.isDefault) ?? detail.channels.first {
            moments.expect(moment)
            context.onPlay(session, main, false)
        }
    }
}
