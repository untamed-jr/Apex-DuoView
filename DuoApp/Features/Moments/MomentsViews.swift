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
                MultiviewChromeLabel(title: MomentText.title, systemImage: "bookmark")
            }
            .buttonStyle(.plain)
            .fixedSize()
            .accessibilityLabel(MomentText.title)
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
/// every feed there and closes the sheet. Rename and Delete by swipe or a long press.
struct MomentsSheet: View {
    let moments: MomentsController

    @State private var line: String?
    @State private var renaming: Moment?
    @State private var draft = ""

    var body: some View {
        let contentId = moments.showingContentId
        let list = contentId.map { moments.moments(contentId: $0) } ?? []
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
                    ForEach(list) { moment in
                        Button {
                            if moments.jump(to: moment) { moments.sheetShown = false }
                        } label: {
                            MomentRow(moment: moment)
                        }
                        .buttonStyle(.plain)
                        .swipeActions {
                            Button(MomentText.delete, role: .destructive) { moments.delete(moment) }
                            Button(MomentText.rename) { startRename(moment) }
                        }
                        .contextMenu { MomentMenu(moment: moment, moments: moments, rename: startRename) }
                    }
                }
                .listRowBackground(Theme.surface)
            }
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

/// One moment: its note (if any) over its label, or the label alone.
struct MomentRow: View {
    let moment: Moment

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "bookmark.fill")
                .foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(MomentText.title(moment))
                    .rowTitle()
                if !moment.note.isEmpty {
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
        .accessibilityLabel(MomentText.spoken(moment))
        .accessibilityAddTraits(.isButton)
    }
}

/// Rename and Delete, for a long press.
private struct MomentMenu: View {
    let moment: Moment
    let moments: MomentsController
    let rename: (Moment) -> Void

    var body: some View {
        Button {
            rename(moment)
        } label: {
            Label(MomentText.rename, systemImage: "pencil")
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
/// clock reads. Rename and Delete with a long press.
struct MomentsSection: View {
    let item: CatalogItem
    let detail: VideoDetail
    let context: RoomContext

    @State private var renaming: Moment?
    @State private var draft = ""

    var body: some View {
        if let moments = MomentsController.current, moments.isOn {
            let list = moments.moments(contentId: item.contentId)
            if !list.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(MomentText.title).sectionLabel()
                    ForEach(list) { moment in
                        Button {
                            open(moment, moments: moments)
                        } label: {
                            MomentRow(moment: moment)
                                .padding(.horizontal, 12)
                                .card()
                        }
                        .buttonStyle(.plain)
                        .contextMenu { MomentMenu(moment: moment, moments: moments, rename: startRename) }
                    }
                    Text(MomentText.sessionFooter)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.top, 8)
                .momentRenameAlert(renaming: $renaming, draft: $draft, moments: moments)
            }
        }
    }

    private func startRename(_ moment: Moment) {
        draft = moment.note
        renaming = moment
    }

    private func open(_ moment: Moment, moments: MomentsController) {
        if moments.jump(to: moment) { return }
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
